local _, B = ...
local E, C = EkoSystem, C_Container
local bag = Enum and Enum.BagIndex and Enum.BagIndex.Keyring
local K = {}
B.Keyring = K

local opening, plan, blocked, clearBlocked
local events = CreateFrame("Frame")

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

function K.cancel(keys)
    -- An older observation timeout must not cancel a newly queued opening.
    if opening and (not keys or keys == plan) then
        opening.cancelled = true
        opening, plan = nil, nil
        events:UnregisterAllEvents()
    end
end

function K.block(clear)
    blocked = true
    clearBlocked = clearBlocked or clear
    K.cancel()
end

events:SetScript("OnEvent", function(_, event)
    if event == "ITEM_LOCK_CHANGED" or event == "ITEM_UNLOCKED" then
        B.Inventory.observe(event)
    else
        K.cancel()
    end
end)

-- Each key's rank in the original physical order is its final slot. A gap
-- before the next key is always empty, even when it was the previous source.
local function nextKey(keys)
    for dest, key in ipairs(keys) do
        if key.slot > dest then return key, dest end
    end
end

local function available()
    return not blocked and not secret(bag) and type(bag) == "number" and bag < 0
        and C and C.PickupContainerItem and C.GetContainerItemInfo
        and C_Cursor and C_Cursor.GetCursorItem and GetCursorInfo and ClearCursor
        and C_ActionBar and C_ActionBar.ShouldShowKeyring
        and C_PlayerInteractionManager and C_PlayerInteractionManager.IsInteractingWithNpcOfType
        and Enum.PlayerInteractionType and Enum.PlayerInteractionType.Merchant
end

-- Listen during the view's next-frame delay too. A drag, an interaction or
-- closing the window retires this opening even if everything looks idle later.
function K.arm(token)
    K.cancel()
    if not available() then return end
    for _, event in ipairs({ "GLOBAL_MOUSE_DOWN", "PLAYER_INTERACTION_MANAGER_FRAME_SHOW",
        "MERCHANT_SHOW", "LOOT_OPENED", "GAME_PAD_ACTIVE_CHANGED", "PLAYER_LEAVING_WORLD",
        "ITEM_LOCK_CHANGED", "ITEM_UNLOCKED" }) do
        if not E.Listen(events, event) then
            events:UnregisterAllEvents()
            return
        end
    end
    opening = token
end

function K.begin(keys)
    if not opening or not available() or not nextKey(keys) then K.cancel() return end
    plan = keys
    return true
end

-- The source may disappear one update before the destination is populated.
-- Only tolerate that one missing key, and never count it as confirmation.
function K.matches(expected, actual, missing)
    if #expected ~= #actual + (missing and 1 or 0) then return false end
    for i, key in ipairs(expected) do
        if i ~= missing then
            local other = actual[missing and i > missing and i-1 or i]
            if key.slot ~= other.slot or key.identity ~= other.identity or key.link ~= other.link then return false end
        end
    end
    return true
end

-- Even another copy of this item on the cursor is not ours. Both clients
-- expose its bag and slot through the cursor's ItemLocation.
local function emptyCursor()
    local kind = GetCursorInfo()
    if secret(kind) or kind ~= nil then return false end
    local location = C_Cursor.GetCursorItem()
    return not secret(location) and location == nil
end

local function owns(key)
    local kind, id, link = GetCursorInfo()
    if secret(kind) or secret(id) or secret(link) or kind ~= "item" or id ~= key.id
        or (link and key.link and link ~= key.link) then return false end
    local location = C_Cursor.GetCursorItem()
    if secret(location) or not location or not location.GetBagAndSlot then return false end
    local from, slot = location:GetBagAndSlot()
    return not secret(from) and not secret(slot) and from == bag and slot == key.slot
end

local function safe(keys)
    if plan ~= keys or not available() or not B.active or not B.settings.sort
        or not B.View.available() or B.Inventory.busy() then return false end
    local visible = ContainerFrameCombinedBags:IsVisible()
    local enabled = C_ActionBar.ShouldShowKeyring()
    return not secret(visible) and visible and not secret(enabled) and enabled == true
end

local function transfer(keys, key, dest, layout, snapshot)
    if not safe(keys) or not emptyCursor() or snapshot() ~= layout then return end
    local target = C.GetContainerItemInfo(bag, dest)
    if secret(target) or target ~= nil or not safe(keys) or not emptyCursor() then return end
    K.moving = true
    C.PickupContainerItem(bag, key.slot)
    -- The pickup may synchronously trigger another addon's handlers. Check
    -- the whole layout again, allowing just our source to be held or locked.
    if not safe(keys) or not owns(key) or snapshot(key) ~= layout then return end
    target = C.GetContainerItemInfo(bag, dest)
    if secret(target) or target ~= nil or not safe(keys) or not owns(key) then return end
    C.PickupContainerItem(bag, dest)
    return plan == keys and emptyCursor()
end

local function release(key)
    if not clearBlocked and owns(key) then ClearCursor() end
end

-- Submit at most one pair of calls. The caller must observe this exact
-- position change before authorizing another pair. Never retain a cursor.
function K.move(layout, current, snapshot)
    local keys = plan
    if not keys then return end
    local key, dest = nextKey(keys)
    if not key or not K.matches(keys, current) then K.cancel(keys) return end
    local ok, sent = E.Diagnostics.Call(B.name, "keyring", "Transfer", transfer, keys, key, dest, layout, snapshot)
    if not ok or not sent then
        if K.moving and not E.Diagnostics.Call(B.name, "keyring", "Release", release, key) then K.block(true) end
        if not ok then K.block() end
        K.cancel(keys)
        K.moving = nil
        return
    end
    K.moving = nil
    key.slot = dest
    return { keys = keys, dest = dest }
end
