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
    if secret(MerchantFrame) or not MerchantFrame then return end
    local forbidden = MerchantFrame:IsForbidden()
    if secret(forbidden) or forbidden then return end
    local shown = MerchantFrame:IsShown()
    if not secret(shown) then return shown end
end

function I.merchantInteracting()
    local check = C_PlayerInteractionManager and C_PlayerInteractionManager.IsInteractingWithNpcOfType
    local merchant = Enum and Enum.PlayerInteractionType and Enum.PlayerInteractionType.Merchant
    if not check or not merchant then return false end
    local ok, active = pcall(check, merchant)
    return ok and not secret(active) and active == true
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
    return I.merchantInteracting()
end

function I.canSell()
    if not B.Merchant.active or not (B.settings.junk or B.settings.quick) or not I.saleAvailable()
        or B.Restock.buying then return false end
    return I.merchantReady()
end

-- Deletion must distinguish known exclusions from an incomplete comparison.
local function knownFlag(value)
    return not secret(value) and type(value) == "boolean"
end

function I.excluded(bag)
    local flag
    if bag == 0 then flag = C.GetBackpackSellJunkDisabled()
    else flag = C.GetBagSlotFlag(bag, Enum.BagSlotFlags.ExcludeJunkSell) end
    if knownFlag(flag) then return flag end
end

local function positive(value)
    return not secret(value) and type(value) == "number" and value > 0
end

-- A rule applies to the whole item ID. A carried variant's own link and
-- no-value flag take precedence over the generic price for an absent item.
local function priced(item, price)
    return (not item or (knownFlag(item.hasNoValue) and not item.hasNoValue))
        and positive(price) and price % 1 == 0
end

-- Missing or restricted data cannot establish that a copy has no price.
local function unpriced(item, price)
    return knownFlag(item.hasNoValue) and (item.hasNoValue or (not secret(price) and price == 0))
end

function I.hasVendorPrice(id, item)
    if not C_Item or not C_Item.GetItemInfo then return false end
    if item and (secret(item.hyperlink) or type(item.hyperlink) ~= "string" or item.hyperlink == "") then return false end
    local ok, _, _, _, _, _, _, _, _, _, _, price = pcall(C_Item.GetItemInfo, item and item.hyperlink or id)
    return ok and priced(item, price), item and unpriced(item, price)
end

-- Check the visible Keep rows together, or a single ID just before writing.
-- A failed bag read cannot establish that the item is absent.
local function checkPrices(ids)
    if not next(ids) or not I.canBrowse() then return {} end
    local result, missing = {}, {}
    for bag = 0, E.LastBag() do
        local slots = C.GetContainerNumSlots(bag)
        if secret(slots) or type(slots) ~= "number" or slots < 0 or slots % 1 ~= 0 then return {} end
        for slot = 1, slots do
            local item = C.GetContainerItemInfo(bag, slot)
            if secret(item) or (item and not positive(item.itemID)) then return {} end
            if item and ids[item.itemID] and not missing[item.itemID] then
                local sellable, unsellable = I.hasVendorPrice(item.itemID, item)
                result[item.itemID] = result[item.itemID] ~= false and sellable
                missing[item.itemID] = unsellable
            end
        end
    end
    for id in pairs(ids) do
        if result[id] == nil then result[id] = I.hasVendorPrice(id) end
    end
    return result, missing
end

function I.markableIDs(ids)
    local ok, result, missing = pcall(checkPrices, ids)
    return ok and result or {}, ok and missing or {}
end

-- The second value is true only if a carried copy is known to have no price.
function I.canMark(id)
    local result, missing = I.markableIDs({ [id] = true })
    return result[id] == true, missing[id] == true
end

local function protected(bag, slot, item, discard)
    if not knownFlag(item.isLocked) or not knownFlag(item.hasNoValue) or not knownFlag(item.hasLoot) then return end
    if item.isLocked or item.hasNoValue or item.hasLoot then return true end
    local quest = C.GetContainerItemQuestInfo(bag, slot)
    if secret(quest) or not quest or not knownFlag(quest.isQuestItem) or not knownFlag(quest.isActive)
        or secret(quest.questID) then return end
    if quest.isQuestItem or quest.isActive or (quest.questID ~= nil and quest.questID ~= 0) then return true end
    -- Leave refunds that require the native confirmation dialog to Blizzard.
    local purchase = C.GetContainerItemPurchaseInfo(bag, slot, false)
    if secret(purchase) then return end
    if not purchase then return false end
    if secret(purchase.money) or secret(purchase.itemCount) or secret(purchase.currencyCount) then return end
    if discard then
        if secret(purchase.refundSeconds) then return end
        if purchase.refundSeconds ~= 0 then return true end
    end
    return purchase.money ~= 0 or purchase.itemCount ~= 0 or purchase.currencyCount ~= 0
