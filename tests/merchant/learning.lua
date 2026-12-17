local buybackClient = dofile("tests/merchant/fixtures/buyback.lua")

return function(newClient, eq)
    -- Search, scoped activation and defaults work without either selling UI.
    local s, g, E, M = buybackClient(newClient)
    eq(M.settings.learn, false)
    eq(next(M.Learning.events), nil)
    E.Toggle()
    local options = g.EkoSystemOptions
    options.search:SetText("Learn which items are junk")
    eq(options.results[1].result.key, "learn")
    E.Edit(M, "account", "learn", true)
    E.Edit(M, "character", "learn", false)
    eq(next(M.Learning.events), nil)
    E.Edit(M, "character", "learn", nil)
    eq(M.Learning.events.MERCHANT_UPDATE, true)
    eq(M.Merchant.active, false)
    eq(M.settings.quick, false)
    eq(M.settings.junk, false)

    for i = 1, 5 do
        if i == 3 then
            s, g, E, M = buybackClient(newClient, g)
            eq(s.count(101), 2)
        end
        s.acquire(1, 101, i)
        s.acquire(2, 101, 2)
        s.open(i == 2)
        s.sell(1, true)
        s.fire("MERCHANT_SHOW")
        E.Refresh()
        s.sell(2)
        s.fire("MERCHANT_UPDATE")
        s.fire("BAG_UPDATE_DELAYED")
        eq(M.Rules.get(101), nil)
        s.close()
        s.close()
        if i < 5 then eq(s.count(101), i) end
    end
    eq(s.count(101), nil)
    eq(M.Rules.get(101), "sell")
    eq(g.EkoBagsDB.sell[101], "item:101")
    eq(#s.messages, 1)
    eq(s.messages[1]:find(M.L.learned:format("item:101"), 1, true) ~= nil, true)
    eq(#s.sent, 0)
    eq(#s.sold, 0)
    eq(M.settings.quick, false)
    eq(M.Merchant.quick, nil)

    E.Edit(M, "account", "learn", false)
    eq(next(M.Learning.events), nil)
    eq(M.Rules.get(101), "sell")
    E.Undo()
    eq(M.settings.learn, true)
    M.Rules.set(101, "item:101", nil)
    s.acquire(1, 101, 1)
    s.open()
    s.sell(1)
    s.close()
    eq(s.count(101), 1)
    eq(M.Rules.get(101), nil)
    M.Rules.set(101, "item:101", "keep")
    eq(s.count(101), nil)
    E.Undo()
    eq(s.count(101), 1)
    M.Rules.set(101, "item:101", "keep")
    s.acquire(1, 101, 1)
    s.open()
    s.sell(1)
    s.close()
    eq(M.Rules.get(101), "keep")
    eq(s.count(101), nil)
    eq(#s.errors, 0)

    -- Fill and roll the list, including duplicate old receipts. Sell two IDs
    -- one at a time across bags, without depending on net gold changes.
    s, g, E, M = buybackClient(newClient)
    E.Edit(M, "account", "learn", true)
    for i = 1, 12 do s.append(i == 11 and 201 or i, 1) end
    s.acquire(1, 201, 1)
    s.acquire(2, 202, 2)
    s.acquire(3, 201, 4)
    local last = E.LastBag()
    s.sizes[last], s.contents[last] = 1, { s.slots[3] }
    s.slots[3] = nil
    s.fire("BAG_UPDATE_DELAYED")
    s.open()
    s.sell(1)
    s.sell(2, true)
    s.contents[last][1] = nil
    s.append(201, 4)
    s.fire("MERCHANT_UPDATE")
    s.fire("BAG_UPDATE_DELAYED")
    s.close()
    eq(s.count(201), 1)
    eq(s.count(202), 1)
    g.SlashCmdList.EKOSYSTEM("reset all")
    eq(s.count(201), nil)
    eq(next(M.Learning.events), nil)
    E.Undo()
    eq(M.settings.learn, true)
    eq(s.count(201), 1)
    eq(s.count(202), 1)

    -- New IDs still make progress at the storage limit. Neither the most
    -- advanced counts nor permanent rules may be evicted to make room.
    local db = g.EkoBagsDB
    db.keep[9999], db.junkVisits = "protected", {}
    for id = 1, 1024 do db.junkVisits[id] = 2 end
    db.junkVisits[77] = 1
    s.acquire(1, 2001, 1)
    s.open()
    s.sell(1)
    s.close()
    eq(s.count(2001), 1)
    eq(s.count(77), nil)
    eq(s.count(1), 2)
    eq(M.Rules.get(9999), "keep")
end
