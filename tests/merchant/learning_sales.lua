local junkBadge = dofile("tests/merchant/fixtures/junk_badge.lua")
local buybackClient = dofile("tests/merchant/fixtures/buyback.lua")

return function(newClient, eq)
    -- A synchronous receipt still cannot teach from a Quick sell request,
    -- even when the learner sees MERCHANT_SHOW before the selling listener.
    for _, automatic in ipairs({ true, false }) do
        local s, g, E, M = buybackClient(newClient)
        E.Edit(M, "character", "learn", true)
        E.Edit(M, "account", "quick", automatic)
        s.acquire(1, 401, 2, 0)
        s.acquire(2, 402, 1)
        s.afterSale = function()
            s.append(401, 2)
            s.fire("MERCHANT_UPDATE")
            s.fire("BAG_UPDATE_DELAYED")
        end
        s.open()
        if not automatic then
            E.Edit(M, "account", "quick", true)
            local button = M.Merchant.quick
            button.handlers.OnClick(button)
        end
        eq(#s.sold, 1)
        s.sell(2)
        s.close()
        eq(s.count(401), nil)
        eq(s.count(402), 1)
    end

    -- If Quick sell is silently refused, a later receipt in the same visit
    -- still cannot be attributed to an independent sale of that item.
    local s, g, E, M = buybackClient(newClient)
    local attempts = 0
    g.C_Container.UseContainerItem = function() attempts = attempts + 1 end
    E.Edit(M, "account", "learn", true)
    E.Edit(M, "account", "quick", true)
    s.acquire(1, 401, 2, 0)
    s.open()
    s.sell(1)
    s.close()
    eq(attempts, 1)
    eq(s.count(401), nil)

    -- Learned gear is an ordinary Sell entry on subsequent visits.
    s, g, E, M = buybackClient(newClient)
    E.Edit(M, "account", "quick", true)
    E.Edit(M, "account", "learn", true)
    E.Edit(M, "account", "limit", 1)
    s.bindings.J = "EKOMERCHANTS_TOGGLE_JUNK"
    local buttons = s.addBag(0, 2)
    s.gear["item:501"] = true
    for i = 1, 5 do
        s.acquire(1, 501, 1)
        s.open()
        s.sell(1)
        s.close()
    end
    eq(M.Rules.get(501), "sell")
    s.acquire(1, 501, 1)
    s.acquire(2, 501, 1)
    -- Learned rules use the same bag indicators and shortcut as manual rules.
    g.ContainerFrameCombinedBags:Show()
    g.ContainerFrameCombinedBags:UpdateItems()
    E.Edit(M, "account", "learn", false)
    eq(junkBadge(buttons[1]):IsVisible(), true)
    eq(junkBadge(buttons[2]):IsVisible(), true)
    s.mouseFocus = buttons[2]
    s.key("J")
    eq(M.Rules.get(501), nil)
    eq(junkBadge(buttons[1]):IsVisible(), false)
    eq(junkBadge(buttons[2]):IsVisible(), false)
    E.Undo()
    eq(M.Rules.get(501), "sell")
    eq(junkBadge(buttons[1]):IsVisible(), true)
    eq(junkBadge(buttons[2]):IsVisible(), true)
    s.open()
    E.Edit(M, "account", "gear", true)
    eq(#s.sold, 0)
    s.close()
    s.open()
    eq(#s.sold, 1)
    eq(s.sold[1], 501)
    s.close()
    M.Rules.set(501, "item:501", "keep")
    s.open()
    eq(#s.sold, 1)
    eq(#s.errors, 0)
end
