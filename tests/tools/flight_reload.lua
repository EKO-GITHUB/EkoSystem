local flights = dofile("tests/tools/flights.lua")

return function(newClient, eq, forever)
    local total = forever and 259 or 216
    local function takeoff()
        local s = newClient()
        local F = flights(s)
        local E, T = F.enable()
        s.env.UnitPosition = function() return 100, 0, 0, 0 end
        F.fly(not forever)
        F.advance(61)
        return s, F, E, T
    end

    -- Simulate a new Lua environment and an independent session clock.
    local function load(db, serverTime, riding, setup)
        local s = newClient()
        local F = flights(s)
        s.env.EkoUIDB, s.now, F.riding = db, serverTime, riding
        s.env.UnitPosition = function() return 800, 0, 0, 0 end
        if setup then setup(s.env) end
        local E, T = F.load()
        E.Refresh()
        eq(T.bar, nil)
        return s, F, E, T
    end
    local function enter(s)
        s.fire("PLAYER_ENTERING_WORLD", false, true)
        s.tick()
    end

    local s, F, E, T = takeoff()
    s.env.UnitOnTaxi = nil
    s.fire("PLAYER_LEAVING_WORLD")
    eq(T.bar:IsShown(), false)
    s.fire("PLAYER_LOGOUT")
    local saved = E.db.flightResume
    s, F, E, T = load(E.db, s.now+4, true)
    enter(s)
    eq(T.bar and T.bar:IsShown(), true)
    eq(T.bar.title.text, "East")
    eq(T.bar.detail.text, T.L.remaining:format(T.Time(total-65), T.Time(total)))
    eq(T.bar.fill:GetWidth(), T.bar.track:GetWidth()*(65/total))
    eq(T.bar.value:IsShown(), false)
    eq(F.requests, 0)
    eq(E.db.flightResume, nil)
    for key in pairs(saved) do
        eq(({ character=true, name=true, seconds=true, elapsed=true, savedAt=true })[key], true)
    end
    s.env.UnitPosition = function() return 815, 0, 0, 0 end
    F.advance(0.5)
    eq(T.bar.value.text, T.L.speed:format(30))
    F.advance(49.5)
    s.fire("PLAYER_LOGOUT")
    s.fire("PLAYER_LEAVING_WORLD")
    eq(T.bar:IsShown(), false)
    s, F, E, T = load(E.db, s.now+3, false)
    enter(s)
    eq(T.bar, nil)
    F.riding = true
    F.advance(1)
    eq(T.bar.detail.text, T.L.remaining:format(T.Time(total-119), T.Time(total)))
    F.land()
    eq(T.bar:IsShown(), false)
    eq(F.idle(), true)
    eq(E.db.flightTimes, nil)
    eq(#s.errors, 0)

    -- A world transition alone must discard the previous trip.
    s, F, E, T = takeoff()
    s.fire("PLAYER_LEAVING_WORLD")
    s.fire("PLAYER_ENTERING_WORLD", false, false)
    s.tick()
    eq(T.bar:IsShown(), false)
    s.fire("PLAYER_LOGOUT")
    eq(E.db.flightResume, nil)

    -- Unknown and expired estimates still resume in elapsed-time mode.
    for _, unknown in ipairs({ true, false }) do
        s, F, E, T = takeoff()
        F.advance(239)
        s.fire("PLAYER_LOGOUT")
        if unknown then E.db.flightResume.seconds = nil end
        s, F, E, T = load(E.db, s.now+2, true)
        enter(s)
        eq(T.bar.detail.text, T.L.elapsed:format("5:02"))
        eq(T.bar.track:IsShown(), not unknown)
        s.env.TaxiRequestEarlyLanding()
        eq(T.bar:IsShown(), false)
        s.fire("PLAYER_LOGOUT")
        eq(E.db.flightResume, nil)
        eq(E.db.flightTimes, nil)
    end

    -- Consume each snapshot once. A later refresh, toggle or unrelated taxi
    -- must never revive a discarded record.
    local hidden = {}
    local function reject(change, initial, reloading)
        local origin, _, suite = takeoff()
        origin.fire("PLAYER_LOGOUT")
        local other, flight, core, tools = load(suite.db, origin.now+3, true, function(g)
            g.issecretvalue = function(value) return value == hidden end
            change(g, suite.db.flightResume)
        end)
        other.fire("PLAYER_ENTERING_WORLD", initial, reloading)
        other.tick()
        eq(core.db.flightResume, nil)
        eq(tools.bar, nil)
        eq(flight.idle(), true)
        flight.riding = true
        enter(other)
        eq(tools.bar, nil)
        eq(#other.errors, 0)
    end
    for _, change in ipairs({
        function(g) g.UnitGUID = function() return "Player-2" end end,
        function(g) g.GetServerTime = nil end,
        function(g) g.GetTime = function() return hidden end end,
        function(g) g.UnitOnTaxi = function() return hidden end end,
        function(g, record) g.issecrettable = function(t) return t == record end end,
        function(_, record) record.name = "|Hinvalid" end,
        function(_, record) record.name = hidden end,
        function(_, record) record.elapsed = 3599 end,
        function(_, record) record.elapsed = 0/0 end,
        function(_, record) record.savedAt = record.savedAt+5 end,
        function(_, record) record.savedAt = record.savedAt-300 end,
        function(_, record) record.seconds = -1 end,
        function(_, record) record.seconds = hidden end,
    }) do reject(change, false, true) end
    reject(function() end, true, false)
    reject(function() end, false, false)
    reject(function() end, hidden, true)
    reject(function() end, false, hidden)

    for _, control in ipairs({ true, false }) do
        s, F, E, T = takeoff()
        s.fire("PLAYER_LOGOUT")
        s, F, E, T = load(E.db, s.now+2, false)
        enter(s)
        eq(F.idle(), false)
        if control then s.fire("PLAYER_CONTROL_GAINED") else F.advance(5.1) end
        eq(F.idle(), true)
        F.riding = true
        s.fire("PLAYER_MOUNT_DISPLAY_CHANGED")
        eq(T.bar, nil)
    end

    s, F, E, T = takeoff()
    s.fire("PLAYER_LOGOUT")
    s, F, E, T = load(E.db, s.now+2, true)
    E.Edit(T, "character", "flightPaths", false)
    enter(s)
    E.Undo()
    enter(s)
    eq(T.bar, nil)
    eq(E.db.flightResume, nil)

    for _, cancel in ipairs({
        function(client) client.fire("PLAYER_DEAD") end,
        function(client) client.fire("ADDON_ACTION_BLOCKED", "EkoTools") end,
        function(_, flight) flight.riding = false flight.advance(0.2) end,
        function(client) client.env.GetServerTime = nil end,
    }) do
        s, F, E, T = takeoff()
        cancel(s, F)
        s.fire("PLAYER_LOGOUT")
        eq(E.db.flightResume, nil)
    end
end
