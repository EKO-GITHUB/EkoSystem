local addon, B = ...
local E = EkoSystem
local C, K = C_Container, B.Keyring
local I = {}
B.Inventory = I
local lastLayout, lastKeys, pending
local keyring = Enum and Enum.BagIndex and Enum.BagIndex.Keyring

-- A blocked action may return normally. A successful pcall alone proves nothing.
local guard = CreateFrame("Frame")
guard:SetScript("OnEvent", function(_, event, source, action)
    if issecretvalue and (issecretvalue(source) or issecretvalue(action)) then K.cancel() return end
    if event == "BAG_UPDATE" or event == "ITEM_LOCK_CHANGED" then
        if source == keyring and (event == "BAG_UPDATE" or action) then I.observe(event) end
        return
    end
    if source ~= addon then return end
    if type(action) == "string" and (action:find("PickupContainerItem", 1, true) or action:find("ClearCursor", 1, true)) then
        K.block(action:find("ClearCursor", 1, true) ~= nil)
        return
    end
    if type(action) == "string" and action:find("SetBagSlotFlag", 1, true) then
        B.Assignments.block()
        return
    end
    if type(action) ~= "string" or not action:find("SortBags", 1, true) then return end
    I.sortBlocked = true
    K.cancel()
    pending = nil
end)

function I.watch(enabled)
    K.cancel()
    guard:UnregisterAllEvents()
    if enabled then
        local blocked = E.Listen(guard, "ADDON_ACTION_BLOCKED")
        local forbidden = E.Listen(guard, "ADDON_ACTION_FORBIDDEN")
        if not blocked or not forbidden then K.block(true) end
        if keyring then
            E.Listen(guard, "BAG_UPDATE")
            E.Listen(guard, "ITEM_LOCK_CHANGED")
        end
    else
        pending = nil
    end
end

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

local function shown(frame)
    if not frame then return false end
    local forbidden = frame:IsForbidden()
    if secret(forbidden) or forbidden then return true end
    local visible = frame:IsShown()
    return secret(visible) or visible
end

local interactions = { "Merchant", "Banker", "CharacterBanker", "AccountBanker", "GuildBanker" }

function I.busy()
    if E.InventoryInteractionBusy() or shown(MerchantFrame) or shown(LootFrame) then return true end
    local types = Enum and Enum.PlayerInteractionType
    local query = C_PlayerInteractionManager and C_PlayerInteractionManager.IsInteractingWithNpcOfType
    if types and query then
        for _, name in ipairs(interactions) do
            if types[name] then
                local ok, active = pcall(query, types[name])
                if not ok or secret(active) or active then return true end
            end
        end
    end
end

-- Reuse one location to distinguish even identical items swapped between slots.
local location = ItemLocation and ItemLocation.CreateEmpty and C_Item and C_Item.GetItemGUID
    and C_Item.DoesItemExist and ItemLocation:CreateEmpty()

local function validSize(size)
    return not secret(size) and type(size) == "number" and size >= 0 and size % 1 == 0
end

-- A hidden keyring still holds items. Use both reported bounds, without
-- assuming that the number of displayed slots equals the entire container.
local function keyringSize()
    if not keyring or not C_ActionBar or not C_ActionBar.ShouldShowKeyring then return 0 end
    local enabled = C_ActionBar.ShouldShowKeyring()
    if secret(enabled) or (enabled ~= nil and type(enabled) ~= "boolean") then return end
    if not enabled then return 0 end
    local size = C.GetContainerNumSlots(keyring)
    if not validSize(size) then return end
    if not GetKeyRingSize then return size end
    local displayed = GetKeyRingSize()
    if validSize(displayed) then return math.max(size, displayed) end
end

local function identity(bag, slot, item)
    if location then
        location:SetBagAndSlot(bag, slot)
        local valid = location:IsValid()
        if secret(valid) then return end
        if valid then
            local guid = C_Item.GetItemGUID(location)
            if secret(guid) then return end
            if type(guid) == "string" and guid ~= "" then return guid end
        end
        -- An occupied key slot can have container info without a usable GUID.
        -- Keep requiring a valid location and GUID for ordinary bags.
        if bag ~= keyring then return end
    end
    local link = item.hyperlink
    if not secret(link) and (link == nil or type(link) == "string") then return link or "" end
