local flights = dofile("tests/tools/flights.lua")

return function(newClient, eq, forever)
    -- A failed flight callback must retire timers, updates and map hooks.
    -- It must not interfere with the actual taxi, learn a short trip, or
    -- take down the remaining suite. Simulate both timer and event takeoff.
    for _, fault in ipairs({ "OnUpdate", "Takeoff", "PLAYER_CONTROL_LOST", "Tooltip" }) do
        local s = newClient()
        local g, F = s.env, flights(s)
        local E, B, M = s.load()
        local T = s.loadAddon("EkoTools")
        F.tools = T
        s.fire("PLAYER_LOGIN")
        E.Edit(T, "account", "flightPaths", true)
        local calls = 0
        local function fail()
            calls = calls+1
            error("EkoTools/FlightBar.lua:42: attempt to index a nil value")
        end
        if fault == "Tooltip" then T.Route = fail end
        F.open(not forever)
        F.hover(2)
        if fault ~= "Tooltip" then
            g.TakeTaxiNode(2)
            F.close()
            F.riding = true
            if fault == "OnUpdate" then
                s.fire("PLAYER_CONTROL_LOST")
                eq(T.bar:IsShown(), true)
            end
            T.Display = fail
            if fault == "PLAYER_CONTROL_LOST" then s.fire(fault) end
            F.advance(1)
        end
        F.advance(3)
        E.Refresh()
        eq(calls, 1)
        eq(T.active, false)
        eq(T.events.handlers.OnUpdate, nil)
        eq(next(T.events.events), nil)
        eq(F.idle(), true)
        eq(T.bar and T.bar:IsShown() or false, false)
        eq(F.landing, nil)
        eq(F.requests, fault == "Tooltip" and 0 or 1)
        F.land()
        eq(E.db.flightTimes, nil)
        eq(B.active, true)
        eq(M.failed, nil)
        eq(#s.errors, 0)
        eq(#s.messages, 1)
        local r = E.Diagnostics.List()[1]
        eq(r.module, "EkoTools")
        eq(r.feature, "flightPaths")
        eq(r.stack, "EkoTools/FlightBar.lua:42")
        eq(r.event, fault)
        eq(r.count, 1)
    end

    local s = newClient()
    local E, B, M = s.load()
    s.fire("PLAYER_LOGIN")
    -- Do not attempt to restore protected frames in combat. Stop the
    -- callback immediately and restore the original layout on regen.
    s.combat = true
    B.Money.update = function() error("draw") end
    s.fire("PLAYER_MONEY")
    eq(B.failed, true)
    eq(E.Diagnostics.List()[1].combat, true)
    eq(#s.messages, 0)
    eq(s.combined, true)
    s.fire("PLAYER_MONEY")
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(s.combined, false)
    eq(B.active, false)
    eq(#s.messages, 1)
    eq(#E.Diagnostics.List(), 1)
    eq(E.Diagnostics.List()[1].count, 1)
    eq(M.failed, nil)

    -- A failed sale attempt must not be retried on refresh or reopen.
    s.item(1, 7, 1, 12)
    s.item(2, 8, 1, 10)
    local attempts = 0
    s.env.C_Container.UseContainerItem = function()
        attempts = attempts + 1
        error("refused")
    end
    E.Edit(M, "account", "quick", true)
    s.merchant = true
    s.env.MerchantFrame:Show()
    s.fire("MERCHANT_SHOW")
    s.tick()
    eq(attempts, 1)
    eq(M.Inventory.saleBlocked, true)
    eq(E.Diagnostics.List()[1].event, "UseContainerItem")
    s.fire("MERCHANT_CLOSED")
    E.Refresh()
    s.fire("MERCHANT_SHOW")
    s.tick()
    eq(attempts, 1)
    eq(#s.sold, 0)
    eq(#s.errors, 0)
end
