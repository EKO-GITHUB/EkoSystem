local setup = dofile("tests/maps/map.lua")

-- WoW moves the pending entries to an index table and dispatches by the
-- uppercase slash string. Model both paths, including tab completion.
local function import(g)
    local cache = {}
    setmetatable(g.SlashCmdList, { __index = cache })
    for key, fn in pairs(g.SlashCmdList) do
        local slash = g["SLASH_" .. key .. "1"]:upper()
        g.hash_SlashCmdList[slash] = fn
        g.hash_ChatTypeInfoList[slash] = key
        cache[key], g.SlashCmdList[key] = fn, nil
    end
end

return function(newClient, eq)
    local s = newClient()
    local map = setup(s)
    local g, E = s.env, s.load(true)
    g.hash_SlashCmdList, g.hash_ChatTypeInfoList = {}, {}
    local M = s.loadAddon("EkoMaps")
    local function alias(name)
        local key = "EKOMAPS" .. name:upper()
        eq(g["SLASH_" .. key .. "1"], "/" .. name)
        return g.SlashCmdList[key]
    end
    local names = { [1] = "World", [12] = "Elwynn Forest", [23] = "Forêt", [34] = "Forêt sombre" }
    g.C_Map.GetMapInfo = function(id)
        if names[id] then return { mapID = id, name = names[id], parentMapID = id == 1 and 0 or 1 } end
    end
    g.C_Map.GetFallbackWorldMapID = function() return 1 end
    local secret = {}
    g.issecretvalue = function(value) return value == secret end
    g.C_Map.GetMapChildrenInfo = function(id, kind, recursive)
        assert(id == 1 and not kind and recursive)
        return { secret, { name = secret, mapID = 21 }, { mapID = secret, name = "Forêt" },
            g.C_Map.GetMapInfo(12), g.C_Map.GetMapInfo(23), g.C_Map.GetMapInfo(34) }
    end
    s.fire("PLAYER_LOGIN")
    eq(g.SLASH_EKOMAPSWAY1, nil)
    eq(g.SLASH_EKOMAPSTOMTOM1, nil)
    E.Edit(M, "account", "navigation", true)
    local way, tom = alias("way"), alias("tomtom")
    E.Refresh()
    eq(alias("way"), way)
    map:Show()
    g.SlashCmdList.EKOMAPS("42.5 61")
    eq(M.destination.id, 12)
    way("42.5 61 Northern Gate")
    eq(M.destination.id, 23)
    eq(M.destination.name, "Northern Gate")
    eq(M.route.title.text, "Northern Gate")
    eq(M.destination.x, 0.425)
    eq(M.destination.y, 0.61)
    alias("waypoint")(" #12  0,25 100 珊瑚 ")
    eq(M.destination.id, 12)
    eq(M.destination.name, "珊瑚")
    eq(M.destination.x, 0.0025)
    eq(M.destination.y, 1)
    alias("tway")("Elwynn Forest 10.1, 21.3 Goldshire")
    eq(M.destination.id, 12)
    eq(M.destination.name, "Goldshire")
    alias("tomtomway")("FORÊT 10,1 21,3")
    eq(M.destination.id, 23)
    eq(M.destination.x, 10.1/100)
    eq(M.destination.y, 21.3/100)
    tom("Way elWYnn 20 60 East")
    eq(M.destination.name, "East")
    eq(M.destination.id, 12)
    tom("42.5,61.5 Home")
    eq(M.destination.name, "Home")
    eq(M.destination.id, 23)
    tom("/way #12 20 20 Test")
    eq(M.destination.name, "Test")
    eq(M.destination.id, 12)
    local before = M.destination
    for _, bad in ipairs({ "10 -20", "101 40", "10,, 40", "10 2.4.3", "#0 30 30", "#999 12 13",
        "forestx 20 20", "1 5 |Hfoo", "12 34 " .. string.rep("x", 49), secret, "for 20 20" }) do
        way(bad)
        eq(M.destination, before)
    end
    eq(s.messages[#s.messages]:find(M.L.unknownMap, 1, true) ~= nil, true)
    way("local")
    eq(s.messages[#s.messages]:find(M.L.noWaypoint, 1, true) ~= nil, true)
    way("list")
    eq(s.messages[#s.messages]:find("Test", 1, true) ~= nil, true)
    way("arrow")
    eq(s.messages[#s.messages]:find("Elwynn Forest", 1, true) ~= nil, true)
    tom("help")
    eq(s.messages[#s.messages-1]:find("/waypoint", 1, true) ~= nil, true)
    tom("")
    eq(g.EkoSystemOptions.tabs.EkoMaps.selected, true)
    eq(M.destination, before)
    s.combat = true
    way("clear")
    eq(M.destination, before)
    s.combat = false
    way("reset not #12")
    way("reset #23")
    way("reset Unknown")
    eq(M.destination, before)
    way("reset away")
    eq(M.destination, nil)
    way("20 30")
    way("reset away")
    eq(M.destination.id, 23)
    way("reset not Elwynn Forest")
    eq(M.destination, nil)
    way("20 30")
    way("reset Forêt")
    eq(M.destination, nil)
    for _, action in ipairs({ "clear", "arrow clear", "arrow remove", "reset all" }) do
        alias("wayb")("Return point")
        eq(M.destination.name, "Return point")
        eq(M.destination.x, s.player[23][1])
        eq(M.destination.id, 23)
        eq(M.route.detail.text, M.L.arrived)
        tom(action)
        eq(M.destination, nil)
    end
    eq(#M.places(), 0)
    alias("wayback")("")
    eq(M.destination.name, M.L.here)
    g.C_Map.GetMapChildrenInfo = nil
    way("Elwynn Forest 5 1")
    eq(M.destination.name, M.L.here)
    way("#12 5 1")
    eq(M.destination.id, 12)
    import(g)
    eq(g.hash_SlashCmdList["/WAY"], way)
    E.Edit(M, "character", "navigation", false)
    eq(g.hash_SlashCmdList["/WAY"], nil)
    eq(g.hash_ChatTypeInfoList["/TOMTOM"], nil)
    eq(g.SLASH_EKOMAPSWAY1, nil)
    eq(M.destination, nil)
    E.Undo()
    eq(type(alias("way")), "function")
    way("10 10") -- A stale callback retained in a proxy cannot act.
    eq(M.destination, nil)
    eq(#E.Diagnostics.List(), 0)

    -- Pending, imported, secure and newly loaded owners all keep their tags.
    local other = newClient()
    setup(other)
    local env, core = other.env, other.load(true)
    local maps = other.loadAddon("EkoMaps")
    local function foreign() error("Unexpected foreign command") end
    env.SLASH_OTHER1, env.SLASH_OTHER2 = "/other", "/WaY"
    env.SlashCmdList.OTHER = foreign
    env.hash_SlashCmdList = { ["/WAYPOINT"] = foreign }
    env.hash_ChatTypeInfoList = { ["/WAYPOINT"] = "FOREIGN" }
    env.IsSecureCmd = function(tag) return tag == "/TWAY" end
    other.fire("PLAYER_LOGIN")
    core.Edit(maps, "account", "navigation", true)
    eq(env.SLASH_EKOMAPSWAY1, nil)
    eq(env.SLASH_EKOMAPSWAYPOINT1, nil)
    eq(env.SLASH_EKOMAPSTWAY1, nil)
    eq(env.SLASH_EKOMAPSTOMTOM1, "/tomtom")
    env.SLASH_LATE1, env.SlashCmdList.LATE = "/wayb", foreign
    other.fire("ADDON_LOADED", "Late")
    eq(env.SLASH_EKOMAPSWAYB1, nil)
    env.hash_SlashCmdList["/TOMTOM"], env.hash_ChatTypeInfoList["/TOMTOM"] = foreign, "TOMTOM"
    other.loaded.TomTom = true
    other.fire("ADDON_LOADED", "TomTom")
    eq(env.SLASH_EKOMAPSTOMTOM1, nil)
    eq(env.SLASH_EKOMAPSTOMTOMWAY1, nil)
    env.SlashCmdList.EKOMAPS("5 10")
    eq(maps.destination.id, 23)
    maps:Disable()
    eq(env.SlashCmdList.OTHER, foreign)
    eq(env.SlashCmdList.LATE, foreign)
    eq(env.hash_SlashCmdList["/WAYPOINT"], foreign)
    eq(env.hash_SlashCmdList["/TOMTOM"], foreign)
    eq(env.hash_ChatTypeInfoList["/TOMTOM"], "TOMTOM")
    eq(next(maps.events.events), nil)
    eq(#core.Diagnostics.List(), 0)
end
