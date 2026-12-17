local _, E = ...
-- Only carried bags. Bank and account storage use separate indices and interactions.
function E.LastBag()
    local inv = Constants and Constants.InventoryConstants
    if inv then return inv.NumBagSlots + (inv.NumReagentBagSlots or 0) end
    return NUM_TOTAL_BAG_FRAMES or NUM_BAG_SLOTS or 4
end

local function busy(value)
    return (issecretvalue and issecretvalue(value)) or value
end

local function shown(frame)
    return frame and (busy(frame:IsForbidden()) or busy(frame:IsShown()))
end

function E.InventoryCursor()
    if not GetCursorInfo then return true end
    return busy(GetCursorInfo())
end

-- Recheck interactions while holding an owned keyring pickup.
function E.InventoryInteractionBusy()
    return busy(InCombatLockdown()) or (SpellIsTargeting and busy(SpellIsTargeting()))
        or shown(TradeFrame) or shown(BankFrame) or shown(GuildBankFrame)
        or shown(MailFrame) or shown(AuctionHouseFrame) or shown(AuctionFrame)
end

function E.InventoryBusy()
    return E.InventoryInteractionBusy() or E.InventoryCursor() ~= nil
end
