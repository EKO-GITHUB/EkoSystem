return function(s, eq, E, M)
    local g, I = s.env, M.Inventory
    E.Edit(M, "account", "junk", true)
    eq(M.Merchant.active, true)
    s.item(1, 101, 2, 100)
    s.item(2, 102, 3, 10)
    s.item(3, 103, 1, 200).quality = 1
    s.item(4, 104, 1, 100).isLocked = true
    s.item(5, 105, 1, 100).quest = true
    s.item(6, 106, 1, 100).hasNoValue = true
    s.item(7, 107, 1, 100).hasLoot = true
    s.item(8, 108, 1, nil)
    s.item(9, 109, 1, 0)
    local rows, total, pending = I.scan({})
    eq(#rows, 2)
    eq(total, 230)
    eq(pending, true)
    eq(I.offer(rows, {}), false)
    s.excluded[0] = true
    eq(#I.scan({}), 0)
    s.excluded[0] = false
    g.MerchantFrame:Show()
    s.merchant = true
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 0)
    s.slots[2].stackCount = 4
    eq(I.offer(rows, {}), false)
    s.slots[2].stackCount = 3
    eq(I.offer(rows, { [102] = true }), false)
    eq(#s.sold, 0)

    eq(s.button(M.L.review).icon.texture, M.icon)
    s.click(M.L.review)
    local review = g.EkoMerchantsReview
    eq(review.icon.texture, M.icon)
    eq(review.rows[1].icon.texture, 1101)
    review.rows[1].handlers.OnEnter(review.rows[1])
    eq(g.GameTooltip.text, "item:101")
    eq(g.GameTooltip.hint, "#101")
    review.rows[1].handlers.OnLeave(review.rows[1])
    local keep = review.rows[1].keep
    keep.handlers.OnEnter(keep)
    eq(g.GameTooltip.text, M.L.keep)
    eq(g.GameTooltip.hint, "item:101   #101")
    s.clickButton(keep)
    eq(g.GameTooltip.hint, "item:102   #102")
    keep.handlers.OnLeave(keep)
    eq(g.GameTooltip:IsShown(), false)
    eq(review.rows[1].icon.texture, 1102)
    eq(g.EkoBagsDB.keep[101], "item:101")
    s.click(M.L.kept)
    eq(review.rows[1].icon.texture, 1101)
    g.C_Item.GetItemIconByID = nil
    s.click(M.L.kept)
    eq(review.rows[1].icon.texture, M.icon)
    s.click(M.L.sale)
    eq(review.rows[1].icon.texture, 1102)
    s.click(M.L.sell:format("30"))
    eq(g.EkoMerchantsReview.sell:IsShown(), false)
    s.click(M.L.refresh)
    eq(#s.sold, 1)
    eq(s.sold[1], 102)
    s.fire("MERCHANT_CLOSED")
    eq(g.EkoMerchantsReview:IsShown(), false)

    s.item(2, 202, 2, 10)
    s.item(3, 203, 2, 10)
    local nextPage = I.scan(g.EkoBagsDB.keep)
    s.afterSale = function() s.merchant = false end
    eq(I.offer(nextPage, g.EkoBagsDB.keep), false)
    eq(#s.sold, 2)
    eq(s.sold[2], 202)
    eq(s.slots[3].itemID, 203)
    s.merchant, s.afterSale = true, nil
    eq(g.SLASH_EKOMERCHANTS1, "/ekomerchants")
    eq(g.SLASH_EKOMERCHANTS2, "/ekobags")
    eq(g.SLASH_EKOMERCHANTS3, nil)
    g.SlashCmdList.EKOMERCHANTS()
    s.fire("BAG_UPDATE_DELAYED")
    eq(g.EkoMerchantsReview.sell:IsShown(), false)
    s.click(M.L.refresh)
    eq(g.EkoMerchantsReview.sell:IsShown(), true)
end
