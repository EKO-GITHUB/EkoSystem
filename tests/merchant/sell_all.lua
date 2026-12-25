local quickClient = dofile("tests/merchant/fixtures/quick_sell.lua")

local function setup(newClient)
    local s, g, E, B = quickClient(newClient, { quick = true, sellAll = true, limit = 2 })
    for i = 1, 16 do s.item(i, i, 1, 10) end
    return s, g, E, B
end

return function(newClient, eq)
    -- Freeze the opening selection before Blizzard shows the shop. Only a
    -- click can add newly priced stacks or items acquired during this sale.
    local s, g, E, B = setup(newClient)
    s.item(17, 17, 2, nil)
    s.item(18, 18, 1, 50).quest = true
    s.item(19, 19, 1, 50)
    s.gear["item:19"] = true
    s.item(20, 20, 1, 50)
    g.EkoBagsDB.keep[20] = "item:20"
    s.item(21, 21, 1, 20).quality = 3
    s.quality["item:21"] = 3
    g.EkoBagsDB.sell[21] = "item:21"
    s.fire("MERCHANT_SHOW")
    s.prices["item:17"] = 10
    s.fire("ITEM_DATA_LOAD_RESULT")
    eq(#s.sold, 0)
    local after, delays = g.C_Timer.After, 0
    g.C_Timer.After = function(delay, fn)
        if delay == 0.1 then delays = delays + 1 end
        after(delay, fn)
    end
    g.MerchantFrame:Show()
    local button = B.Merchant.quick
    eq(button:IsEnabled(), false)
    eq(button.label.text, B.L.selling:format(1, 17))
    s.item(22, 22, 1, 30)
    for i = 1, 16 do
        s.fire("MERCHANT_SHOW")
        s.fire("BAG_UPDATE_DELAYED")
        button.handlers.OnClick(button)
        eq(#s.sold, i)
        eq(s.sold[i], i)
        s.tick()
    end
    eq(delays, 16)
    eq(s.sold[17], 21)
    eq(button.label.text, B.L.quickSell:format(2, "50"))
    s.tick()
    eq(#s.sold, 17)
    s.clickButton(button)
    eq(s.sold[18], 17)
    s.tick()
    eq(s.sold[19], 22)
    eq(button:IsEnabled(), false)
    eq(s.messages[#s.messages]:find(B.L.quickCheck:format(2, "50"), 1, true) ~= nil, true)
    eq(#s.errors, 0)

    -- Keep can still protect a queued stack from a freshly opened review.
    s, g, E, B = setup(newClient)
    g.MerchantFrame:Show()
    s.fire("MERCHANT_SHOW")
    g.SlashCmdList.EKOMERCHANTS()
    local review = g.EkoMerchantsReview
    eq(review.sell:IsEnabled(), false)
    local row = review.rows[1]
    local id = row.item.id
    s.mouseDown(row.keep)
    s.tick()
    eq(review.note.text, B.L.selling:format(2, 16))
    row.keep.handlers.OnClick(row.keep, "LeftButton", false)
    eq(B.Rules.get(id), "keep")
    s.tick()
    eq(#s.sold, 2)
    eq(review.sell:IsEnabled(), true)
    s.click(B.L.kept)
    s.clickButton(review.rows[1].reset)
    eq(B.Rules.get(id), nil)

    -- A new visit can start before the old callback runs.
    s, g, E, B = setup(newClient)
    g.MerchantFrame:Show()
    s.fire("MERCHANT_SHOW")
    s.fire("MERCHANT_CLOSED")
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 2)
    s.tick()
    eq(#s.sold, 3)
    E.Edit(B, "character", "sellAll", false)
    eq(B.settings.limit, 2)
    eq(B.Merchant.quick.label.text, B.L.limitReached)
    E.Undo()
    s.tick()
    eq(#s.sold, 3)
    E.Edit(B, "character", "sellAll", false)
    s.fire("MERCHANT_CLOSED")
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 5)
    E.Edit(B, "character", "sellAll", true)
    eq(#s.sold, 5)
    eq(B.Merchant.quick.label.text, B.L.quickSell:format(11, "110"))

    -- A silent refusal cannot cause repeated attempts at the same slot.
    s, g, E, B = setup(newClient)
    local requested = {}
    g.C_Container.UseContainerItem = function(_, slot)
        requested[#requested+1] = slot
        s.fire("BAG_UPDATE_DELAYED")
    end
    g.MerchantFrame:Show()
    s.fire("MERCHANT_SHOW")
    for i = 1, 18 do s.tick() end
    eq(#requested, 16)
    for i = 1, 16 do eq(requested[i], i) end
    eq(#s.sold, 0)
    eq(B.Merchant.quick.label.text, B.L.quickSell:format(16, "160"))

    for _, interrupt in ipairs({
        function(s) s.fire("MERCHANT_CLOSED") end,
        function(s, g) g.MerchantFrame:Hide() g.MerchantFrame:Show() end,
        function(s, g) g.MerchantFrame.selectedTab = 2 end,
        function(s, g) g.InRepairMode = function() return true end end,
        function(s) s.fire("PLAYER_REGEN_DISABLED") s.fire("PLAYER_REGEN_ENABLED") end,
        function(s) s.cursor = "item" s.fire("CURSOR_CHANGED") s.cursor = nil end,
        function(s) s.merchant = false end,
        function(s) s.excluded[0] = true end,
        function(s) s.slots[2].stackCount = 3 end,
        function(s) s.prices["item:2"] = 15 end,
        function(s, g) g.EkoBagsDB.keep[2] = "item:2" end,
        function(s, g) g.issecretvalue = function(value) return value == "item:2" end end,
        function(s, g, E, B) E.Edit(B, "account", "gear", true) E.Undo() end,
        function(s, g, E, B) E.Edit(B, "account", "quick", false) E.Undo() end,
        function(s, g, E, B) B:Disable() E.Refresh() end,
        function(s, g, E) g.SlashCmdList.EKOSYSTEM("reset all") E.Undo() end,
        function(s, g) g.C_Timer.After = nil end,
        function(s) s.fire("ADDON_ACTION_BLOCKED", "EkoMerchants", "C_Container.UseContainerItem()") end,
        function(s, g) g.C_Container.UseContainerItem = function()
            s.fire("ADDON_ACTION_FORBIDDEN", "EkoMerchants", "C_Container.UseContainerItem()")
        end end,
    }) do
        s, g, E, B = setup(newClient)
        g.MerchantFrame:Show()
        s.fire("MERCHANT_SHOW")
        interrupt(s, g, E, B)
        s.tick()
        s.tick()
        eq(#s.sold, 1)
        eq(B.Merchant.selling, false)
        eq(#s.errors, 0)
    end

    -- An unavailable timer never turns an unlimited sale into a burst.
    for _, throws in ipairs({ false, true }) do
        s, g, E, B = setup(newClient)
        g.MerchantFrame:Show()
        g.C_Timer.After = throws and function() error("blocked") end or nil
        s.fire("MERCHANT_SHOW")
        eq(#s.sold, throws and 1 or 0)
        eq(B.Merchant.quick:IsEnabled(), false)
        eq(B.Merchant.quick.label.text, E.L.unavailable)
        E.Edit(B, "account", "sellAll", false)
        s.fire("MERCHANT_CLOSED")
        s.fire("MERCHANT_SHOW")
        eq(#s.sold, throws and 3 or 2)
        eq(#s.errors, 0)
    end
end