end

-- False means empty. A missing result invalidates the scan. Keep only scalar
-- values because the client can update an item table in place.
local function readSlot(bag, slot, held)
    local item = C.GetContainerItemInfo(bag, slot)
    if secret(item) then return end
    -- A picked-up source can be locked or temporarily absent. This exception
    -- is used only while the matching cursor location and item are ours.
    if item == nil then
        if held then return held.id, held.key, held.count, held.link end
        return false
    end
    if type(item) ~= "table" or secret(item.isLocked) then return end
    if item.isLocked and not held then return nil, true end
    local id, count = item.itemID, item.stackCount
    if secret(id) or secret(count) or type(id) ~= "number" or id <= 0 or id % 1 ~= 0 then return end
    if count ~= nil and (type(count) ~= "number" or count < 1 or count % 1 ~= 0) then return end
    local key = identity(bag, slot, item)
    if not key then return end
    local link = item.hyperlink
    if bag == keyring and (secret(link) or (link ~= nil and type(link) ~= "string")) then return end
    return id, key, count or 1, link
end

-- Keyring events need only the occupied positions. A full inventory scan also
-- records these items in the layout, totals and identities for native sorting.
local function readKeys(record, held, ordered)
    local size = keyringSize()
    if not size then return end
    local positions = {}
    for slot = 1, size do
        local id, key, count, link = readSlot(keyring, slot, held and held.slot == slot and held)
        if id == nil then return nil, key end
        if id then
            positions[slot] = id .. ":" .. key
            if record then record(id, key, count, "K" .. slot .. "=") end
            if ordered then
                ordered[#ordered+1] = { slot = slot, id = id, key = key, count = count,
                    identity = positions[slot] .. ":" .. count, link = link }
            end
        end
    end
    return positions
end

-- A key can be moved back to its pre-sort slot before the next opening.
-- Invalidate the comparison only when the same key was seen elsewhere.
-- A pickup followed by a cancelled drag is not evidence of a move.
local function observeKeys(positions)
    if not lastKeys or not positions then return end
    local displaced
    for slot, key in pairs(lastKeys) do
        if positions[slot] ~= key then
            displaced = displaced or {}
            displaced[key] = true
        end
    end
    if not displaced then return end
    for slot, key in pairs(positions) do
        if displaced[key] and lastKeys[slot] ~= key then
            if pending then K.cancel(pending.keys) end
            lastLayout, lastKeys, pending = nil, nil, nil
            return
        end
    end
end

