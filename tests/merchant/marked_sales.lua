return function(newClient, eq)
    local s = newClient()
    local g = s.env
    local core, _, merchant = s.load(false, "EkoBags")
    local I, R, L = merchant.Inventory, merchant.Rules, merchant.L
    s.fire("PLAYER_LOGIN")
    core.Edit(merchant, "account", "junk", true)
    local keep = g.EkoBagsDB.keep
    local function mark(slot, quality, price)
        local item = s.item(slot, 200+slot, 2, price)
        item.quality, s.quality[item.hyperlink] = quality, quality
        R.set(item.itemID, item.hyperlink, "sell")
        return item
    end
    local good = mark(1, 3, 200)
    local gear = mark(2, 4, 50)
    s.classes[gear.hyperlink] = 4
    s.item(3, 203, 2, 3)
    s.gear["item:203"] = true
    mark(4, 2, 10).quest = true
    mark(5, 2, 10).isLocked = true
    mark(6, 2, 10).hasNoValue = true
    mark(7, 2, 10).hasLoot = true
    -- Simulate marks saved before the items lost their vendor prices.
    s.prices[mark(8, 2, 10).hyperlink] = nil
    s.prices[mark(9, 2, 10).hyperlink] = 0
    mark(10, 2, 50).purchase = { money = 10, currencyCount = 0, itemCount = 0, refundSeconds = 120 }
    s.classes[mark(11, 2, 10).hyperlink] = g.Enum.ItemClass.Questitem
    local rows, total, pending = I.scan(keep)
    eq(#rows, 3)
    eq(total, 506)
    eq(pending, true)
    s.merchant = true
    g.MerchantFrame:Show()
    s.fire("MERCHANT_SHOW")
    s.excluded[0] = true
    eq(I.offer(rows, keep), false)
    s.excluded[0] = false
    good.quality = 1
    eq(#I.scan(keep), 2)
    s.quality[good.hyperlink] = 1
    eq(I.offer(rows, keep), false)
    good.quality, s.quality[good.hyperlink] = 3, 3
    good.purchase = { money = 0, currencyCount = 1, itemCount = 0, refundSeconds = 60 }
    eq(I.offer(rows, keep), false)
    good.purchase = nil
    g.MerchantFrame.selectedTab = 2
    eq(I.offer(rows, keep), false)
    g.MerchantFrame.selectedTab = 1
    g.InRepairMode = function() return true end
    eq(I.offer(rows, keep), false)
    g.InRepairMode = function() return false end
    s.cursor = "item"
    eq(I.offer(rows, keep), false)
    s.cursor = nil
    local token = {}
    g.issecretvalue = function(value) return value == token end
    gear.quality = token
    eq(I.offer(rows, keep), false)
    eq(R.toggle(token, 0), false)
    gear.quality = 4
    eq(I.offer(I.scan(nil, true), keep), false)
    R.set(201, good.hyperlink, nil)
    eq(I.offer(rows, keep), false)
    R.set(201, good.hyperlink, "sell")
    eq(I.offer(rows, keep), false)
    eq(#s.sold, 0)
    s.click(L.review)
    local panel = g.EkoMerchantsReview
    eq(panel.total.text, L.total:format(3, "506"))
    eq(panel.sell.label.text, L.sell:format("506"))
    core.Edit(merchant, "account", "quick", true)
    local quick = merchant.Merchant.quick
    eq(quick.label.text, L.quickSell:format(1, "400"))
    core.Edit(merchant, "account", "gear", true)
    eq(quick.label.text, L.quickSell:format(3, "506"))
    R.set(201, good.hyperlink, "keep")
    eq(quick.label.text, L.quickSell:format(2, "106"))
    eq(panel.sell.label.text, L.sell:format("106"))
    R.set(201, good.hyperlink, "sell")
    core.Edit(merchant, "account", "gear", false)
    quick.handlers.OnClick(quick)
    eq(#s.sold, 1)
    eq(s.sold[1], 201)
    eq(panel.sell:IsShown(), false)
    s.click(L.refresh)
    s.click(L.sell:format("106"))
    eq(#s.sold, 3)
    eq(s.sold[2], 202)
    eq(s.sold[3], 203)

    -- Automatic sales use the very same rules for grays and explicitly marked items.
    s.fire("MERCHANT_CLOSED")
    mark(1, 3, 200)
    mark(2, 4, 50)
    s.item(3, 203, 2, 3)
    s.item(12, 212, 1, 10)
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 5)
    eq(s.sold[4], 201)
    eq(s.sold[5], 212)
    core.Edit(merchant, "account", "gear", true)
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 5)
    s.fire("MERCHANT_CLOSED")
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 7)
    eq(s.sold[6], 202)
    eq(s.sold[7], 203)
    eq(#s.errors, 0)
end
