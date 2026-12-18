local flights = dofile("tests/tools/flights.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local F, g = flights(s), s.env
    local x, y, z, map = -9, -12, 0, 0
    local hidden, calls, reported = {}, 0, 0
    g.issecretvalue = function(value) return value == hidden end
    g.GetUnitSpeed = function() reported = reported+1 return 7 end
    g.UnitPosition = function(unit)
        eq(unit, "player")
        calls = calls+1
        return x, y, z, map
    end
    local E, T = F.load()
    F.fly()
    F.advance(1)
    F.land()
    eq(calls, 0)
    E.Edit(T, "account", "flightPaths", true)
    F.open(not forever)
    F.hover(2)
    g.TakeTaxiNode(2)
    F.close()
    F.advance(0.5)
    eq(calls, 0)
    F.riding = true
    s.fire("PLAYER_CONTROL_LOST")
    local bar = T.bar
    local function expect(speed)
        eq(bar:IsVisible(), true)
        eq(bar:IsMouseEnabled(), false)
        eq(bar.value:IsShown(), speed ~= nil)
        eq(bar.value.text, speed and ("%d yd/s"):format(speed) or "")
    end
    expect(nil)
    eq(calls, 1)
    F.advance(0.25)
    eq(calls, 1)
    x, y = 0, 0
    F.advance(0.25)
    expect(30)
    eq(calls, 2)
    F.advance(0.25)
    expect(30)
    eq(calls, 2)
    x = 20
    F.advance(0.5)
    expect(27) -- 20 yards over the actual 0.75 seconds.
    F.advance(0.5)
    expect(0)
    eq(bar.fill:IsShown(), true)
    eq(bar.track:IsShown(), true)
    eq(E.db.flightTimes, nil)
    eq(F.idle(), true)
    F.land()
    eq(bar:IsShown(), false)
    eq(T.events.handlers.OnUpdate, nil)
    eq(E.db.flightTimes[next(E.db.flightTimes)], 2)
    F.advance(2)
    eq(calls, 4)

    -- Neither the previous position nor the measured speed carries over.
    -- Continue measuring after the learned estimate expires.
    F.fly()
    local started = g.GetTime()
    expect(nil)
    map, x = 1, 21
    F.advance(0.5)
    expect(nil)
    x = 31
    F.advance(0.5)
    expect(20)
    x = 3000
    F.advance(0.5)
    expect(nil)
    x = 3010
    F.advance(0.5)
    expect(20)
    eq(bar.detail.text, T.L.elapsed:format("0:02"))
    F.advance(3)
    expect(nil)
    x = 3000
    F.advance(0.5)
    expect(20)

    -- A jump and its correction are unreliable. Sustained fast motion
    -- should still display the measured speed, even at 2,000 yards/s.
    x = 4000
    F.advance(0.5)
    expect(nil)
    x = 3000
    F.advance(0.5)
    expect(nil)
    x = 2000
    F.advance(0.5)
    expect(2000)
    map, x = 2, 1000
    F.advance(0.5)
    expect(nil)
    x = 0
    F.advance(0.5)
    expect(nil)
    x = -1000
    F.advance(0.5)
    expect(2000)
    x = -1010
    F.advance(0.5)
    expect(20)

    -- A missing, restricted or malformed result erases the baseline. Two
    -- good positions must follow before the readout can return.
    for _, values in ipairs({
        {}, {hidden, 0, 0, 1}, {0, hidden, 0, 1}, {0, 0, hidden, 1}, {0, 0, 0, hidden},
        {0/0, 0, 0, 1}, {0, math.huge, 0, 1}, {-math.huge, 0, 0, 1}, {"2", 0, 0, 1},
        {0, 0, 0}, {0, 0, 0, -1}, {0, 0, 0, 1.5},
    }) do
        x, y, z, map = unpack(values)
        F.advance(0.5)
        expect(nil)
        x, y, z, map = -1, 2, 0, 1
        F.advance(0.5)
        expect(nil)
        y = 12
        F.advance(0.5)
        expect(20)
    end
    -- A failed optional API stops just that measurement for this flight.
    local failures = 0
    local position = g.UnitPosition
    g.UnitPosition = function() failures = failures+1 error("unavailable") end
    F.advance(0.5)
    expect(nil)
    F.advance(1)
    expect(nil)
    eq(failures, 1)
    F.land()
    eq(E.db.flightTimes[next(E.db.flightTimes)], math.floor(g.GetTime()-started+0.5))

    -- An unknown duration still allows motion. Combat restrictions can
    -- remove the reading without taking down the elapsed time.
    g.UnitPosition = position
    g.GetTaxiMapID, g.C_TaxiMap, g.TaxiNodePosition = nil, nil, nil
    F.fly()
    expect(nil)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    x = -6
    F.advance(0.5)
    expect(10)
    eq(bar.track:IsShown(), false)
    x = hidden
    F.advance(0.5)
    expect(nil)
    eq(bar.detail.text, T.L.elapsed:format("0:01"))
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    x = 12
    F.advance(0.5)
    x = 24
    F.advance(0.5)
    expect(24)
    local last = calls
    E.Edit(T, "character", "flightPaths", false)
    F.advance(1)
    eq(bar:IsShown(), false)
    eq(T.events.handlers.OnUpdate, nil)
    eq(F.idle(), true)
    eq(calls, last)
    eq(reported, 0)
    eq(#s.errors, 0)
    eq(#E.Diagnostics.List(), 0)
end
