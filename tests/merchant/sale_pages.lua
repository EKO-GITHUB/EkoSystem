return function(newClient, eq)
    local s = newClient("deDE")
    local g = s.env
    local core, _, merchant = s.load(false, "EkoBags")
    local L = merchant.L
    s.fire("PLAYER_LOGIN")
    for i = 1, 10 do s.item(i, i, 1, i) end
    local purchase = g.C_Container.GetContainerItemPurchaseInfo
    g.C_Container.GetContainerItemPurchaseInfo = nil
    core.Edit(merchant, "account", "junk", true)
    eq(merchant.Merchant.active, false)
    g.SlashCmdList.EKOMERCHANT()
    local panel = g.EkoMerchantReview
    eq(panel.rows[1].item.id, 1)
    s.click(L.sale)
    eq(panel.note.text, L.merchantUnavailable)
    eq(panel.sell:IsVisible(), false)
    panel:Hide()
    g.C_Container.GetContainerItemPurchaseInfo = purchase
    core.Refresh()
    g.MerchantFrame:Show()
    s.merchant = true
    s.fire("MERCHANT_SHOW")
    s.click(L.review)
    eq(panel.total.text, L.total:format(10, "55"))
    eq(panel.sell.label.text, L.sell:format("36"))
    panel.next.handlers.OnClick(panel.next)
    eq(panel.rows[1].item.id, 9)
    eq(panel.rows[3].item, nil)
    eq(panel.total.text, L.total:format(10, "55"))
    eq(panel.sell.label.text, L.sell:format("19"))
    s.prices["item:10"] = 20
    s.click(L.sell:format("19"))
    eq(#s.sold, 0)
    eq(panel.sell:IsVisible(), false)
    s.click(L.refresh)
    s.click(L.sell:format("29"))
    eq(#s.sold, 2)
    eq(s.sold[1], 9)
    eq(s.sold[2], 10)
    s.click(L.refresh)
    eq(panel.number.text, "1 / 1")
    eq(panel.total.text, L.total:format(8, "36"))
    core.Edit(merchant, "account", "junk", false)
    panel.sell.handlers.OnClick(panel.sell)
    eq(#s.sold, 2)
    eq(#s.errors, 0)
end
