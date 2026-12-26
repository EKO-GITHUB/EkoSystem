-- Zones around the player's map 100, with the world's zero line inside it.
-- World X points north and world Y points west. Map 99 overlaps its neighbors,
-- 105 lies in another world at the same position and 106 has no projection.
return function(s)
    local g = s.env
    local w = { reads = 0, taxi = 0, nodes = {}, zones = {
        [10] = { type = 2, parent = 1, name = "Land", world = 0, north = 5000, south = -5000, west = 7500, east = -7500 },
        [99] = { type = 3, parent = 10, name = "Overlap", world = 0, north = 200, south = -1100, west = 700, east = -1100 },
        [100] = { type = 3, parent = 10, name = "Home", world = 0, north = -1000, south = -2000, west = 500, east = -1000 },
        [101] = { type = 3, parent = 10, name = "North", world = 0, north = 0, south = -1000, west = 500, east = -1000 },
        [102] = { type = 3, parent = 10, name = "South", world = 0, north = -2000, south = -3000, west = 500, east = -1000 },
        [103] = { type = 3, parent = 10, name = "East", world = 0, north = -1000, south = -2000, west = -1000, east = -2500 },
        [104] = { type = 3, parent = 10, name = "West", world = 0, north = -1000, south = -2000, west = 2000, east = 500 },
        [105] = { type = 3, parent = 10, name = "Elsewhere", world = 1, north = -1000, south = -2000, west = 500, east = -1000 },
        [106] = { type = 3, parent = 10, name = "Unknown" },
        [107] = { type = 4, parent = 100, name = "Cave", world = 0, north = -1400, south = -1600, west = -100, east = -400 },
    } }
    g.Enum.UIMapType = { Cosmic = 0, World = 1, Continent = 2, Zone = 3, Dungeon = 4 }
    g.Enum.FlightPathFaction = { Neutral = 0, Horde = 1, Alliance = 2 }
    s.zone, s.player = 100, { [100] = { 0.5, 0.5 } }
    local function info(id)
        local zone = w.zones[id]
        return zone and { mapID = id, name = zone.name, mapType = zone.type, parentMapID = zone.parent }
    end
    g.C_Map.GetMapInfo = info
    g.C_Map.GetMapChildrenInfo = function(root, kind, all)
        assert(root == 10 and kind == nil and all == true)
        local list = {}
        for id, zone in pairs(w.zones) do if zone.type > 2 then list[#list+1] = info(id) end end
        return list
    end
    g.C_Map.GetWorldPosFromMapPos = function(id, p)
        w.reads = w.reads+1
        local zone = w.zones[id]
        if not zone or not zone.world then return end
        local x, y = p:GetXY()
        return zone.world, g.CreateVector2D(zone.north+y*(zone.south-zone.north), zone.west+x*(zone.east-zone.west))
    end
    g.C_Map.GetMapWorldSize = function(id)
        local zone = w.zones[id]
        if not zone or not zone.world then return 0, 0 end
        return zone.west-zone.east, zone.north-zone.south
    end
    -- The overlapping map knows which neighbor owns a spot, as in the client.
    g.C_Map.GetMapInfoAtPosition = function(id, x, y)
        local zone = w.zones[id]
        if id == 99 then
            local north, west = zone.north+y*(zone.south-zone.north), zone.west+x*(zone.east-zone.west)
            local own = w.zones[101]
            if north <= own.north and north >= own.south and west <= own.west and west >= own.east then return info(101) end
        end
        return info(id)
    end
    -- List a flight point on every map that contains it.
    g.C_TaxiMap = { GetTaxiNodesForMap = function(id)
        w.taxi = w.taxi+1
        local list, zone = {}, w.zones[id]
        for i, node in ipairs(w.nodes) do
            if zone.world == node.world then
                local x, y = (zone.west-node.west)/(zone.west-zone.east), (zone.north-node.north)/(zone.north-zone.south)
                if x >= 0 and x <= 1 and y >= 0 and y <= 1 then
                    list[#list+1] = { nodeID = node.id or 200+i, name = node.name, faction = node.faction or 0,
                        position = g.CreateVector2D(x, y) }
                end
            end
        end
        return list
    end }
    -- Yards north and east of the player at the center of map 100.
    function w.node(name, north, east, faction, id, world)
        w.nodes[#w.nodes+1] = { name = name, north = -1500+north, west = -250-east, faction = faction, id = id, world = world or 0 }
    end
    return w
end
