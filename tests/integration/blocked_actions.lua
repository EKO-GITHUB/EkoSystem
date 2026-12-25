return function(s, eq, E, B, M)
    local g, I = s.env, M.Inventory
    s.fire("ADDON_ACTION_BLOCKED", "OtherAddon", "SortBags()")
    eq(B.Inventory.sortBlocked, nil)
    s.fire("ADDON_ACTION_BLOCKED", "EkoBags", "OtherFeature()")
    eq(I.saleBlocked, nil)
    s.fire("ADDON_ACTION_BLOCKED", "EkoBags", "C_Container.SortBags()")
    eq(B.Inventory.sortBlocked, true)
    eq(I.canSell(), true)

    local request = g.C_Container.UseContainerItem
    g.C_Container.UseContainerItem = nil
    eq(not I.canSell(), true)
    eq(M:Hint(), M.L.merchantUnavailable)
    g.C_Container.UseContainerItem = function()
        s.fire("ADDON_ACTION_FORBIDDEN", "EkoMerchants", "UseContainerItem()")
    end
    s.click(M.L.sell:format("20"))
    eq(I.saleBlocked, true)
    eq(#s.sold, 2)
    g.C_Container.UseContainerItem = request
    eq(I.offer(I.scan(g.EkoBagsDB.keep), g.EkoBagsDB.keep), false)
    eq(#s.sold, 2)

    E.Edit(M, "account", "junk", false)
    eq(M.Merchant.active, false)
    eq(next(M.Merchant.events), nil)
    eq(g.EkoBagsDB.keep[101], "item:101")
    B:Disable()
    eq(s.combined, false)
    eq(#s.errors, 0)
end
