local _, E = ...
-- Only carried bags. Bank and account storage use separate indices and interactions.
function E.LastBag()
    local inv = Constants and Constants.InventoryConstants
    if inv then return inv.NumBagSlots + (inv.NumReagentBagSlots or 0) end
    return NUM_TOTAL_BAG_FRAMES or NUM_BAG_SLOTS or 4
end

local function shown(frame)
    return frame and frame:IsShown()
end

function E.InventoryBusy()
    return InCombatLockdown() or GetCursorInfo() ~= nil or (SpellIsTargeting and SpellIsTargeting())
        or shown(TradeFrame) or shown(BankFrame) or shown(GuildBankFrame)
        or shown(MailFrame) or shown(AuctionHouseFrame) or shown(AuctionFrame)
end
