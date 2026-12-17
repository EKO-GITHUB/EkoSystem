local addon, B = ...
local E = EkoSystem
local C = C_Container
local I = {}
B.Inventory = I

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

-- A blocked action may return normally. A successful pcall alone proves nothing.
local guard = CreateFrame("Frame")
local requesting
guard:SetScript("OnEvent", function(_, _, source, action)
    if secret(source) or secret(action) then
        if requesting then I.saleBlocked = true end
        return
    end
    if source ~= addon then return end
    if type(action) ~= "string" or not action:find("UseContainerItem", 1, true) then return end
    I.saleBlocked = true
    E.Widgets.Message(B.name, tostring(action) .. "  /  " .. E.L.no)
end)

function I.watch(enabled)
    guard:UnregisterAllEvents()
    if enabled then
        E.Listen(guard, "ADDON_ACTION_BLOCKED")
        E.Listen(guard, "ADDON_ACTION_FORBIDDEN")
    end
end

function I.canReview()
    return C and C.GetContainerItemInfo and C.GetContainerItemQuestInfo and C.GetContainerNumSlots
        and C.GetBackpackSellJunkDisabled and C.GetBagSlotFlag and Enum and Enum.BagSlotFlags
        and Enum.BagSlotFlags.ExcludeJunkSell and Enum.ItemClass and Enum.ItemClass.Questitem
        and C_Item and C_Item.GetItemInfo
end

function I.saleAvailable()
    return not I.saleBlocked and I.canReview() and C.UseContainerItem
        and C_PlayerInteractionManager and C_PlayerInteractionManager.IsInteractingWithNpcOfType
        and Enum.PlayerInteractionType and Enum.PlayerInteractionType.Merchant
end

-- Only a known hidden frame can still be waiting for Blizzard's show handler.
function I.merchantShown()
    if not MerchantFrame then return end
    local forbidden = MerchantFrame:IsForbidden()
    if secret(forbidden) or forbidden then return end
    local shown = MerchantFrame:IsShown()
    if not secret(shown) then return shown end
end

function I.canSell()
    if not I.saleAvailable() or E.InventoryBusy() or not I.merchantShown() then return false end
    local visible, tab = MerchantFrame:IsVisible(), MerchantFrame.selectedTab
    if secret(visible) or not visible or secret(tab) or tab ~= 1 then return false end
    local ok, active = pcall(C_PlayerInteractionManager.IsInteractingWithNpcOfType, Enum.PlayerInteractionType.Merchant)
    return ok and not secret(active) and active == true
end

-- These exclusion flags are non-nullable on both clients. Fail closed if unknown.
local function unsafe(flag)
    return secret(flag) or flag ~= false
end

local function excluded(bag)
    if bag == 0 then return unsafe(C.GetBackpackSellJunkDisabled()) end
    return unsafe(C.GetBagSlotFlag(bag, Enum.BagSlotFlags.ExcludeJunkSell))
end

local function positive(value)
    return not secret(value) and type(value) == "number" and value > 0
end

local function inspect(bag, slot, keep)
    local item = C.GetContainerItemInfo(bag, slot)
    if secret(item) or not item or secret(item.quality) or item.quality ~= 0
        or unsafe(item.isLocked) or unsafe(item.hasNoValue) or unsafe(item.hasLoot) or secret(item.iconFileID)
        or not positive(item.itemID) or keep[item.itemID] or not positive(item.stackCount)
        or secret(item.hyperlink) or type(item.hyperlink) ~= "string" or item.hyperlink == "" then return end
    local quest = C.GetContainerItemQuestInfo(bag, slot)
    if secret(quest) or not quest or unsafe(quest.isQuestItem) or unsafe(quest.isActive)
        or secret(quest.questID) or (quest.questID ~= nil and quest.questID ~= 0) then return end
    local name, _, quality, _, _, _, _, _, equip, _, price, class = C_Item.GetItemInfo(item.hyperlink)
    if secret(name) or secret(quality) or secret(equip) or secret(price) or secret(class) then return end
    if type(name) ~= "string" or type(price) ~= "number" or type(class) ~= "number"
        or type(equip) ~= "string" then return nil, true end
    if quality ~= 0 or price <= 0 or class == Enum.ItemClass.Questitem then return end
    return {
        bag = bag, slot = slot, id = item.itemID, link = item.hyperlink, name = name,
        gear = class == 2 or class == 4 or equip ~= "",
        count = item.stackCount, value = price * item.stackCount, icon = item.iconFileID,
    }
end

function I.scan(keep)
    local list, total, pending = {}, 0, false
    if not I.canReview() then return list, total, pending end
    for bag = 0, E.LastBag() do
        local slots = C.GetContainerNumSlots(bag)
        if secret(slots) or type(slots) ~= "number" or slots < 0 then return {}, 0, true end
        if slots > 0 and not excluded(bag) then
            for slot = 1, slots do
                local row, loading = inspect(bag, slot, keep)
                if loading then pending = true end
                if row then
                    list[#list+1] = row
                    total = total + row.value
                end
            end
        end
    end
    return list, total, pending
end

local function matches(row, keep)
    if not I.canSell() or excluded(row.bag) then return false end
    local fresh = inspect(row.bag, row.slot, keep)
    return fresh and fresh.id == row.id and fresh.count == row.count
        and fresh.gear == row.gear and fresh.value == row.value and fresh.link == row.link
end

-- Never invoke the bulk vendor API. It cannot honor the player's per-item keep list.
-- A request is not a receipt. The merchant and subsequent bag updates confirm sales.
function I.offer(page, keep, current)
    for _, row in ipairs(page) do
        if not matches(row, keep) then return false end
    end
    for _, row in ipairs(page) do
        if not matches(row, keep) or (current and not current()) then return false end
        requesting = true
        if not pcall(C.UseContainerItem, row.bag, row.slot) then I.saleBlocked = true end
        requesting = false
        if I.saleBlocked then return false end
    end
    return true
end
