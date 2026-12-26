local shop = dofile("tests/merchant/fixtures/restock.lua")
local vendor = { { id = 1, price = 10 }, { id = 2, price = 30, bundle = 5 }, { id = 3, price = 50 } }
local list = { { id = 1, amount = 50, name = "A" }, { id = 2, amount = 10, name = "B" } }

return function(newClient, eq)
    local function open(settings, prepare)
        local s, g, E, M = shop(newClient, eq, { vendor = vendor, list = list, settings = settings, prepare = prepare })
        s.open()
        return s, g, E, M, M.L
    end
    local function said(s, text)
        return (s.messages[#s.messages] or ""):find(text, 1, true) ~= nil
    end

    -- Nothing but a click buys: not opening, a refresh, an edit, Undo, reset
    -- or turning the switch on.
    local s, g, E, M, L = open()
    local R, button = s.R, s.R.button
    eq(button:IsVisible(), true)
    eq(button.variant, "primary")
    eq(s.text(), L.restockMany:format(2, "560"))
    for _, event in ipairs({ "MERCHANT_SHOW", "MERCHANT_UPDATE", "MERCHANT_FILTER_ITEM_UPDATE", "BAG_UPDATE_DELAYED",
        "PLAYER_MONEY", "CURSOR_CHANGED", "PLAYER_REGEN_ENABLED" }) do s.fire(event) end
    s.fire("ITEM_DATA_LOAD_RESULT", 1, true)
    g.MerchantFrame_UpdateMerchantInfo()
    E.Refresh()
    eq(R.set(1, 60), true)
    eq(s.text(), L.restockMany:format(2, "660"))
    E.Undo()
    eq(s.text(), L.restockMany:format(2, "560"))
    E.Edit(M, "character", "restock", false)
    eq(button:IsVisible(), false)
    eq(R.open:IsVisible(), false)
    E.Undo()
    eq(button:IsVisible(), true)
    g.SlashCmdList.EKOSYSTEM("reset all")
    eq(R.open:IsVisible(), false)
    E.Undo()
    eq(s.text(), L.restockMany:format(2, "560"))
    s.close()
    s.open(true)
    s.run()
    eq(#s.requests, 0)
    eq(#s.timers, 0)

    -- Only a left press and release on this button buys.
    local click = button.handlers.OnClick
    click(button)
    click(button, "LeftButton", false)
    s.mouseDown(button, "RightButton")
    click(button, "RightButton", false)
    click(button, "LeftButton", false)
    s.mouseDown(button)
    click(button, "LeftButton", true)
    click(button, "LeftButton", false)
    s.mouseDown(button)
    button.handlers.OnLeave(button)
    click(button, "LeftButton", false)
    s.mouseDown(button)
    g.MerchantFrame:Hide()
    g.MerchantFrame:Show()
    click(button, "LeftButton", false)
    s.mouseDown(R.open)
    click(button, "LeftButton", false)
    eq(#s.requests, 0)

    -- A price, stack, stock, list, bag or rule change between press and
    -- release cancels the click, even if the total stays the same.
    for _, change in ipairs({
        function(c) c.stock[1].price = 11 end,
        function(c) c.stock[1].price, c.stock[2].price = 6, 130 end,
        function(c) c.stock[2].stackCount = 10 end,
        function(c) c.stock[1].numAvailable = 100 end,
        function(c) c.stock[1].max = 10 end,
        function(c) c.stock[1].name = "Other" end,
        function(c) table.remove(c.stock, 1) end,
        function(c) c.stock[4] = c.stock[1] c.stock[1] = c.stock[3] end,
        function(c) c.stock[3].id, c.stock[3].link, c.stock[3].price = 1, "item:1", 1 end,
        function(c) c.put(0, 1, 1, 1) end,
        function(c) c.put(0, 1, 2, 1) end,
        function(c) c.R.set(1, 51) end,
        function(c) c.R.set(3, 1, "C") end,
        function(c) c.R.set(2) end,
        function(c) c.goods["item:1"].quality = 0 end,
        function(c) c.goods["item:1"].loading = true end,
        function(c) c.money = 559 end,
        function(c) c.sizes[0] = 3 end,
        function(c) c.cursor = "item" end,
        function(c) c.combat = true end,
        function(c) c.repair = true end,
        function(c) c.merchant = false end,
        function(c) c.env.MerchantFrame.selectedTab = 2 end,
        function(c) c.popup = "CONFIRM_PURCHASE_TOKEN_ITEM" end,
        function(c) c.popup = "CONFIRM_HIGH_COST_ITEM" end,
        function(c) c.env.StackSplitFrame.owner = {} c.env.StackSplitFrame:Show() end,
        function(c) c.env.TradeFrame:Show() end,
        function(c) c.M.Merchant.selling = true end,
    }) do
        s, g, E, M = open()
        button = s.R.button
        s.mouseDown(button)
        change(s)
        button.handlers.OnClick(button, "LeftButton", false)
        s.run()
        eq(#s.requests, 0)
        eq(#s.timers, 0)
        eq(s.R.buying or false, false)
        eq(#s.messages, 1)
        eq(said(s, L.restockChanged), true)
        eq(#s.errors, 0)
        eq(#E.Diagnostics.List(), 0)
    end
    -- An unrelated refresh keeps the press.
    s = open()
    s.mouseDown(s.R.button)
    s.fire("BAG_UPDATE_DELAYED")
    s.R.button.handlers.OnClick(s.R.button, "LeftButton", false)
    eq(#s.requests, 1)

    -- Split by the largest stack and wait between requests. Bag counts lag
    -- behind, so a second click finds nothing to buy.
    s, g, E, M = open()
    R, button = s.R, s.R.button
    s.clickButton(button)
    eq(s.log(), "1:20")
    eq(R.buying, true)
    eq(button:IsEnabled(), false)
    eq(s.text(), L.restocking:format(1, 4))
    button.handlers.OnEnter(button)
    eq(g.GameTooltip.text, L.restocking:format(1, 4))
    s.clickButton(button)
    s.fire("BAG_UPDATE_DELAYED")
    s.fire("MERCHANT_UPDATE")
    g.MerchantFrame_UpdateMerchantInfo()
    eq(s.text(), L.restocking:format(1, 4))
    eq(s.log(), "1:20")
    s.tick()
    eq(s.log(), "1:20 1:20")
    eq(s.text(), L.restocking:format(2, 4))
    s.tick()
    s.tick()
    local log, total = s.log()
    eq(log, "1:20 1:20 1:10 2:10")
    eq(total, 560)
    eq(#s.delays, 3)
    eq(R.buying, false)
    eq(#s.messages, 1)
    eq(said(s, L.restockCheck:format("560")), true)
    -- The bags are still empty, so claim nothing yet.
    eq(s.text(), L.restockPending)
    eq(R.evaluate().rows[1].carried, 0)
    eq(R.evaluate().rows[1].reason, "requested")
    s.buy()
    E.Refresh()
    s.buy()
    eq(#s.requests, 4)
    s.arrive()
    eq(s.text(), L.restockDone)
    eq(s.carried(1), 50)
    eq(s.carried(2), 10)
    eq(s.money, 100000-560)
    -- Using some up during the visit does not buy again. The next one does.
    s.slots[1] = nil
    s.fire("BAG_UPDATE_DELAYED")
    eq(s.text(), L.restockPending)
    s.buy()
    eq(#s.requests, 4)
    -- A raised amount buys only the difference.
    eq(R.set(1, 60), true)
    eq(s.text(), L.restockOne:format("100"))
    s.buy()
    eq(select(2, s.log()), 660)
    s.arrive()
    s.close()
    s.open()
    eq(s.text(), L.restockOne:format("200"))
    s.buy()
    eq(select(2, s.log()), 860)
    s.arrive()
    eq(s.carried(1), 60)

    -- Turning the switch off and on within a visit keeps the requests.
    s, g, E, M = open()
    s.buy()
    E.Edit(M, "account", "restock", false)
    eq(next(s.R.events), "MERCHANT_CLOSED")
    eq(next(s.R.events, "MERCHANT_CLOSED"), nil)
    s.fire("BAG_UPDATE_DELAYED")
    E.Edit(M, "account", "restock", true)
    eq(s.text(), L.restockPending)
    s.buy()
    eq(#s.requests, 4)
    E.Edit(M, "account", "restock", false)
    s.close()
    eq(next(s.R.events), nil)
    E.Edit(M, "account", "restock", true)
    s.open()
    eq(s.text(), L.restockMany:format(2, "560"))

    -- A refused request counts as well. Reopening allows another try.
    s = open()
    s.onRequest = function() return false end
    s.buy()
    eq(#s.requests, 4)
    eq(s.text(), L.restockPending)
    s.R.button.handlers.OnEnter(s.R.button)
    eq(s.env.GameTooltip.text, L.restockPending)
    s.buy()
    s.fire("BAG_UPDATE_DELAYED")
    s.buy()
    eq(#s.requests, 4)
    eq(s.money, 100000)
    s.close()
    s.onRequest = nil
    s.open()
    s.buy()
    eq(#s.requests, 8)

    -- Items can arrive inside the request, with every event at once.
    for _, instant in ipairs({ true, false }) do
        s, g, E = open()
        s.instant = instant
        s.onRequest = function()
            local count = #s.requests
            for _, event in ipairs({ "MERCHANT_SHOW", "MERCHANT_UPDATE", "BAG_UPDATE_DELAYED", "PLAYER_MONEY",
                "CURSOR_CHANGED" }) do s.fire(event) end
            g.MerchantFrame_UpdateMerchantInfo()
            s.R.Refresh()
            E.Refresh()
            s.clickButton(s.R.button)
            eq(#s.requests, count)
        end
        s.buy()
        eq(s.log(), "1:20 1:20 1:10 2:10")
        eq(#s.messages, 1)
        eq(#s.errors, 0)
        s.arrive()
        eq(s.text(), L.restockDone)
    end

    -- A purchase by hand that has not arrived yet counts too.
    s, g = open()
    g.BuyMerchantItem(1, 20)
    g.BuyMerchantItem(2)
    g.BuyMerchantItem(3)
    eq(s.text(), L.restockMany:format(2, "330"))
    s.buy()
    s.arrive()
    eq(s.carried(1), 50)
    eq(s.carried(2), 10)
    eq(s.carried(3), 1)

    -- Limited stock takes one request per click.
    s = open(nil, function(c) c.stock[1].numAvailable = 45 end)
    eq(s.text(), L.restockMany:format(2, "260"))
    s.buy()
    s.stock[1].numAvailable = 25
    s.arrive()
    eq(s.text(), L.restockOne:format("200"))
    s.buy()
    s.arrive()
    eq(s.text(), L.restockOne:format("100"))
    eq(s.carried(1), 40)

    -- Without anything of the list in stock only the list button shows.
    s, g, E, M = shop(newClient, eq, { vendor = { vendor[3] }, list = list })
    s.open()
    eq(s.R.button:IsVisible(), false)
    eq(s.R.open:IsVisible(), true)
    eq(s.R.evaluate().state, "none")
    s.R.set(1)
    s.R.set(2)
    eq(s.R.button:IsVisible(), false)
    eq(#s.requests, 0)
end
