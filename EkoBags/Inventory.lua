local addon, B = ...
local E = EkoSystem
local C = C_Container
local I = {}
B.Inventory = I
local lastLayout, lastKeys, pending
local keyring = Enum and Enum.BagIndex and Enum.BagIndex.Keyring

-- A blocked action may return normally. A successful pcall alone proves nothing.
local guard = CreateFrame("Frame")
guard:SetScript("OnEvent", function(_, event, source, action)
    if issecretvalue and (issecretvalue(source) or issecretvalue(action)) then return end
    if event == "BAG_UPDATE" or event == "ITEM_LOCK_CHANGED" then
        if source == keyring and (event == "BAG_UPDATE" or action) then I.observe(event) end
        return
    end
    if source ~= addon then return end
    if type(action) == "string" and action:find("SetBagSlotFlag", 1, true) then
        B.Assignments.block()
        return
    end
    if type(action) ~= "string" or not action:find("SortBags", 1, true) then return end
    I.sortBlocked = true
    pending = nil
    E.Widgets.Message(B.name, tostring(action) .. "  /  " .. E.L.no)
end)

function I.watch(enabled)
    guard:UnregisterAllEvents()
    if enabled then
        E.Listen(guard, "ADDON_ACTION_BLOCKED")
        E.Listen(guard, "ADDON_ACTION_FORBIDDEN")
        if keyring then
            E.Listen(guard, "BAG_UPDATE")
            E.Listen(guard, "ITEM_LOCK_CHANGED")
        end
    else
        pending = nil
    end
end

local function shown(frame) return frame and frame:IsShown() end

local function secret(value)
    return issecretvalue and issecretvalue(value)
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
    if secret(enabled) then return end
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
local function readSlot(bag, slot)
    local item = C.GetContainerItemInfo(bag, slot)
    if secret(item) then return end
    if item == nil then return false end
    if type(item) ~= "table" or secret(item.isLocked) or item.isLocked then return end
    local id, count = item.itemID, item.stackCount
    if secret(id) or secret(count) or type(id) ~= "number" or id <= 0 then return end
    if count ~= nil and (type(count) ~= "number" or count < 1) then return end
    local key = identity(bag, slot, item)
    if key then return id, key, count or 1 end
end

-- Keyring events need only the occupied positions. A full inventory scan also
-- records these items in the layout, totals and identities for native sorting.
local function readKeys(record)
    local size = keyringSize()
    if not size then return end
    local positions = {}
    for slot = 1, size do
        local id, key, count = readSlot(keyring, slot)
        if id == nil then return end
        if id then
            positions[slot] = id .. ":" .. key
            if record then record(id, key, count, "K" .. slot .. "=") end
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
            lastLayout, lastKeys, pending = nil, nil, nil
            return
        end
    end
end

local function snapshot()
    local slots, totals, identities = {}, {}, {}
    local function record(id, key, count, prefix)
        slots[#slots+1] = (prefix or "") .. id .. ":" .. key .. ":" .. count
        totals[id] = (totals[id] or 0) + count
        if key ~= "" then identities[key] = true end
    end
    local positions = readKeys(record)
    if not positions then return end
    -- Even if an ordinary item is locked, the keyring read is still useful.
    -- Only a complete layout can authorize a sort or update its result.
    local contents = { totals = totals, identities = identities, keyring = table.concat(slots, ";"), positions = positions }
    for bag = 0, E.LastBag() do
        local size = C.GetContainerNumSlots(bag)
        if not validSize(size) then return nil, contents end
        slots[#slots+1] = "/" .. size
        totals["bag" .. bag] = size
        for slot = 1, size do
            local id, key, count = readSlot(bag, slot)
            if id == nil then return nil, contents end
            if id then record(id, key, count) else slots[#slots+1] = "-" end
        end
    end
    return table.concat(slots, ";"), contents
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

local function captureResult(synchronous)
    local layout, contents = snapshot()
    if not synchronous and contents then observeKeys(contents.positions) end
    if not pending or not layout or layout == lastLayout then return end
    -- A key drop can arrive without CURSOR_CHANGED. Only SortBags itself can
    -- establish new key positions while we track delayed ordinary bag changes.
    if (synchronous or contents.keyring == pending.keyring) and rearranged(pending, contents) then
        lastLayout, lastKeys = layout, contents.positions
        pending.keyring = contents.keyring
    else
        pending = nil
    end
end

function I.observe(event)
    if I.sortBlocked then return end
    if event == "BAG_UPDATE" or event == "ITEM_LOCK_CHANGED" or event == "BAG_UPDATE_DELAYED" then
        if InCombatLockdown() then return end
        if pending and event == "BAG_UPDATE_DELAYED" then
            captureResult(false)
        elseif lastKeys and next(lastKeys) then
            observeKeys(readKeys())
        end
        return
    end
    if not pending then return end
    if event == "CURSOR_CHANGED" then
        local cursor = GetCursorInfo()
        if secret(cursor) or cursor == "item" then pending = nil end
    elseif event == "PLAYER_REGEN_DISABLED" or event == "BAG_CONTAINER_UPDATE" then
        pending = nil
    end
end

function I.sort(onOpen)
    if I.sortBlocked or not C or not C.SortBags or E.InventoryBusy() or shown(MerchantFrame) or shown(LootFrame) then return false end
    local layout, contents = snapshot()
    if not layout or (onOpen and layout == lastLayout) then return false end
    pending = nil
    if not pcall(C.SortBags) then I.sortBlocked = true end
    if I.sortBlocked then return false end
    lastLayout, lastKeys, pending = layout, contents.positions, contents
    captureResult(true)
    if pending then
        -- No completion event is available. Bound the time to observe native
        -- updates, including a no-op sort. This never retries the action.
        C_Timer.After(1, function() if pending == contents then pending = nil end end)
    end
    return true
end
