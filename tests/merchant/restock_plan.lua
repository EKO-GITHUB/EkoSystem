local shop = dofile("tests/merchant/fixtures/restock.lua")

return function(newClient, eq, forever)
    -- Set up one shop, open it and return the plan behind the button.
    local function open(vendor, list, prepare)
        local s, g, E, M = shop(newClient, eq, { vendor = vendor, list = list, prepare = prepare })
        s.open()
        return s.R.evaluate(), s, M, g, E
    end
    local function row(plan, id)
        for _, item in ipairs(plan.rows) do if item.id == id then return item end end
    end

    -- Top up to the amount in whole bundles, rounded down.
    for _, case in ipairs({
        { bundle = 1, amount = 20, carried = 3, quantity = 17 },
        { bundle = 5, amount = 20, carried = 3, quantity = 15 },
        { bundle = 5, amount = 20, carried = 15, quantity = 5 },
        { bundle = 5, amount = 20, carried = 16, reason = "bundle" },
        { bundle = 20, amount = 19, carried = 0, reason = "bundle" },
        { bundle = 5, amount = 20, carried = 20, reason = "stocked" },
        { bundle = 5, amount = 20, carried = 25, reason = "stocked" },
    }) do
        local plan, s, M = open({ { id = 1, bundle = case.bundle, price = 7 } }, { { id = 1, amount = case.amount, name = "Rune" } },
            function(c)
                for i = 1, math.ceil(case.carried/20) do c.put(0, i, 1, math.min(20, case.carried-(i-1)*20)) end
            end)
        local item = plan.rows[1]
        eq(item.carried, case.carried)
        eq(item.reason, case.reason)
        eq(item.quantity, case.quantity)
        eq(plan.state, case.quantity and "ready" or "idle")
        s.clickButton(s.R.button)
        s.run()
        local _, total = s.log()
        eq(total, plan.total)
        s.arrive()
        eq(s.carried(1) <= math.max(case.amount, case.carried), true)
        eq(s.carried(1), case.carried + (case.quantity or 0))
        if case.reason == "bundle" then
            eq(s.R.describe(item), M.L.restockBundle:format(case.bundle))
            eq(s.text(), M.L.restockIdle)
        elseif case.reason then
            eq(s.text(), M.L.restockDone)
        end
        eq(#s.errors, 0)
    end

    -- Limited stock counts as items, in a single request.
    for _, case in ipairs({
        { left = 3, bundle = 1, quantity = 3 },
        { left = 7, bundle = 5, quantity = 5 },
        { left = 50, bundle = 5, quantity = 20 },
        { left = 4, bundle = 5, reason = "soldOut" },
        { left = 0, bundle = 1, reason = "soldOut" },
    }) do
        local plan, s = open({ { id = 1, bundle = case.bundle, left = case.left } }, { { id = 1, amount = 60, name = "Rune" } })
        eq(plan.rows[1].quantity, case.quantity)
        eq(plan.rows[1].reason, case.reason)
        eq(#plan.requests, case.quantity and 1 or 0)
        eq(#s.requests, 0)
    end

    -- An item sold twice uses the lower price per item, never the sum. A
    -- sold out or excluded offer gives way to the other one.
    for _, case in ipairs({
        { { { bundle = 1, price = 30 }, { bundle = 5, price = 100 } }, "2:20" },
        { { { bundle = 5, price = 100 }, { bundle = 1, price = 30 } }, "1:20" },
        { { { bundle = 5, price = 100 }, { bundle = 1, price = 20 } }, "2:20" },
        { { { bundle = 1, price = 20 }, { bundle = 1, price = 20 } }, "1:20" },
        { { { bundle = 1, price = 10, left = 0 }, { bundle = 1, price = 20 } }, "2:20" },
        { { { bundle = 1, price = 10, offer = { isPurchasable = false } }, { bundle = 1, price = 20 } }, "2:20" },
        { { { bundle = 1, price = 20 }, { bundle = 1, price = 10, offer = { isPurchasable = false } } }, "1:20" },
    }) do
        for _, offer in ipairs(case[1]) do offer.id = 1 end
        local plan, s = open(case[1], { { id = 1, amount = 20, name = "Rune" } })
        eq(#plan.buys, 1)
        s.buy()
        eq(s.log(), case[2])
    end

    -- Blizzard would ask again for these, or takes something besides money.
    local costs = { { 201, 2, "item:222" } }
    for _, change in ipairs({
        function(o) o.hasExtendedCost, o.costs = true, costs end,
        function(o) o.hasExtendedCost, o.costs, o.price = true, costs, 0 end,
        function(o) o.spellID = 77 end,
        function(o) o.isQuestStartItem = true end,
        function(o) o.isPurchasable = false end,
        function(o) o.price = 1500000 end,
        function(o) o.price = 0 end,
        function(o) o.price = 10.5 end,
        function(o) o.max = 4 o.stackCount = 5 end,
        function(_, s) s.goods["item:1"].stack = 1 end,
    }) do
        local plan, s, M = open({ { id = 1 }, { id = 2 } }, { { id = 1, amount = 20, name = "Rune" } },
            function(c) change(c.stock[1], c) end)
        eq(plan.rows[1].reason, "special")
        eq(plan.state, "idle")
        eq(s.text(), M.L.restockIdle)
        eq(s.R.button:IsEnabled(), false)
        s.buy()
        eq(#s.requests, 0)
        -- The shop tab offers only the ordinary item.
        eq(#s.R.goods(), 1)
        eq(s.R.goods()[1].id, 2)
        eq(#s.errors, 0)
    end
    -- One copper below the limit needs no confirmation. A currency has no ID.
    local plan, s = open({ { id = 1, price = 1499999 }, { id = 2, offer = { currencyID = 91 } } }, { { id = 1, amount = 1, name = "Rune" } },
        function(c)
            c.stock[2].id, c.stock[2].link = nil, nil
            c.money = 1499999
        end)
    eq(plan.state, "ready")
    eq(plan.total, 1499999)
    eq(#s.R.goods(), 1)

    -- Quick sell would sell junk again. Keep makes a gray item buyable.
    plan, s = open({ { id = 1, quality = 0 }, { id = 2 } },
        { { id = 1, amount = 5, name = "Gray" }, { id = 2, amount = 5, name = "Rune" } })
    eq(row(plan, 1).reason, "junk")
    eq(row(plan, 2).quantity, 5)
    eq(#s.R.goods(), 1)
    local R = s.M.Rules
    eq(R.set(1, "Gray", "keep"), true)
    eq(s.text(), s.M.L.restockMany:format(2, "1000"))
    s.goods["item:2"].value = 5
    s.prices["item:2"] = 5
    eq(R.set(2, "Rune", "sell"), true)
    eq(s.text(), s.M.L.restockOne:format("500"))
    eq(row(s.R.evaluate(), 2).reason, "junk")
    eq(#s.requests, 0)

    -- Every item has to be affordable together. Never buy a part.
    local two = { { id = 1, amount = 10, name = "A" }, { id = 2, amount = 10, name = "B" } }
    plan, s = open({ { id = 1, price = 10 }, { id = 2, price = 30 } }, two, function(c) c.money = 399 end)
    local L = s.M.L
    eq(plan.total, 400)
    eq(plan.state, "money")
    eq(s.text(), L.restockPoor:format("400"))
    s.buy()
    eq(#s.requests, 0)
    s.money = 400
    s.fire("PLAYER_MONEY")
    eq(s.text(), L.restockMany:format(2, "400"))
    s.R.button.handlers.OnEnter(s.R.button)
    eq(s.env.GameTooltip.text, s.text())
    eq(s.env.GameTooltip.hint, "10 × B   ·   300")
    s.buy()
    local log, total = s.log()
    eq(log, "1:10 2:10")
    eq(total, 400)

    -- Space: partial stacks first, then free slots.
    local function room(id, amount, vendor, prepare, expected)
        local result, client = open(vendor, { { id = id, amount = amount, name = "Rune" } }, prepare)
        eq(result.state, expected and "ready" or "room")
        eq(result.rows[1].quantity ~= nil, true)
        eq(client.R.button:IsEnabled(), expected)
        if not expected then
            eq(client.text(), client.M.L.restockRoom:format(tostring(result.total)))
            client.buy()
            eq(#client.requests, 0)
        end
    end
    local rune = { { id = 1 } }
    local function fill(c, bag, from, to) for i = from, to do c.put(bag, i, 900, 1) end end
    room(1, 40, rune, function(c) c.sizes[0] = 2 end, true)
    room(1, 41, rune, function(c) c.sizes[0] = 2 end, false)
    room(1, 45, rune, function(c) c.sizes[0] = 3 c.put(0, 1, 1, 5) end, true)
    room(1, 61, rune, function(c) c.sizes[0] = 3 c.put(0, 1, 1, 5) end, false)
    room(1, 20, rune, function(c) c.sizes[0] = 1 c.put(0, 1, 1, 5) end, true)
    room(1, 20, rune, function(c) c.sizes[0] = 1 c.put(0, 1, 1, 5).isLocked = true end, false)
    -- Two items cannot both use the last slot.
    plan = open({ { id = 1 }, { id = 2 } }, two, function(c) c.sizes[0] = 1 end)
    eq(plan.state, "room")
    plan = open({ { id = 1 }, { id = 2 } }, two, function(c) c.sizes[0] = 2 end)
    eq(plan.state, "ready")
    -- A quiver takes only matching items, and those use it first.
    local arrows = { { id = 1, bundle = 200, stack = 200, family = 1 } }
    local function quiver(family)
        return function(c)
            c.sizes[0] = 1
            fill(c, 0, 1, 1)
            c.bag(1, 2, family)
        end
    end
    room(1, 400, arrows, quiver(1), true)
    room(1, 600, arrows, quiver(1), false)
    room(1, 400, arrows, quiver(3), true)
    room(1, 200, arrows, quiver(2), false)
    room(1, 20, rune, quiver(1), false)
    -- A bag that reports no family offers nothing. A family of zero is ordinary.
    room(1, 200, arrows, function(c, g)
        quiver(1)(c)
        local free = g.C_Container.GetContainerNumFreeSlots
        g.C_Container.GetContainerNumFreeSlots = function(bag) return (free(bag)), bag == 0 and 0 or nil end
    end, false)
    room(1, 200, arrows, quiver(0), true)
    plan = open({ arrows[1], { id = 2 } }, { { id = 1, amount = 400, name = "A" }, { id = 2, amount = 20, name = "B" } }, function(c)
        quiver(1)(c)
        c.sizes[0] = 2
    end)
    eq(plan.state, "ready")
    if not forever then
        -- The reagent bag reports family zero but holds only reagents.
        for _, reagent in ipairs({ true, false }) do
            room(1, 20, { { id = 1, reagent = reagent } }, function(c)
                c.sizes[0] = 1
                fill(c, 0, 1, 1)
                c.bag(5, 1)
            end, reagent)
        end
    end

    -- The total is the exact sum of the requests in name order.
    plan, s = open({ { id = 1, bundle = 5, price = 33 }, { id = 2, price = 7, max = 6 }, { id = 3, price = 11 } },
        { { id = 3, amount = 4, name = "c" }, { id = 1, amount = 52, name = "B" }, { id = 2, amount = 15, name = "a" } })
    eq(s.text(), L.restockMany:format(3, "479"))
    s.buy()
    log, total = s.log()
    eq(log, "2:6 2:6 2:3 1:20 1:20 1:10 3:4")
    eq(total, 479)
    eq(plan.total, 479)
    eq(#s.delays, 6)
    s.arrive()
    eq(s.carried(1), 50)
    eq(s.carried(2), 15)
    eq(s.carried(3), 4)
    eq(s.money, 100000-479)
    eq(s.text(), L.restockIdle)

    -- Unknown data makes the whole plan unavailable, never a part of it.
    for _, change in ipairs({
        { function(c) c.goods["item:1"].loading = true end, "loading" },
        { function(c) c.loading = 1 end, "loading" },
        { function(c) c.loading = 3 end, "loading" },
        { function(c, g) g.GetMerchantItemMaxStack = function() end end, "idle" },
        { function(c, g) g.GetMerchantItemMaxStack = nil end, "loading" },
        { function(c, g) g.C_Item.GetItemFamily = nil end, "loading" },
        { function(c, g) g.MERCHANT_HIGH_PRICE_COST = nil end, "loading" },
        { function(c, g) g.issecretvalue = function(v) return v == 123 end c.stock[1].price = 123 end, "loading" },
        { function(c, g) g.GetMerchantNumItems = function() end end, "unavailable" },
        { function(c, g) g.issecretvalue = function(v) return v == "item:1" end end, "loading" },
        { function(c) c.money = nil end, "money" },
        { function(c, g) g.GetMoney = function() end end, "unavailable" },
        { function(c, g) g.issecretvalue = function(v) return v == 777 end c.money = 777 end, "unavailable" },
        { function(c) c.sizes[0] = 0 end, "unavailable" },
        { function(c, g) g.issecretvalue = function(v) return v == 13 end c.put(0, 1, 2, 13) end, "unavailable" },
        { function(c, g) g.C_Container.GetContainerNumFreeSlots = nil end, "unavailable" },
        { function(c) c.put(0, 1, 2, 1).itemID = nil end, "unavailable" },
        { function(c, g) g.C_Timer = { After = nil } end, "unavailable" },
        { function(c, g) g.BuyMerchantItem = nil end, "unavailable" },
        { function(c, g) g.StaticPopup_Visible = nil end, "busy" },
        { function(c, g) g.StackSplitFrame.forbidden = true end, "busy" },
    }) do
        plan, s = open({ { id = 1 }, { id = 2 }, { id = 1, price = 900 } }, two, change[1])
        eq(plan.state, change[2])
        eq(s.R.button:IsVisible(), true)
        eq(s.R.button:IsEnabled(), false)
        s.buy()
        eq(#s.requests, 0)
        eq(#s.errors, 0)
        eq(#s.E.Diagnostics.List(), 0)
    end
    -- A failed slot of an unlisted item changes nothing.
    plan = open({ { id = 1 }, { id = 2 }, { id = 3 } }, two, function(c) c.loading = 3 end)
    eq(plan.state, "ready")
    -- Late item data completes the plan. A failed load is not asked again.
    plan, s = open({ { id = 1 }, { id = 2 } }, two, function(c) c.goods["item:1"].loading = true end)
    eq(s.text(), L.restockLoading)
    s.goods["item:1"].loading = nil
    s.fire("ITEM_DATA_LOAD_RESULT", 1, false)
    eq(s.text(), L.restockLoading)
    s.fire("ITEM_DATA_LOAD_RESULT", 1, true)
    eq(s.text(), L.restockMany:format(2, "2000"))
    eq(#s.requests, 0)
end
