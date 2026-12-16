local addon, B = ...
local E = EkoSystem
local C = C_Container
local I = {}
B.Inventory = I
local lastLayout, pending

-- A blocked action may return normally. A successful pcall alone proves nothing.
local guard = CreateFrame("Frame")
guard:SetScript("OnEvent", function(_, _, source, action)
    if issecretvalue and (issecretvalue(source) or issecretvalue(action)) then return end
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

-- Read physical inventory in bag and slot order. Keep only scalar values, since
-- the same item table can change in place. Ignore filters, cooldowns and art.
local function snapshot()
    local slots, totals, identities = {}, {}, {}
    for bag = 0, E.LastBag() do
        local size = C.GetContainerNumSlots(bag)
        if secret(size) or not size then return end
        slots[#slots+1] = "/" .. size
        totals["bag" .. bag] = size
        for slot = 1, size do
            local item = C.GetContainerItemInfo(bag, slot)
            if secret(item) then return end
            if item then
                if secret(item.isLocked) or item.isLocked then return end
                local id, count = item.itemID, item.stackCount
                if secret(id) or secret(count) or not id then return end
                local key
                if location then
                    location:SetBagAndSlot(bag, slot)
                    local valid = location:IsValid()
                    if secret(valid) or not valid then return end
                    key = C_Item.GetItemGUID(location)
                else
                    key = item.hyperlink
                end
                if secret(key) or (location and not key) then return end
                count = count or 1
                slots[#slots+1] = id .. ":" .. (key or "") .. ":" .. count
                totals[id] = (totals[id] or 0) + count
                if key then identities[key] = true end
            else
                slots[#slots+1] = "-"
            end
        end
    end
    return table.concat(slots, ";"), { totals = totals, identities = identities }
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

local function captureResult()
    local layout, contents = snapshot()
    if not layout or layout == lastLayout then return end
    if rearranged(pending, contents) then
        lastLayout = layout
    else
        pending = nil
    end
end

function I.observe(event)
    if not pending then return end
    if event == "PLAYER_REGEN_DISABLED" or event == "BAG_CONTAINER_UPDATE"
        or (event == "CURSOR_CHANGED" and GetCursorInfo() == "item") then
        pending = nil
    elseif event == "BAG_UPDATE_DELAYED" and not InCombatLockdown() then
        captureResult()
    end
end

function I.sort(onOpen)
    if I.sortBlocked or not C or not C.SortBags or E.InventoryBusy() or shown(MerchantFrame) or shown(LootFrame) then return false end
    local layout, contents = snapshot()
    if not layout or (onOpen and layout == lastLayout) then return false end
    pending = nil
    if not pcall(C.SortBags) then I.sortBlocked = true end
    if I.sortBlocked then return false end
    lastLayout, pending = layout, contents
    captureResult()
    if pending then
        -- No completion event is available. Bound the time to observe native
        -- updates, including a no-op sort. This never retries the action.
        C_Timer.After(1, function() if pending == contents then pending = nil end end)
    end
    return true
end
