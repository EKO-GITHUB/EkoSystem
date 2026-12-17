-- Merchant observations use Blizzard's oldest-first buyback order. Keep the
-- two event sources independent so either may arrive before the other.
return function(newClient, saved, prepare)
    local s = newClient()
    local g = s.env
    if saved then g.EkoUIDB, g.EkoBagsDB = saved.EkoUIDB, saved.EkoBagsDB end
    local list = {}
    g.GetNumBuybackItems = function() return #list end
    g.GetBuybackItemInfo = function(i)
        local row = list[i]
        return "item:" .. row.id, 1000, 20, row.count, -1, true, false
    end
    g.C_MerchantFrame = { GetBuybackItemID = function(i) return list[i].id end }
    function s.append(id, count)
        if #list == 12 then table.remove(list, 1) end
        list[#list+1] = { id = id, count = count }
    end
    function s.acquire(slot, id, count, quality)
        local item = s.item(slot, id, count, 10)
        item.quality = quality or 2
        s.quality[item.hyperlink] = item.quality
        s.fire("BAG_UPDATE_DELAYED")
        return item
    end
    function s.open(hidden)
        s.merchant = true
        if not hidden then g.MerchantFrame:Show() end
        s.fire("MERCHANT_SHOW")
        if hidden then g.MerchantFrame:Show() end
    end
    function s.close()
        s.merchant = false
        g.MerchantFrame:Hide()
        s.fire("MERCHANT_CLOSED")
    end
    function s.sell(slot, bagFirst)
        local item = s.slots[slot]
        if bagFirst then
            s.slots[slot] = nil
            s.fire("BAG_UPDATE_DELAYED")
        end
        s.append(item.itemID, item.stackCount)
        s.fire("MERCHANT_UPDATE")
        if not bagFirst then
            s.slots[slot] = nil
            s.fire("BAG_UPDATE_DELAYED")
        end
    end
    function s.count(id)
        local db = g.EkoBagsDB
        return db and db.junkVisits and db.junkVisits[id]
    end
    if prepare then prepare(s, g) end
    local core, _, merchant = s.load(false, "EkoBags")
    s.fire("PLAYER_LOGIN")
    return s, g, core, merchant, list
end
