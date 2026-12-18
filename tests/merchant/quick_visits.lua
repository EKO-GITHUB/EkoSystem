local quickClient = dofile("tests/merchant/fixtures/quick_sell.lua")

return function(newClient, eq)
    -- A saved opt-in takes effect on the first opening, even without EkoBags.
    local s, g, core, merchant = quickClient(newClient)
    for i = 1, 23 do s.item(i, i, 1, 10) end
    g.MerchantFrame:Show()
    core.Refresh()
    eq(#s.sold, 0)
    s.fire("MERCHANT_SHOW")
    eq(table.concat(s.sold, ","), "1,2,3,4,5,6,7,8")
    local button = merchant.Merchant.quick
    eq(button.label.text, merchant.L.limitReached)
    core.Edit(merchant, "account", "quick", false)
    core.Undo()
    core.Edit(merchant, "account", "limit", 20)
    s.fire("MERCHANT_SHOW")
    s.fire("BAG_UPDATE_DELAYED")
    s.fire("BAG_SLOT_FLAGS_UPDATED")
    s.fire("ITEM_DATA_LOAD_RESULT")
    g.MerchantFrame:Hide()
    g.MerchantFrame:Show()
    s.tick()
    eq(#s.sold, 8)
    eq(button.label.text, merchant.L.quickSell:format(4, "40"))
    button.handlers.OnClick(button)
    eq(#s.sold, 12)
    eq(button:IsEnabled(), false)
    s.fire("MERCHANT_CLOSED")
    core.Edit(merchant, "character", "quick", false)
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 12)
    core.Undo()
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 12)
    s.fire("MERCHANT_CLOSED")
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 23)
    eq(#s.errors, 0)

    -- When the event arrives first, only its priced, eligible stacks can be sold.
    s, g, core, merchant = quickClient(newClient)
    s.item(1, 1, 1, 10)
    s.item(2, 2, 1, nil)
    s.item(3, 3, 1, 20).quest = true
    s.item(4, 4, 1, 20).hasNoValue = true
    s.item(5, 5, 1, 20).hasLoot = true
    s.item(6, 6, 1, 20).isLocked = true
    s.item(7, 7, 1, 20).quality = 1
    s.item(8, 8, 1, 0)
    s.item(9, 9, 1, 20)
    s.gear["item:9"] = true
    g.EkoBagsDB.keep[10] = "item:10"
    s.item(10, 10, 1, 20)
    s.sizes[1], s.excluded[1] = 1, true
    s.contents[1] = { s.item(11, 11, 1, 20) }
    s.slots[11] = nil
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 0)
    s.prices["item:2"] = 20
    s.fire("ITEM_DATA_LOAD_RESULT")
    s.fire("MERCHANT_SHOW")
    g.MerchantFrame:Show()
    s.tick()
    eq(table.concat(s.sold, ","), "1")
    eq(merchant.Merchant.quick.label.text, merchant.L.quickSell:format(1, "20"))
    core.Edit(merchant, "account", "gear", true)
    s.excluded[1] = false
    s.fire("BAG_SLOT_FLAGS_UPDATED")
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 1)
    s.fire("MERCHANT_CLOSED")
    s.fire("MERCHANT_SHOW")
    eq(table.concat(s.sold, ","), "1,2,9,11")
    eq(#s.errors, 0)
end
