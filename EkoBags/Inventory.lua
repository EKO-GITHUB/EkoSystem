local addon, B = ...
local E = EkoSystem
local C = C_Container
local I = {}
B.Inventory = I

-- A blocked action may return normally. A successful pcall alone proves nothing.
local guard = CreateFrame("Frame")
guard:SetScript("OnEvent", function(_, _, source, action)
    if source ~= addon then return end
    if type(action) ~= "string" or not action:find("SortBags", 1, true) then return end
    I.sortBlocked = true
    E.Widgets.Message(B.name, tostring(action) .. "  /  " .. E.L.no)
end)

function I.watch(enabled)
    guard:UnregisterAllEvents()
    if enabled then
        E.Listen(guard, "ADDON_ACTION_BLOCKED")
        E.Listen(guard, "ADDON_ACTION_FORBIDDEN")
    end
end

local function shown(frame) return frame and frame:IsShown() end

function I.sort()
    if I.sortBlocked or not C or not C.SortBags or E.InventoryBusy() or shown(MerchantFrame) or shown(LootFrame) then return false end
    for bag = 0, E.LastBag() do
        for slot = 1, C.GetContainerNumSlots(bag) do
            local item = C.GetContainerItemInfo(bag, slot)
            if item and item.isLocked then return false end
        end
    end
    if not pcall(C.SortBags) then I.sortBlocked = true end
    return not I.sortBlocked
end
