local map, icons = dofile("tests/maps/map.lua"), dofile("tests/maps/minimap.lua")
local install = dofile("tests/minimaps/client.lua")

-- EkoMaps draws on the outline that EkoMinimaps publishes, in either load
-- order and while the player stands still. Neither module knows the other.
return function(newClient, eq, forever)
    for _, order in ipairs({ { "EkoMaps", "EkoMinimaps" }, { "EkoMinimaps", "EkoMaps" } }) do
        local s = newClient()
        map(s)
        local g, x = s.env, install(s, forever)
        local E, loaded = s.load(true), {}
        for _, name in ipairs(order) do loaded[name] = s.loadAddon(name) end
        local M = loaded.EkoMaps
        local t = icons(s, M)
        g.C_CVar.GetCVarBool = function(name) return g.GetCVarBool(name) end
        g.Enum.UIMapType = { Continent = 2, Zone = 3 }
        g.Enum.FlightPathFaction = { Neutral = 0, Horde = 1, Alliance = 2 }
        g.UnitFactionGroup = function() return "Alliance" end
        g.C_Map.GetMapInfo = function() return { mapType = 3, name = "Map" } end
        g.C_TaxiMap = { GetTaxiNodesForMap = function()
            return { { name = "Corner", position = g.CreateVector2D(0.4+80/1000, 0.6-80/500), nodeID = 1, faction = 0 } }
        end }
        s.fire("PLAYER_LOGIN")
        s.tick()
        E.Edit(M, "account", "flight", true)
        s.tick()
        eq(t.icons(), 0)
        E.Edit(loaded.EkoMinimaps, "account", "square", true)
        s.tick()
        eq(t.icons(), 1)
        E.Edit(loaded.EkoMinimaps, "account", "square", false)
        s.tick()
        eq(t.icons(), 0)
        eq(#x.forbidden, 0)
        eq(#E.Diagnostics.List(), 0)
    end
end
