local diving = dofile("tests/tools/diving.lua")

return function(newClient, eq)
    local function client(prepare)
        local s = newClient()
        local dive = diving(s)
        if prepare then prepare(s.env, dive) end
        local E, T = dive.load(true)
        return s, dive, E, T, function() return T.breathAlert ~= nil and T.breathAlert:IsVisible() end
    end
    local s, dive, E, T, shown = client()
    local g = s.env

    -- Other native timers and a refill never warn, even at a low value.
    s.fire("MIRROR_TIMER_START", "EXHAUSTION", 1000, 60000, -1, 0, "Fatigue")
    s.fire("MIRROR_TIMER_PAUSE", "BREATH", 0)
    dive.start(9000, 10)
    eq(shown(), false)
    eq(dive.starts, 0)

    -- Diving again before recovering above the mark repeats only the visual.
    dive.start(9000)
    eq(#dive.sounds, 1)
    s.fire("MIRROR_TIMER_STOP", "EXHAUSTION")
    eq(shown(), true)
    dive.start(9000, 10)
    dive.start(14000)
    eq(shown(), true)
    eq(#dive.sounds, 1)
    dive.start(20000)
    eq(shown(), false)
    dive.advance(5)
    eq(shown(), true)
    eq(#dive.sounds, 2)

    -- A pause holds the wait and the warning. Zero means running.
    dive.pause(1)
    eq(shown(), false)
    dive.pause(0)
    eq(shown(), true)
    eq(#dive.sounds, 2)
    dive.start(25000)
    dive.pause(1)
    eq(dive.pending(), 0)
    dive.advance(60)
    eq(shown(), false)
    dive.pause(0)
    dive.advance(9)
    eq(shown(), false)
    dive.advance(1)
    eq(shown(), true)

    -- A long Forsaken breath uses its own maximum. A late server value waits again.
    dive.start(300000, -1, 300000)
    dive.advance(220)
    dive.value = 90000
    dive.advance(5)
    eq(shown(), false)
    eq(dive.pending(), 1)
    dive.advance(10)
    eq(shown(), true)
    s.combat = true
    dive.stop()
    dive.start(10000)
    eq(shown(), true) -- Drowning in combat matters most.
    s.combat = false

    for _, event in ipairs({ "PLAYER_DEAD", "PLAYER_LEAVING_WORLD" }) do
        dive.start(10000)
        eq(shown(), true)
        s.fire(event)
        eq(shown(), false)
        eq(dive.pending(), 0)
    end
    dive.start(10000)
    dive.stop()
    s.fire("PLAYER_ENTERING_WORLD")
    eq(shown(), false)

    -- Ignore restricted, missing and impossible readings.
    dive.secret = {}
    local count = #dive.sounds
    for _, bad in ipairs({ { dive.secret, 60000, -1, 0 }, { 5000, dive.secret, -1, 0 }, { 5000, 60000, dive.secret, 0 },
        { 5000, 60000, -1, dive.secret }, { 5000, 0, -1, 0 }, { 5000, 60000, 0/0, 0 }, { 0/0, 60000, -1, 0 },
        { 5000, math.huge, -1, 0 }, { -1, 60000, -1, 0 }, { "5000", 60000, -1, 0 }, {} }) do
        s.fire("MIRROR_TIMER_START", "BREATH", unpack(bad, 1, 4))
        eq(shown(), false)
        eq(dive.pending(), 0)
    end
    s.fire("MIRROR_TIMER_START", dive.secret, 5000, 60000, -1, 0)
    dive.start(16000)
    dive.unreadable = dive.secret
    dive.advance(1)
    eq(shown(), false)
    dive.unreadable = nil
    dive.start(16000)
    s.fire("MIRROR_TIMER_PAUSE", "BREATH", dive.secret)
    eq(dive.pending(), 0)
    eq(#dive.sounds, count)
    dive.secret = nil

    -- Follow the native bar in either half. Fall back if it is unavailable.
    local bar = g.MirrorTimerContainer
    local function anchor(expected, relative)
        dive.stop()
        dive.start(10000)
        eq(T.breathAlert.point[1], expected)
        eq(T.breathAlert.point[2], relative)
    end
    dive.height = 200
    anchor("BOTTOM", bar)
    dive.height = 900
    anchor("TOP", bar)
    eq(bar.point, nil)
    bar.forbidden = true
    anchor("TOP", g.UIParent)
    bar.forbidden = nil
    bar.GetCenter = function() end
    anchor("TOP", g.UIParent)
    g.MirrorTimerContainer = nil
    anchor("TOP", g.UIParent)
    eq(#E.Diagnostics.List(), 0)

    -- A failed sound is recorded once and leaves the warning visible.
    dive.silent = true
    anchor("TOP", g.UIParent)
    eq(shown(), true)
    eq(T.breathActive, true)
    eq(#E.Diagnostics.List(), 1)
    dive.silent, g.SOUNDKIT = nil, nil
    anchor("TOP", g.UIParent)
    eq(shown(), true)

    -- A failure in the feature stops only the feature.
    dive.stop()
    E.Edit(T, "account", "npcServices", true)
    local alert = T.breathAlert
    alert.Display = function() error("simulated failure") end
    dive.start(10000)
    eq(T.breathActive, false)
    eq(next(T.breathEvents.events), nil)
    eq(T.failed, nil)
    eq(T:Hint():find(E.L.unavailable, 1, true) ~= nil, true)
    E.Refresh()
    eq(T.breathActive, false)
    E.Edit(T, "account", "breath", false)
    eq(T:Hint():find(T.L.breath, 1, true), nil)
    eq(#s.errors, 0)

    -- Reload while underwater, on both sides of the mark.
    for _, value in ipairs({ 30000, 8000 }) do
        local _, again, _, _, visible = client(function(_, d)
            d.value, d.scale, d.max = value, -1, 60000
        end)
        eq(visible(), value < 15000)
        again.advance(15)
        eq(visible(), true)
        eq(#again.sounds, 1)
    end

    local _, _, core, module = client(function(env) env.GetMirrorTimerInfo = nil end)
    eq(module.breathActive, false)
    eq(next(module.breathEvents.events), nil)
    eq(module:Hint(), module.L.breath .. "   /   " .. core.L.unavailable)
end
