-- Verify every imported pair with transient button IDs unrelated to the node IDs.
return function(newClient, eq, forever)
    local s = newClient()
    local g = s.env
    local E = s.load(true)
    local T = s.loadAddon("EkoTools")
    s.fire("PLAYER_LOGIN")

    local rank = 0
    g.Constants.LegacyConsts = { LEGACY_TREE_ADVENTURE_ID = 1188 }
    g.C_Traits.GetConfigIDByTreeID = function(tree) if tree == 1188 then return 7 end end
    g.C_Traits.GetNodeInfo = function(config, id)
        if config == 7 and id == 110300 then return { activeRank = rank } end
    end
    g.Enum.FlightPathState = { Current = 0, Reachable = 1, Unreachable = 2 }
    local nodes = {
        { slotIndex = 16, name = "A", state = 0 },
        { slotIndex = 3, name = "B", state = 1 },
    }
    g.C_TaxiMap = { GetAllTaxiNodes = function() return nodes end }
    g.GetNumRoutes = function(slot) if slot == 3 then return 1 end end
    g.TaxiGetNodeSlot = function(slot, leg, start)
        if slot == 3 and leg == 1 then return start and 16 or 3 end
    end

    local expected = forever and { Horde = 478, Alliance = 449 }
        or { Horde = 7955, Alliance = 7991, Neutral = 2195 }
    local timings = T.Timings()
    eq(T.Timings(), timings)
    for faction, rows in pairs(timings) do
        g.UnitFactionGroup = function() return faction, "Localized name" end
        local count = 0
        for origin, destinations in pairs(rows) do
            for destination, seconds in pairs(destinations) do
                nodes[1].nodeID, nodes[2].nodeID = origin, destination
                local map = T.Map(1234)
                rank = 0
                eq(T.Route(map, 3).seconds, seconds)
                if forever then
                    rank = 1
                    eq(T.Route(map, 3).seconds, math.floor(seconds/1.2 + 0.5))
                end
                count = count + 1
            end
        end
        eq(count, expected[faction])
        expected[faction] = nil
    end
    eq(next(expected), nil)
    eq(E.db.flightTimes, nil)
end
