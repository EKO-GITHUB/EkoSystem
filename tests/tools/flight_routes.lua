local flights = dofile("tests/tools/flights.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local F, g = flights(s), s.env
    local E, T = F.enable()
    local a, b = F.nodes[1], F.nodes[2]
    local function route()
        return T.Route(T.Map(), F.stops[#F.stops])
    end

    local original = route()
    eq(original.seconds, forever and 259 or 216)
    F.rank = 1
    eq(route().seconds, 216)
    T.Record(route(), 120)
    eq(route().seconds, 120)
    F.rank = 0
    eq(route().seconds, forever and 259 or 120)
    g.C_Traits.GetConfigIDByTreeID = function() error("unavailable") end
    eq(route().seconds, forever and 259 or 120)
    T.Record(route(), 108)
    eq(route().seconds, 108)
    F.faction = "Horde"
    a.nodeID, b.nodeID = 22, 25
    eq(route().seconds, forever and 159 or 103)
    a.nodeID, b.nodeID = 2529, 2537
    if not forever then
        eq(route().seconds, 223)
        F.faction = "Alliance"
        eq(route().seconds, 223)
        F.faction = nil
        eq(route().seconds, 223)
    end

    -- Unknown points use per-hop map distance. A direct, a detour and a
    -- return trip must have independent records even on pooled map buttons.
    F.faction = "Alliance"
    a.nodeID, b.nodeID = 40500, 40501
    eq(route().seconds, 58)
    T.Record(route(), 80)
    F.stops = { 1, 3, 2 }
    eq(route().seconds, 81)
    F.stops = { 1, 3 }
    T.Record(route(), 34)
    a.state, F.nodes[3].state = 1, 0
    F.stops = { 3, 2 }
    T.Record(route(), 55)
    a.state, F.nodes[3].state = 0, 1
    F.stops = { 1, 3, 2 }
    eq(route().seconds, 89)
    T.Record(route(), 77)
    eq(route().seconds, 77)
    F.stops = { 1, 2 }
    eq(route().seconds, 80)
    F.stops = { 2, 1 }
    a.state, b.state = 1, 0
    eq(route().seconds, 58)

    -- Fall back to the community pair when the chosen hops include an
    -- unknown intermediate stop. A recorded detour still wins next time.
    a.state, b.state = 0, 1
    F.faction = "Horde"
    a.nodeID, b.nodeID = 22, 25
    F.stops = { 1, 3, 2 }
    eq(route().seconds, forever and 159 or 103)
    T.Record(route(), 211)
    eq(route().seconds, 211)
    F.stops = { 1, 2 }
    eq(route().seconds, forever and 159 or 103)

    -- Unmapped classic nodes can be timed locally. Never mix their map
    -- coordinates with modern geometry or substitute button IDs for node IDs.
    g.GetTaxiMapID, g.C_TaxiMap = nil, nil
    eq(route().seconds, 436)
    g.TaxiNodePosition = nil
    eq(route().seconds, nil)
    F.open()
    eq(F.hover(2), T.L.unknown)
    g.TakeTaxiNode(2)
    F.riding = true
    s.fire("PLAYER_CONTROL_LOST")
    F.advance(61)
    eq(T.bar.detail.text, T.L.elapsed:format("1:01"))
    eq(T.bar.track:IsShown(), false)
    F.land()
    eq(route().seconds, 61)

    local times = {}
    for i = 1, 1024 do times["test"..i] = i end
    E.db.flightTimes = times
    T.Record(original, 50)
    local count = 0
    for _ in pairs(times) do count = count+1 end
    eq(count, 1024)
    eq(times[original.key], 50)
    eq(#s.errors, 0)
end
