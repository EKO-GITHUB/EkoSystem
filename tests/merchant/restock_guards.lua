local shop = dofile("tests/merchant/fixtures/restock.lua")
local vendor = { { id = 1, price = 10 }, { id = 2, price = 30, bundle = 5 }, { id = 3, price = 50 } }
local list = { { id = 1, amount = 60, name = "A" }, { id = 2, amount = 10, name = "B" } }

return function(newClient, eq)
    local function open(settings, prepare)
        local s, g, E, M = shop(newClient, eq, { vendor = vendor, list = list, settings = settings, prepare = prepare })
        s.open()
        return s, g, E, M, M.L
    end
    local function said(s, text)
        return (s.messages[#s.messages] or ""):find(text, 1, true) ~= nil
    end
    local interruptions = {
        function(s) s.close() end,
        function(s) s.close() s.open() end,
        function(s, g) g.MerchantFrame:Hide() g.MerchantFrame:Show() end,
        function(s, g) g.MerchantFrame.selectedTab = 2 end,
        function(s) s.repair = true end,
        function(s) s.merchant = false end,
        function(s) s.combat = true end,
        function(s) s.fire("PLAYER_REGEN_DISABLED") s.fire("PLAYER_REGEN_ENABLED") end,
        function(s) s.cursor = "item" s.fire("CURSOR_CHANGED") s.cursor = nil end,
        function(s) s.cursor = "item" end,
        function(s) s.popup = "CONFIRM_PURCHASE_NONREFUNDABLE_ITEM" end,
        function(s, g) g.StackSplitFrame.owner = {} g.StackSplitFrame:Show() end,
        function(s) s.stock[1].price = 9 end,
        function(s) s.stock[1].stackCount = 2 end,
        function(s) s.stock[1].numAvailable = 500 end,
        function(s) s.stock[1].max = 40 end,
        function(s) s.stock[1].hasExtendedCost, s.stock[1].costs = true, { { 201, 1, "item:9" } } end,
        function(s) table.remove(s.stock, 1) end,
        function(s) s.loading = 1 end,
        function(s) s.goods["item:1"].quality = 0 end,
        function(s, g) g.EkoBagsDB = { version = 1, sell = { [1] = "A" } } end,
        function(s) s.money = 100 end,
        function(s) s.put(0, 1, 1, 45) end,
        function(s, g) g.issecretvalue = function(value) return value == "item:1" end end,
        function(s, g) g.C_Container.GetContainerItemInfo = function() error("restricted") end end,
        function(s) s.R.set(1, 59) end,
        function(s) s.R.set(2) end,
        function(s, _, E) s.R.set(3, 5, "C") E.Undo() end,
        function(s, _, E, M) E.Edit(M, "account", "restock", false) end,
        function(s, _, E, M) E.Edit(M, "account", "restock", false) E.Undo() end,
        function(s, _, E, M) M:Disable() E.Refresh() end,
        function(s, g) g.SlashCmdList.EKOSYSTEM("reset all") end,
        function(s, g, E) g.SlashCmdList.EKOSYSTEM("reset all") E.Undo() end,
        function(s) s.fire("ADDON_ACTION_BLOCKED", "EkoMerchants", "BuyMerchantItem()") end,
    }
    -- Between two requests, and synchronously inside the first one.
    for _, inside in ipairs({ false, true }) do
        for i, interrupt in ipairs(interruptions) do
            local s, g, E, M, L = open()
            if inside then
                s.onRequest = function() s.onRequest = nil interrupt(s, g, E, M) end
                s.clickButton(s.R.button)
            else
                s.clickButton(s.R.button)
                interrupt(s, g, E, M)
            end
            s.run()
            eq(s.log(), "1:20")
            eq(s.R.buying, false)
            eq(#s.timers, 0)
            eq(#s.errors, 0)
            local reset = i == #interruptions-1 or i == #interruptions-2
            eq(said(s, L.restockStopped) or said(s, L.restockBlocked) or reset, true)
            -- What was requested in this visit is not requested again.
            local row = s.R.evaluate().rows[1]
            if row and row.quantity then eq(row.quantity <= (i == 2 and 60 or 40), true) end
        end
    end
    -- Combat disables the button before the client reports the lockdown.
    do
        local s, _, _, _, L = open()
        s.fire("PLAYER_REGEN_DISABLED")
        eq(s.R.button:IsEnabled(), false)
        eq(s.text(), L.restockBusy)
        s.buy()
        eq(#s.requests, 0)
        s.fire("PLAYER_REGEN_ENABLED")
        eq(s.R.button:IsEnabled(), true)
    end
    -- An unrelated setting or offer does not stop the rest.
    for _, change in ipairs({
        function(s, _, E, M) E.Edit(M, "account", "known", true) end,
        function(s) s.stock[3].price = 1 end,
        function(s) s.arrive() end,
    }) do
        local s, g, E, M = open()
        s.clickButton(s.R.button)
        change(s, g, E, M)
        s.run()
        eq(s.log(), "1:20 1:20 1:20 2:10")
    end

    -- A block or an error stops restocking for the session, without a retry.
    for _, kind in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "unknown", "restricted", "error" }) do
        local s, g, E, M, L = open({ restock = true, repair = false, quick = true })
        s.onRequest = function()
            if kind == "error" then error("blocked") end
            if kind == "restricted" then
                g.issecretvalue = function(value) return value == "hidden" end
                s.fire("ADDON_ACTION_BLOCKED", "EkoMerchants", "hidden")
            elseif kind == "unknown" then
                s.fire("ADDON_ACTION_BLOCKED", "EkoMerchants", "UNKNOWN()")
            else
                s.fire(kind, "EkoMerchants", "BuyMerchantItem()")
            end
            return false
        end
        s.buy()
        g.issecretvalue, s.onRequest = nil, nil
        eq(#s.requests, 1)
        eq(said(s, L.restockBlocked), true)
        eq(s.text(), E.L.unavailable)
        eq(s.R.button:IsEnabled(), false)
        eq(M:Hint(), L.restock .. "   /   " .. E.L.unavailable)
        s.buy()
        s.close()
        s.open()
        E.Edit(M, "account", "restock", false)
        E.Edit(M, "account", "restock", true)
        s.buy()
        eq(#s.requests, 1)
        -- Selling and the saved list are not affected.
        eq(M.Inventory.saleBlocked, nil)
        eq(M.Merchant.active, true)
        s.R.open.handlers.OnClick(s.R.open)
        local panel = g.EkoMerchantsRestock
        eq(panel:IsVisible(), true)
        eq(panel.note:GetText(), E.L.unavailable)
        eq(s.R.set(1, 5), true)
        eq(panel.rows[1].amount:GetText(), "5")
        eq(#s.errors, 0)
    end
    -- Other actions and other addons don't matter.
    local s, g, E, M, L = open()
    s.fire("ADDON_ACTION_BLOCKED", "OtherAddon", "BuyMerchantItem()")
    s.fire("ADDON_ACTION_BLOCKED", "EkoMerchants", "UseContainerItem()")
    s.fire("ADDON_ACTION_BLOCKED", "EkoMerchants", "UNKNOWN()")
    eq(s.R.available(), true)
    -- A timer that fails stops after the request that was already sent.
    g.C_Timer.After = function() error("blocked") end
    s.buy()
    eq(#s.requests, 1)
    eq(s.R.buying, false)
    eq(s.text(), E.L.unavailable)

    -- A sale and a restock never overlap.
    local selling = { restock = true, repair = false, quick = true, sellAll = true, junk = true }
    local function junk(c)
        for i = 1, 3 do c.item(20+i, 700+i, 1, 10) end
    end
    s, g, E, M, L = open(selling, junk)
    eq(#s.sold, 1)
    eq(M.Merchant.selling, true)
    eq(s.text(), L.restockBusy)
    s.buy()
    eq(#s.requests, 0)
    eq(#s.sold, 3)
    eq(M.Merchant.selling, false)
    eq(s.text(), L.restockMany:format(2, "660"))
    -- A late stack waits for the restock to finish.
    s.item(21, 705, 1, 10)
    s.fire("BAG_UPDATE_DELAYED")
    local quick = M.Merchant.quick
    eq(quick:IsEnabled(), true)
    g.SlashCmdList.EKOMERCHANTS()
    local review = g.EkoMerchantsReview
    eq(review.sell:IsEnabled(), true)
    s.clickButton(s.R.button)
    eq(quick:IsEnabled(), false)
    eq(review.sell:IsEnabled(), false)
    eq(review.note:GetText(), L.restocking:format(1, 4))
    quick.handlers.OnClick(quick)
    review.sell.handlers.OnClick(review.sell)
    M.Merchant.SellPage(M.Inventory.scan())
    s.fire("BAG_UPDATE_DELAYED")
    M.Review.refresh()
    eq(review.sell:IsEnabled(), false)
    eq(review.note:GetText(), L.restocking:format(1, 4))
    eq(M.Inventory.canSell(), false)
    eq(#s.sold, 3)
    s.run()
    eq(#s.requests, 4)
    eq(#s.sold, 3)
    eq(M.Inventory.canSell(), true)
    eq(quick:IsEnabled(), true)
    s.click(L.refresh)
    eq(review.sell:IsEnabled(), true)
    s.clickButton(quick)
    eq(#s.sold, 4)
    s.run()

    -- An unexpected failure ends only restocking and releases its controls.
    s, g, E, M, L = open({ restock = true, repair = false, quick = true, limit = 1 }, junk)
    local format = g.GetMoneyString
    g.GetMoneyString = function(value, icons)
        if value == 670 then error("unexpected") end
        return format(value, icons)
    end
    s.R.set(1, 61)
    eq(s.R.failed, true)
    eq(next(s.R.events), nil)
    eq(s.R.open:IsVisible(), false)
    eq(s.R.button:IsVisible(), false)
    eq(M:Hint(), L.restock .. "   /   " .. E.L.unavailable)
    eq(#E.Diagnostics.List(), 1)
    eq(M.failed, nil)
    eq(M.Merchant.active, true)
    M.RestockList.open()
    eq(g.EkoMerchantsRestock, nil)
    local sold = #s.sold
    s.close()
    s.open()
    eq(#s.sold, sold+1)
    eq(#s.requests, 0)
    eq(s.R.open:IsVisible(), false)

    -- Edits at an open shop start neither a sale nor a repair.
    s, g, E, M = open({ restock = true, repair = true, quick = true, junk = true }, function(c, env)
        env.CanMerchantRepair = function() return true end
        env.GetRepairAllCost = function() return 50, true end
        c.repairs = 0
        env.RepairAllItems = function() c.repairs = c.repairs+1 end
    end)
    eq(s.repairs, 1)
    s.item(21, 706, 1, 10)
    s.fire("BAG_UPDATE_DELAYED")
    s.R.set(1, 5)
    s.R.set(3, 5, "C")
    s.R.set(2)
    E.Undo()
    s.run()
    eq(s.repairs, 1)
    eq(#s.sold, 0)
    eq(#s.requests, 0)
    eq(#E.Diagnostics.List(), 0)
end
