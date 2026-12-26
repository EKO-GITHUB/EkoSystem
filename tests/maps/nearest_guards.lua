local setup, world = dofile("tests/maps/map.lua"), dofile("tests/maps/world.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local map = setup(s)
    local w = world(s)
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local L, hidden = M.L, {}
    local side, class, facing = "Alliance", "HUNTER", nil
    g.issecretvalue = function(value) return value == hidden end
    g.issecrettable = function(t) return t.restricted == true end
    g.UnitFactionGroup = function() return side end
    g.UnitClass = function() return "Class", class end
    g.GetPlayerFacing = function() return facing end
    g.C_TradeSkillUI = { GetTradeSkillDisplayName = function(line) return "Skill " .. line end }
    local lines = {}
    g.GetProfessions = function() return unpack(lines, 1, 7) end
    g.GetProfessionInfo = function(line) return "Name", 1, 75, 150, 2, 40, line end
    s.fire("PLAYER_LOGIN")
    local function set(key, value) E.Edit(M, "account", key, value) end
    local command = g.SlashCmdList.EKOMAPS
    local function printed() return s.messages[#s.messages] end
    local function said(text) return printed():find(text, 1, true) ~= nil end
    local words = "/ekomap nearest " .. (forever and "flight · inn · repair · mailbox · trainer · profession" or "flight")
    local index = M.travelData()
    for id in pairs(index) do index[id] = nil end
    for id in pairs(w.zones) do index[id] = {} end
    if forever then for _, kind in ipairs(M.serviceKinds) do M.services[kind] = {} end end

    -- Waypoints off and combat act before the search.
    w.node("Tower", 100, 0)
    command("nearest flight")
    eq(said(E.L.no), true)
    set("navigation", true)
    s.combat = true
    command("nearest flight")
    eq(said(E.L.locked), true)
    s.combat = false
    eq(M.destination, nil)
    eq(w.reads+w.taxi, 0)

    -- An absent or unknown word prints the ones this client knows.
    for _, input in ipairs({ "nearest", "  NEAREST  ", "nearest bank", "nearest flight now", "nearest 10 20" }) do
        command(input)
        eq(said(words), true)
        eq(M.destination, nil)
    end
    command("help")
    eq(s.messages[#s.messages-2]:find(words, 1, true) ~= nil, true)
    if not forever then
        for _, word in ipairs({ "inn", "repair", "mailbox", "trainer", "profession" }) do
            command("nearest " .. word)
            eq(said(words), true)
        end
        eq(#M.targets, 1)
        eq(M.eachService, nil)
    end
    eq(w.reads+w.taxi, 0)
    for _, alias in ipairs({ "WAY", "TOMTOM", "WAYPOINT" }) do
        g.SlashCmdList["EKOMAPS" .. alias]("Nearest  FLIGHT")
        eq(M.destination.name, "Tower")
        eq(M.destination.id, 100)
        eq(M.route.detail.text, "N   ·   100 yd")
        M.navigate(nil)
    end
    -- These two read everything after them as a name, as with clear.
    g.SlashCmdList.EKOMAPSWAYB("nearest flight")
    eq(M.destination.name, "nearest flight")
    M.navigate(nil)

    -- Run a search and return the destination, or nil and the reason.
    local function find(word)
        M.navigate(nil)
        local count = #s.messages
        command("nearest " .. word)
        if M.destination then
            eq(#s.messages, count)
            return M.destination
        end
        return nil, s.messages[#s.messages]:match("|r  (.*)$")
    end
    local function none(word, reason)
        local p, text = find(word)
        eq(p, nil)
        eq(text, reason or L.nearestNone)
    end
    local function flight(name, id)
        local p = find("flight")
        eq(p and p.name, name)
        eq(p and p.id, id)
    end

    -- Flight points of the other side, restricted ones and another world.
    w.nodes = {}
    w.node("Foe", 50, 0, 1)
    w.node("Other world", 10, 0, 0, nil, 1)
    w.node("zzOLDTower", 20, 0)
    w.node("Nighthaven", 30, 0, 2, 62)
    w.node("Crown Guard", 40, 0, 0, 87)
    w.node("Friend", 0, -200, 2)
    flight(forever and "Friend" or "Crown Guard", 100)
    class = "DRUID"
    flight("Nighthaven", 100)
    class = "HUNTER"
    side = "Horde"
    flight(forever and "Foe" or "Crown Guard", 100)
    side = hidden
    if forever then none("flight") else flight("Crown Guard", 100) end
    side = "Alliance"

    -- Overlapping maps list the same station. Use the zone it belongs to and
    -- keep the current map when that one lists it too.
    w.nodes = {}
    w.node("Station", 1100, 0)
    flight("Station · North", 101)
    eq(math.abs(M.destination.y-0.4) < 0.0001, true)
    eq(math.abs(M.destination.x-0.5) < 0.0001, true)
    g.C_Map.GetMapInfoAtPosition = nil
    flight("Station · Overlap", 99)
    w.nodes = {}
    w.node("Hill, North", 900, 0)
    flight("Hill, North · Overlap", 99)
    w.zones[99] = nil
    flight("Hill, North", 101)
    -- Two versions of a map can share a name.
    w.nodes[1].name, w.zones[101].name = "Hill", "Home"
    flight("Hill", 101)
    w.zones[101].name = "North"
    w.nodes = {}
    w.node("Border", 500, 0)
    flight("Border", 100)

    -- In a cave or on the continent map, still name a proper zone.
    w.nodes = {}
    w.node("Station", 0, 600)
    s.zone, s.player = 107, { [107] = { 0.5, 0.5 } }
    flight("Station · Home", 100)
    eq(M.route.detail.text, "E   ·   600 yd")
    s.zone, s.player = 10, { [10] = { 7750/15000, 0.65 } }
    flight("Station · Home", 100)
    s.zone, s.player = 100, { [100] = { 0.5, 0.5 } }
    if not forever then
        -- Without a map tree only the current map is left.
        w.nodes = {}
        w.node("Far", 1100, 0)
        w.node("Near", -300, 0)
        local children = g.C_Map.GetMapChildrenInfo
        for _, broken in ipairs({ false, hidden, function() error("broken") end, function() return hidden end,
            function() return { hidden, { restricted = true }, { mapID = hidden, mapType = 3 }, { mapID = 101, mapType = hidden } } end }) do
            g.C_Map.GetMapChildrenInfo = broken or nil
            flight("Near", 100)
        end
        w.nodes[2] = nil
        none("flight")
        g.C_Map.GetMapChildrenInfo = children
        flight("Far · North", 101)
    else
        -- The fixed nodes fill in for the client, with the same side rule.
        w.nodes = {}
        g.C_Map.GetAreaInfo = function(area) return "Area " .. area end
        index[100] = { { "flight", 0.5, 0.6, 1, "Horde", 5 }, { "boat", 0.5, 0.5, 2 } }
        index[102] = { { "flight", 0.5, 0.1, 3, "Alliance", 6 }, { "flight", 0.5, 0.2, 4, nil, 7 } }
        index[10] = { { "flight", 0.5, 0.65, 3, "Alliance", 6 } }
        flight("Area 3 · South", 102)
        g.C_TaxiMap = nil
        flight("Area 3 · South", 102)
        side = "Horde"
        flight("Area 1", 100)
        side = nil
        flight("Area 4 · South", 102)
        side = "Alliance"
    end
    if not g.C_TaxiMap then w = world(s) end
    w.nodes = {}
    w.node("Tower", 100, 0)
    s.zone, s.player = 100, { [100] = { 0.5, 0.5 } }

    -- Missing, failing and restricted answers end with a reason.
    local function without(object, key, word, reason)
        local original = object[key]
        for _, broken in ipairs({ false, hidden, function() error("broken") end, function() return hidden, hidden end, function() end }) do
            object[key] = broken or nil
            none(word, reason)
        end
        object[key] = original
    end
    without(g.C_Map, "GetBestMapForUnit", "flight", L.noPosition)
    without(g.C_Map, "GetPlayerMapPosition", "flight", L.noPosition)
    without(g.C_Map, "GetWorldPosFromMapPos", "flight", L.noPosition)
    without(g, "CreateVector2D", "flight", L.noPosition)
    if forever then index[100], index[102] = {}, {} end
    without(g.C_TaxiMap, "GetTaxiNodesForMap", "flight")
    local project = g.C_Map.GetWorldPosFromMapPos
    for _, position in ipairs({ { hidden, 1 }, { 1, hidden }, { 0/0, 1 }, { math.huge, 1 }, { "x", 1 }, { 5, 5 } }) do
        g.C_Map.GetWorldPosFromMapPos = function() return 0, g.CreateVector2D(position[1], position[2]) end
        none("flight", L.noPosition)
    end
    g.C_Map.GetWorldPosFromMapPos = function(id, p) return p:GetXY(), select(2, project(id, p)) end
    none("flight", L.noPosition)
    g.C_Map.GetWorldPosFromMapPos = project
    flight("Tower", 100)

    if forever then
        -- Each record keeps the rules of the map icons, across zones.
        local function records(kind, list) M.services[kind] = list end
        local function service(word, name, id, x, y)
            local p = find(word)
            eq(p and p.name, name)
            eq(p and p.id, id)
            eq(p and math.floor(p.x*10000+0.5), x)
            eq(p and math.floor(p.y*10000+0.5), y)
        end
        eq(M.travel, nil)
        for _, target in ipairs(M.targets) do
            if target.key ~= "flight" then none(target.word) end
        end
        records("repair", { [100] = "H50005000A50008000B50001000", [101] = "A50009900", [105] = "B50005000", [106] = "B50005000" })
        service("repair", L.oneRepair, 100, 5000, 8000)
        side = "Horde"
        service("repair", L.oneRepair, 100, 5000, 5000)
        side = hidden
        service("repair", L.oneRepair, 100, 5000, 1000)
        side = "Alliance"
        records("mailbox", { [105] = "B50005000", [106] = "B50005000" })
        none("mailbox")
        -- Equal distances keep the current map, then the lower map ID.
        records("mailbox", { [104] = "B90005000", [103] = "B26675000", [102] = "B50003500" })
        service("mailbox", L.oneMailbox .. " · South", 102, 5000, 3500)
        records("mailbox", { [104] = "B90005000", [103] = "B10005000" })
        service("mailbox", L.oneMailbox .. " · East", 103, 1000, 5000)

        -- Class trainers without pet and demon trainers.
        records("classtrainer", { [100] = "Ax50005000Ay50005000Aw50005500Hh50005500", [101] = "Ah50005000", [102] = "Al50009000" })
        service("trainer", L.oneClassTrainer .. " · North", 101, 5000, 5000)
        class = "WARLOCK"
        service("trainer", L.oneClassTrainer .. " · South", 102, 5000, 9000)
        class = "MAGE"
        none("trainer")
        class = hidden
        none("trainer")
        class = "HUNTER"

        -- Profession trainers without riding, narrowed like the map icons.
        records("professiontrainer", { [100] = "Br50005000Ba50006000Hb50005100", [101] = "Bc50005000", [104] = "Bm50005000" })
        service("profession", "Skill 171", 100, 5000, 6000)
        lines = { 186, 185 }
        service("profession", "Skill 185 · North", 101, 5000, 5000)
        lines = { 186, 182 }
        service("profession", "Skill 186 · West", 104, 5000, 5000)
        lines = { 164, 182 }
        none("profession")
        set("knownProfessions", false)
        service("profession", "Skill 171", 100, 5000, 6000)
        set("knownProfessions", true)
        lines = { 164, hidden }
        service("profession", "Skill 171", 100, 5000, 6000)
        lines = {}
        g.C_TradeSkillUI = nil
        service("profession", L.oneProfessionTrainer, 100, 5000, 6000)
        eq(M.events.events.SKILL_LINES_CHANGED, nil)
        eq(M.travel, nil)
    end

    -- The arrow points across the border. Check every direction with signs.
    local shaft
    for _, child in ipairs(M.route.arrow.children) do
        if child.kind == "Line" then shaft = child break end
    end
    local function points(east, north)
        eq(math.abs(shaft.endPoint[3]-11*east) < 0.0001, true)
        eq(math.abs(shaft.endPoint[4]-11*north) < 0.0001, true)
    end
    facing = 0
    local half = math.sqrt(0.5)
    for _, case in ipairs({
        { 600, 0, 101, "N", 600, 0, 1 }, { -600, 0, 102, "S", 600, 0, -1 },
        { 0, 900, 103, "E", 900, 1, 0 }, { 0, -900, 104, "W", 900, -1, 0 },
        { 600, 600, 101, "NE", 849, half, half }, { 600, -600, 101, "NW", 849, -half, half },
        { -700, 700, 102, "SE", 990, half, -half }, { -700, -700, 102, "SW", 990, -half, -half },
    }) do
        local north, east, id, direction, yards, x, y = unpack(case)
        w.nodes = {}
        w.node("Tower", north, east)
        facing = 0
        eq(find("flight").id, id)
        eq(M.route.detail.text, L.range:format(yards))
        points(x, y)
        facing = nil
        M.refresh()
        eq(M.route.detail.text, L.distance:format(direction, yards))
        facing = 0
    end

    -- Ticks read the position only. A new zone reads both maps once.
    w.nodes = {}
    w.node("Tower", 600, 0)
    find("flight")
    facing = nil
    s.moving = true
    s.fire("PLAYER_STARTED_MOVING")
    local reads = w.reads
    local function tick() M.events.handlers.OnUpdate(M.events, 0.2) end
    for i = 1, 5 do
        s.player[100] = { 0.5, 0.5-i/20 }
        tick()
        eq(M.route.detail.text, L.distance:format("N", 600-i*50))
    end
    eq(w.reads, reads)
    s.player[100] = { 0.7, 0.1 }
    tick()
    eq(M.route.detail.text, L.distance:format("NW", 361))
    eq(M.route.title.text, "Tower · North")
    -- In the target's zone the usual path takes over.
    s.zone, s.player = 101, { [101] = { 0.5, 0.95 } }
    tick()
    eq(M.route.detail.text, L.distance:format("N", 50))
    eq(w.reads, reads)
    s.zone, s.player = 103, { [103] = { 0.1, 0.1 } }
    tick()
    tick()
    eq(M.route.detail.text, L.distance:format("W", 922))
    eq(w.reads, reads+4)
    -- A refused position falls back for that moment only.
    s.player = {}
    tick()
    eq(M.route.detail.text, "North   ·   50.0, 90.0")
    s.player = { [103] = { 0.1, 0.1 } }
    tick()
    eq(M.route.detail.text, L.distance:format("W", 922))
    eq(w.reads, reads+4)
    -- Another world and a missing projection keep the text, without retries.
    for _, zone in ipairs({ 105, 106 }) do
        s.zone, s.player = zone, { [zone] = { 0.5, 0.5 } }
        tick()
        reads = w.reads
        tick()
        eq(w.reads, reads)
        eq(M.route.detail.text, "North   ·   50.0, 90.0")
        eq(M.route.arrow:IsShown(), false)
    end
    s.zone, s.player = 100, { [100] = { 0.5, 0.5 } }
    for _, broken in ipairs({ false, hidden, function() error("broken") end, function() return hidden end }) do
        g.C_Map.GetWorldPosFromMapPos = broken or nil
        s.fire("ZONE_CHANGED_NEW_AREA")
        eq(M.route.detail.text, "North   ·   50.0, 90.0")
    end
    g.C_Map.GetWorldPosFromMapPos = project
    s.fire("ZONE_CHANGED_NEW_AREA")
    eq(M.route.detail.text, L.distance:format("N", 600))

    -- The arrow keeps working in combat. Manual waypoints gain it as well.
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    s.player[100] = { 0.5, 0.4 }
    tick()
    eq(M.route.detail.text, L.distance:format("N", 500))
    s.combat, s.moving = false, false
    s.fire("PLAYER_REGEN_ENABLED")
    s.player[100] = { 0.5, 0.5 }
    map.id = 104
    map:Show()
    command("90 50")
    eq(M.destination.id, 104)
    eq(M.route.title.text, "West   ·   90.0, 50.0")
    eq(M.route.detail.text, L.distance:format("W", 900))
    command("list")
    eq(said("West   ·   90.0, 50.0"), true)
    -- A name of its own gets the zone until the player arrives there.
    command("90 50 Camp")
    eq(M.route.title.text, "Camp · West")
    eq(M.destination.name, "Camp")
    s.zone, s.player = 104, { [104] = { 0.5, 0.5 } }
    M.refresh()
    eq(M.route.title.text, "Camp")
    s.zone, s.player = 100, { [100] = { 0.5, 0.5 } }
    set("navigation", false)
    eq(M.destination, nil)
    eq(M.route:IsShown(), false)
    eq(#E.Diagnostics.List(), 0)
end
