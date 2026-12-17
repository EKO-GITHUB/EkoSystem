local addon, B = ...
local E = EkoSystem
local C = C_Container
local I, R = {}, B.Rules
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

function I.canBrowse()
    return C and C.GetContainerItemInfo and C.GetContainerNumSlots and C_Item and C_Item.GetItemInfo
end

function I.canReview()
    return I.canBrowse() and C.GetContainerItemQuestInfo and C.GetContainerItemPurchaseInfo
        and C.GetBackpackSellJunkDisabled and C.GetBagSlotFlag and Enum and Enum.BagSlotFlags
        and Enum.BagSlotFlags.ExcludeJunkSell and Enum.ItemClass and Enum.ItemClass.Questitem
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

-- Observing a sale needs the same merchant context, even with both sale options off.
function I.merchantReady(opening)
    if E.InventoryBusy() then return false end
    local shown = I.merchantShown()
    if shown == nil or (not opening and not shown) then return false end
    local repairing = InRepairMode and InRepairMode()
    if secret(repairing) or repairing then return false end
    if shown then
        local visible, tab = MerchantFrame:IsVisible(), MerchantFrame.selectedTab
        if secret(visible) or not visible or secret(tab) or tab ~= 1 then return false end
    end
    local ok, active = pcall(C_PlayerInteractionManager.IsInteractingWithNpcOfType, Enum.PlayerInteractionType.Merchant)
    return ok and not secret(active) and active == true
end

function I.canSell()
    if not B.Merchant.active or not (B.settings.junk or B.settings.quick) or not I.saleAvailable() then return false end
    return I.merchantReady()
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

local function protected(bag, slot, item)
    if unsafe(item.isLocked) or unsafe(item.hasNoValue) or unsafe(item.hasLoot) then return true end
    local quest = C.GetContainerItemQuestInfo(bag, slot)
    if secret(quest) or not quest or unsafe(quest.isQuestItem) or unsafe(quest.isActive)
        or secret(quest.questID) or (quest.questID ~= nil and quest.questID ~= 0) then return true end
    -- Leave refunds that require the native confirmation dialog to Blizzard.
    local purchase = C.GetContainerItemPurchaseInfo(bag, slot, false)
    if secret(purchase) then return true end
    return purchase and (secret(purchase.money) or secret(purchase.itemCount) or secret(purchase.currencyCount)
        or purchase.money ~= 0 or purchase.itemCount ~= 0 or purchase.currencyCount ~= 0)
end

-- The Bags tab can edit rules for protected and unpriced items too. Only sale
-- candidates carry a revision, so management rows can never be offered.
local function describe(bag, slot, item, browsing)
    if secret(item.quality) or secret(item.iconFileID)
        or not positive(item.itemID) or not positive(item.stackCount)
        or secret(item.hyperlink) or type(item.hyperlink) ~= "string" or item.hyperlink == "" then return end
    if not browsing and protected(bag, slot, item) then return end
    local name, _, quality, _, _, _, _, _, equip, _, price, class = C_Item.GetItemInfo(item.hyperlink)
    if secret(name) or secret(quality) or secret(price) or secret(class) or secret(equip) then return end
    local loading = type(name) ~= "string" or type(price) ~= "number" or type(class) ~= "number"
        or type(quality) ~= "number" or type(item.quality) ~= "number" or type(equip) ~= "string"
    if not browsing then
        if loading then return nil, true end
        if quality < 0 or quality ~= item.quality or price <= 0 or class == Enum.ItemClass.Questitem then return end
    elseif not name and not secret(item.itemName) then
        name = item.itemName
    end
    return {
        bag = bag, slot = slot, id = item.itemID, link = item.hyperlink, name = name or "#" .. item.itemID,
        quality = item.quality, rule = R.get(item.itemID), revision = not browsing and R.revision,
        gear = class == 2 or class == 4 or equip ~= "",
        count = item.stackCount, value = (price or 0) * item.stackCount, icon = item.iconFileID,
    }, loading
end

local function inspect(bag, slot, keep, browsing)
    local item = C.GetContainerItemInfo(bag, slot)
    if secret(item) or not item then return end
    if not browsing and (not R.isJunk(item.itemID, item.quality) or (keep and keep[item.itemID])) then return end
    return describe(bag, slot, item, browsing)
end

function I.learnableName(bag, slot, item)
    if R.get(item.itemID) or excluded(bag) then return end
    local row = describe(bag, slot, item)
    if row and row.name ~= "" then return row.name end
end

function I.scan(keep, browsing)
    local list, total, pending = {}, 0, false
    if not I.canBrowse() or (not browsing and not I.canReview()) then return list, total, pending end
    for bag = 0, E.LastBag() do
        local slots = C.GetContainerNumSlots(bag)
        if secret(slots) or type(slots) ~= "number" or slots < 0 then return {}, 0, true end
        if slots > 0 and (browsing or not excluded(bag)) then
            for slot = 1, slots do
                local row, loading = inspect(bag, slot, keep, browsing)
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
    if row.revision ~= R.revision or not I.canSell() or excluded(row.bag) then return false end
    local fresh = inspect(row.bag, row.slot, keep)
    return fresh and fresh.id == row.id and fresh.count == row.count
        and fresh.quality == row.quality and fresh.rule == row.rule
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
