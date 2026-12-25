return function(newClient, eq)
    local s = newClient("deDE")
    local g = s.env
    local core, _, merchant = s.load(false, "EkoBags")
    local L = merchant.L
    s.fire("PLAYER_LOGIN")
    local names = {}
    local getItemInfo = g.C_Item.GetItemInfo
    for i, name in ipairs({ "Zinn", "messing", "Kupfer", "Gold", "feuer", "erz", "diamant", "Creme", "Bronze", "asche" }) do
        names[s.item(i, i, 1, i).hyperlink] = name
    end
    s.item(11, 3, 1, 3) -- The two copper stacks straddle the page boundary.
    g.C_Item.GetItemInfo = function(link)
        return names[link], select(2, getItemInfo(link))
    end
    local purchase = g.C_Container.GetContainerItemPurchaseInfo
    g.C_Container.GetContainerItemPurchaseInfo = nil
    core.Edit(merchant, "account", "junk", true)
    core.Edit(merchant, "account", "sellAll", true)
    eq(merchant.Merchant.active, false)
    g.SlashCmdList.EKOMERCHANTS()
    local panel = g.EkoMerchantsReview
    eq(panel.rows[1].item.id, 10)
    eq(panel.rows[8].item.slot, 3)
    eq(panel.total.text, L.itemTypes:format(10))
    s.clickButton(panel.rows[1].keep)
    eq(merchant.Rules.get(10), "keep")
    eq(merchant.Rules.get(1), nil)
    s.clickButton(panel.rows[1].keep)
    eq(merchant.Rules.get(10), nil)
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
    eq(panel.total.text, L.total:format(11, "58"))
    eq(panel.sell.label.text, L.sell:format("52"))
    for i, row in ipairs(panel.rows) do eq(row.item.slot, 11-i) end
    panel.next.handlers.OnClick(panel.next)
    eq(panel.rows[1].item.slot, 11)
    eq(panel.rows[2].item.id, 2)
    eq(panel.rows[3].item.id, 1)
    eq(panel.rows[4].item, nil)
    eq(panel.total.text, L.total:format(11, "58"))
    eq(panel.sell.label.text, L.sell:format("6"))
    eq(#s.sold, 0)
    eq(s.sorts, 0)
    eq(merchant.Inventory.scan()[1].id, 1)
    s.prices["item:1"] = 20
    s.click(L.sell:format("6"))
    eq(#s.sold, 0)
    eq(panel.sell:IsVisible(), false)
    s.click(L.refresh)
    s.click(L.sell:format("25"))
    eq(table.concat(s.sold, ","), "3,2,1")
    eq(s.slots[3].itemID, 3)
    eq(s.slots[11], nil)
    s.click(L.refresh)
    eq(panel.number.text, "1 / 1")
    eq(panel.total.text, L.total:format(8, "52"))
    core.Edit(merchant, "account", "junk", false)
    panel.sell.handlers.OnClick(panel.sell)
    eq(#s.sold, 3)
    eq(#s.errors, 0)
end