end

-- Keep and Reset remain available on unpriced items. Only sale candidates
-- carry a revision, so management rows can never be offered.
local function describe(bag, slot, item, mode)
    local browsing, discard = mode == "browse", mode == "discard"
    if secret(item.quality) or secret(item.iconFileID)
        or not positive(item.itemID) or not positive(item.stackCount)
        or secret(item.hyperlink) or type(item.hyperlink) ~= "string" or item.hyperlink == "" then return nil, discard end
    if not browsing then
        local skip = protected(bag, slot, item, discard)
        if skip ~= false then return nil, discard and skip == nil end
    end
    local name, _, quality, _, _, _, _, _, equip, _, price, class = C_Item.GetItemInfo(item.hyperlink)
    if secret(name) or secret(quality) or secret(price) or secret(class) or secret(equip) then return nil, discard end
    local loading = type(name) ~= "string" or type(price) ~= "number" or type(class) ~= "number"
        or type(quality) ~= "number" or type(item.quality) ~= "number" or type(equip) ~= "string"
    if not browsing then
        if loading then return nil, true end
        if discard and (name == "" or quality ~= 0 or price < 0 or price % 1 ~= 0 or class < 0
            or class % 1 ~= 0 or secret(item.itemName) or (item.itemName and item.itemName ~= name)) then return nil, true end
        if quality < 0 or quality ~= item.quality or price <= 0 or class == Enum.ItemClass.Questitem then return end
    else
        if not priced(item, price) then price = 0 end
        if not name and not secret(item.itemName) then name = item.itemName end
    end
    return {
        bag = bag, slot = slot, id = item.itemID, link = item.hyperlink, name = name or "#" .. item.itemID,
        quality = item.quality, rule = R.get(item.itemID), revision = not browsing and R.revision,
        gear = class == 2 or class == 4 or equip ~= "",
        count = item.stackCount, value = (price or 0) * item.stackCount, icon = item.iconFileID,
    }, loading
end

function I.graySlot(bag, slot, item)
    if item.quality ~= 0 or R.get(item.itemID) == "keep" then return end
    return describe(bag, slot, item, "discard")
end

local function inspect(bag, slot, keep, browsing)
    local item = C.GetContainerItemInfo(bag, slot)
    if secret(item) or not item then return end
    if not browsing and (not R.isJunk(item.itemID, item.quality) or (keep and keep[item.itemID])) then return end
    return describe(bag, slot, item, browsing and "browse")
end

function I.learnableName(bag, slot, item)
    if R.get(item.itemID) or I.excluded(bag) ~= false then return end
    local row = describe(bag, slot, item)
    if row and row.name ~= "" then return row.name end
end

function I.scan(keep, browsing)
    local list, total, pending = {}, 0, false
    if not I.canBrowse() or (not browsing and not I.canReview()) then return list, total, pending end
    for bag = 0, E.LastBag() do
        local slots = C.GetContainerNumSlots(bag)
        if secret(slots) or type(slots) ~= "number" or slots < 0 then return {}, 0, true end
        if slots > 0 and (browsing or I.excluded(bag) == false) then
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
    if row.revision ~= R.revision or not I.canSell() or I.excluded(row.bag) ~= false then return false end
    local fresh = inspect(row.bag, row.slot, keep)
    return fresh and fresh.id == row.id and fresh.count == row.count
        and fresh.quality == row.quality and fresh.rule == row.rule
        and fresh.gear == row.gear and fresh.value == row.value and fresh.link == row.link
end

-- Never invoke the bulk vendor API. It cannot honor the player's per-item keep list.
-- A request is not a receipt. The merchant and subsequent bag updates confirm sales.
-- Paced sales offer one index per call. Validate the entire selection before
-- the first request, then recheck the original row just before each request.
function I.offer(page, keep, current, index)
    if not index or index == 1 then
        for _, row in ipairs(page) do
            if not matches(row, keep) then return false end
        end
    end
    for i = index or 1, index or #page do
        local row = page[i]
        if not matches(row, keep) or (current and not current()) then return false end
        requesting = true
        if not E.Diagnostics.Call(B.name, "sale", "UseContainerItem", C.UseContainerItem, row.bag, row.slot) then
            I.saleBlocked = true
        end
        requesting = false
        if I.saleBlocked then return false end
    end
    return true
end