local function readInventory(held)
    local slots, totals, identities = {}, {}, {}
    local function record(id, key, count, prefix)
        local value = id .. ":" .. key .. ":" .. count
        slots[#slots+1] = (prefix or "") .. value
        totals[id] = (totals[id] or 0) + count
        if key ~= "" then identities[key] = true end
    end
    local ordered = {}
    local positions, locked = readKeys(record, held, ordered)
    if not positions then return nil, nil, locked end
    -- Even if an ordinary item is locked, the keyring read is still useful.
    -- Only a complete layout can authorize a sort or update its result.
    local contents = { totals = totals, identities = identities, keyring = table.concat(slots, ";"),
        positions = positions, keys = ordered }
    for bag = 0, E.LastBag() do
        local size = C.GetContainerNumSlots(bag)
        if not validSize(size) then return nil, contents end
        slots[#slots+1] = "/" .. size
        totals["bag" .. bag] = size
        for slot = 1, size do
            local id, key, count = readSlot(bag, slot)
            if id == nil then return nil, contents, key end
            if id then record(id, key, count) else slots[#slots+1] = "-" end
        end
    end
    return table.concat(slots, ";"), contents
end

local function snapshot(held)
    local ok, layout, contents, locked = pcall(readInventory, held)
    if ok then return layout, contents, locked end
end

-- Blizzard can move or combine stacks after SortBags returns. Accept a
-- rearrangement only while the same items and bag capacities are present.
local function rearranged(before, after)
    for key, count in pairs(before.totals) do
        if after.totals[key] ~= count then return false end
    end
    for key in pairs(after.totals) do
        if not before.totals[key] then return false end
    end
    -- Merging stacks can remove an identity, but can't introduce a new one.
    for key in pairs(after.identities) do
        if not before.identities[key] then return false end
    end
    return true
end

local function advance(synchronous)
    while pending and not K.moving do
        local layout, contents, locked = snapshot()
        local move = pending.expected
        local confirmed = move and contents and K.matches(move.keys, contents.keys)
        if not synchronous and contents and not confirmed then
            observeKeys(contents.positions)
            if not pending then return end
        end
        if not layout then
            if not locked then K.cancel(pending.keys) end
            return
        end
        if move and K.matches(move.keys, contents.keys, move.dest) then return end
        if not rearranged(pending, contents)
            or (not synchronous and contents.keyring ~= pending.keyring and not confirmed) then
            K.cancel(pending.keys)
            pending = nil
            return
        end
        lastLayout, lastKeys = layout, contents.positions
        pending.keyring = contents.keyring
        if pending.expected and not confirmed then return end
        local nextLayout = K.move(layout, contents.keys, snapshot)
        if not pending then return end
        pending.expected = nextLayout
        if not nextLayout then return end
        synchronous = false
    end
end

local function captureResult(synchronous)
    local session, previous = pending, pending.expected
    advance(synchronous)
    if pending ~= session or (not synchronous and pending.expected == previous) then return end
    -- Only a confirmed move can extend observation for another gap. Neither
    -- repeated lock events nor this expiry callback can resubmit a request.
    local expected = session.expected
    C_Timer.After(1, function()
        if pending == session and pending.expected == expected then
            K.cancel(session.keys)
            pending = nil
        end
    end)
end

function I.observe(event)
    if event == "PLAYER_REGEN_DISABLED" or event == "BAG_CONTAINER_UPDATE"
        or (event == "CURSOR_CHANGED" and not K.moving and E.InventoryBusy()) then
        K.cancel()
        pending = nil
    elseif not I.sortBlocked and not K.moving and not InCombatLockdown() then
        if pending and (event == "BAG_UPDATE_DELAYED" or event == "ITEM_LOCK_CHANGED" or event == "ITEM_UNLOCKED") then
            captureResult(false)
        elseif lastKeys and next(lastKeys) and (event == "BAG_UPDATE" or event == "ITEM_LOCK_CHANGED"
            or event == "BAG_UPDATE_DELAYED") then
            -- A keyring update can precede the confirmation of our own drop.
            local expected = pending and pending.expected
            local keys = expected and {}
            local ok, positions = pcall(readKeys, nil, nil, keys)
            if ok and positions and not (expected and K.matches(expected.keys, keys)) then observeKeys(positions) end
        end
    end
end

function I.sort(onOpen)
    if I.sortBlocked or not C or not C.SortBags or E.InventoryBusy() or I.busy() then return false end
    local layout, contents = snapshot()
    if not layout then return false end
    -- A drop can finish after close without another bag event. Confirm the
    -- exact outstanding result before deciding whether this opening changed.
    if onOpen and pending and pending.expected and K.matches(pending.expected.keys, contents.keys)
        and rearranged(pending, contents) then
        lastLayout, lastKeys, pending = layout, contents.positions, nil
    end
    local packing = onOpen and B.settings.sort and K.begin(contents.keys)
    if onOpen and layout == lastLayout and not packing then return false end
    pending = nil
    if not E.Diagnostics.Call(B.name, "sort", "SortBags", C.SortBags) then I.sortBlocked = true end
    if I.sortBlocked then K.cancel() return false end
    lastLayout, lastKeys, pending = layout, contents.positions, contents
    captureResult(true)
    return true
end
