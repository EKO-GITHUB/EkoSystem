local addon, B = ...
local E = EkoSystem
local C = C_Container
local I = {}
B.Inventory = I

-- A blocked action may return normally. A successful pcall alone proves nothing.
local guard = CreateFrame("Frame")
guard:SetScript("OnEvent", function(_, _, source, action)
    if source ~= addon then return end
    if type(action) == "string" and action:find("SortBags", 1, true) then
        I.sortBlocked = true
    elseif type(action) == "string" and action:find("UseContainerItem", 1, true) then
        I.saleBlocked = true
    else
        return
    end
    E.Widgets.Message(B.name, tostring(action) .. "  /  " .. E.L.no)
end)

function I.watch(enabled)
    guard:UnregisterAllEvents()
    if enabled then
        E.Listen(guard, "ADDON_ACTION_BLOCKED")
        E.Listen(guard, "ADDON_ACTION_FORBIDDEN")
    end
end

-- Only carried bags. Bank and account storage use separate indices and interactions.
local function lastBag()
    local inv = Constants and Constants.InventoryConstants
    if inv then return inv.NumBagSlots + (inv.NumReagentBagSlots or 0) end
    return NUM_TOTAL_BAG_FRAMES or NUM_BAG_SLOTS or 4
end

function I.capacity()
    local free, total = 0, 0
    for bag = 0, lastBag() do
        total = total + C.GetContainerNumSlots(bag)
        free = free + (C.GetContainerNumFreeSlots(bag) or 0)
    end
    return free, total
end

local function shown(frame)
    return frame and frame:IsShown()
end

local function busy()
    return InCombatLockdown() or GetCursorInfo() ~= nil or (SpellIsTargeting and SpellIsTargeting())
        or shown(TradeFrame) or shown(BankFrame) or shown(GuildBankFrame)
        or shown(MailFrame) or shown(AuctionHouseFrame) or shown(AuctionFrame)
end

function I.sort()
    if I.sortBlocked or not C or not C.SortBags or busy() or shown(MerchantFrame) or shown(LootFrame) then return false end
    for bag = 0, lastBag() do
        for slot = 1, C.GetContainerNumSlots(bag) do
            local item = C.GetContainerItemInfo(bag, slot)
            if item and item.isLocked then return false end
        end
    end
    if not pcall(C.SortBags) then I.sortBlocked = true end
    return not I.sortBlocked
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

function I.canSell()
    return I.saleAvailable() and not busy() and shown(MerchantFrame)
        and C_PlayerInteractionManager.IsInteractingWithNpcOfType(Enum.PlayerInteractionType.Merchant)
end

local function excluded(bag)
    if bag == 0 then return C.GetBackpackSellJunkDisabled() end
    return C.GetBagSlotFlag(bag, Enum.BagSlotFlags.ExcludeJunkSell)
end

local function inspect(bag, slot, keep)
    local item = C.GetContainerItemInfo(bag, slot)
    if not item or item.quality ~= 0 or item.isLocked or item.hasNoValue or item.hasLoot
        or not item.itemID or keep[item.itemID] or not item.hyperlink or not item.stackCount then return end
    local quest = C.GetContainerItemQuestInfo(bag, slot)
    if not quest or quest.isQuestItem or (quest.questID and quest.questID > 0) or quest.isActive then return end
    local name, _, quality, _, _, _, _, _, _, _, price, class = C_Item.GetItemInfo(item.hyperlink)
    if not name or not price then return nil, true end
    if quality ~= 0 or price <= 0 or class == Enum.ItemClass.Questitem then return end
    return {
        bag = bag, slot = slot, id = item.itemID, link = item.hyperlink, name = name,
        count = item.stackCount, value = price * item.stackCount, icon = item.iconFileID,
    }
end

function I.scan(keep)
    local list, total, pending = {}, 0, false
    if not I.canReview() then return list, total, pending end
    for bag = 0, lastBag() do
        local slots = C.GetContainerNumSlots(bag)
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
        and fresh.value == row.value and fresh.link == row.link
end

-- Never invoke the bulk vendor API. It cannot honor the player's per-item keep list.
-- A request is not a receipt. The merchant and subsequent bag updates confirm sales.
function I.offer(page, keep)
    for _, row in ipairs(page) do
        if not matches(row, keep) then return false end
    end
    for _, row in ipairs(page) do
        if not matches(row, keep) then return false end
        if not pcall(C.UseContainerItem, row.bag, row.slot) then I.saleBlocked = true end
        if I.saleBlocked then return false end
    end
    return true
end
