local setup = dofile("tests/maps/map.lua")
-- Zone and city maps in Forever 1.60.1.71619. See docs/research/map-zones.md.
local known = { [2482] = true, [2521] = true, [2548] = true }
for id = 1411, 1458 do known[id] = id ~= 1414 and id ~= 1415 or nil end
local expected = {
    [1429] = "1-10", [1426] = "1-12", [1413] = "10-25", [1431] = "19-30", [1416] = "30-39", [1434] = "30-44",
    [1427] = "43-48", [1445] = "36-43", [1444] = "41-49", [1425] = "41-49", [1422] = "50-57", [1447] = "45-55",
    [1452] = "55-60", [2521] = "1-12", [2548] = "36-44", [2482] = "55-60", [1430] = "50-60",
}
-- No published fishing value.
local unlisted = { [1418] = true, [1419] = true, [1427] = true, [2482] = true, [2521] = true, [2548] = true }
local skills = { [1] = { [25] = 6, [75] = 11 }, [55] = { [150] = 6 }, [130] = { [225] = 7 },
    [205] = { [300] = 8 }, [330] = { [425] = 5 } }

return function(newClient, eq, forever)
    local s = newClient()
    local map = setup(s)
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local L, W = M.L, E.Widgets
    if not forever then
        eq(M.zones, nil)
        return
    end

    local count = 0
    for id, row in pairs(M.zones) do
        count = count+1
        eq(known[id], true)
        local low, high, start, sure = row[1], row[2], row[3], row[4]
        -- Cities and Moonglade have no level of their own.
        eq(low == nil, id == 1450 or id >= 1453 and id <= 1458)
        eq(high == nil, low == nil)
        if low then eq(low >= 1 and low <= high and high <= 60 and low % 1 == 0 and high % 1 == 0, true) end
        if expected[id] then eq(low .. "-" .. high, expected[id]) end
        eq(start == nil, unlisted[id] == true)
        eq(sure == nil, start == nil)
        if start then skills[start][sure] = skills[start][sure]-1 end
        eq(low ~= nil or start ~= nil, true)
        eq(#row <= 4, true)
    end
    eq(count, 49)
    for id in pairs(known) do eq(type(M.zones[id]), "table") end
    for _, tiers in pairs(skills) do
        for _, left in pairs(tiers) do eq(left, 0) end
    end

    local secret, restricted = {}, { r = 1, g = 1, b = 1 }
    g.issecretvalue = function(value) return value == secret end
    g.issecrettable = function(value) return value == restricted end
    local colors = {
        impossible = { r = 1, g = 0.1, b = 0.1 }, verydifficult = { r = 1, g = 0.5, b = 0.25 },
        difficult = { r = 1, g = 0.82, b = 0 }, standard = { r = 0.25, g = 0.75, b = 0.25 },
        trivial = { r = 0.5, g = 0.5, b = 0.5 },
    }
    -- A lookup through a value the client withholds would show up as a result.
    secret.difficult, restricted.difficult = colors.difficult, colors.difficult
    -- Blizzard's rule, without the lookup of the trivial range.
    local level, asked = 25, nil
    local function difficulty(target)
        asked = target
        local diff = target-level
        local key = diff >= 5 and "impossible" or diff >= 3 and "verydifficult" or diff >= -4 and "difficult"
            or diff >= -8 and "standard" or "trivial"
        return colors[key], colors[key]
    end
    local function player() return level end
    local function native() return 0, 0, 0, 0 end
    g.UnitLevel, g.GetQuestDifficultyColor, g.QuestDifficultyColors = player, difficulty, colors
    g.C_Map.GetMapLevels = native
    s.fire("PLAYER_LOGIN")
    E.Edit(M, "account", "explore", true)
    map.id, map.x, map.y = 1415, 0.5, 0.5
    map:Show()
    local v = M.view
    local function hover(id)
        s.hovered = id
        v.root.handlers.OnUpdate(v.root, 0.2)
        return v.info:IsShown() and v.info.label.text
    end
    local fishing = "\nFishing: 55 to start, 150 to catch every fish"
    local function colored(hex) return "Forest · Level |cff" .. hex .. "19–30|r" .. fishing end
    local plain = "Forest · Level 19–30" .. fishing

    -- Below, inside and above the range, with the level each color asks for.
    for _, case in ipairs({ { 14, "ff1a1a", 19 }, { 16, "ff8040", 19 }, { 18, "ffd100", 19 }, { 19, "ffd100" },
        { 25, "ffd100" }, { 30, "ffd100" }, { 31, "ffd100", 28 }, { 36, "40bf40", 28 }, { 60, "808080", 28 } }) do
        level, asked = case[1], nil
        eq(hover(1431), colored(case[2]))
        eq(asked, case[3])
    end
    local function fail() error("unavailable") end
    -- The numbers stay readable without a usable level or color.
    for _, value in ipairs({ secret, 0, -1, 1.5, "25", false }) do
        level = value
        eq(hover(1431), plain)
    end
    level = 25
    for _, fn in ipairs({ fail, false, secret }) do
        g.UnitLevel = fn or nil
        eq(hover(1431), plain)
    end
    g.UnitLevel = player
    local broken = { secret, restricted, "red", {}, { r = 1, g = 1 }, { r = 2, g = 0, b = 0 }, { r = -1, g = 0, b = 0 },
        { r = secret, g = 0, b = 0 }, { r = 0/0, g = 0, b = 0 }, false }
    for _, value in ipairs(broken) do
        g.QuestDifficultyColors = { difficult = value or nil }
        eq(hover(1431), plain)
        for _, other in ipairs({ 10, 50 }) do
            level = other
            g.GetQuestDifficultyColor = function() return value or nil end
            eq(hover(1431), plain)
        end
        level = 25
    end
    for _, value in ipairs({ secret, restricted, false }) do
        g.QuestDifficultyColors = value or nil
        eq(hover(1431), plain)
    end
    level = 50
    for _, fn in ipairs({ fail, false, secret }) do
        g.GetQuestDifficultyColor = fn or nil
        eq(hover(1431), plain)
    end
    level, g.GetQuestDifficultyColor, g.QuestDifficultyColors = 25, difficulty, colors

    -- A real range from the client wins. Its own label shows it.
    local lookups
    g.C_Map.GetMapLevels = function(id)
        lookups = id
        return 20, 32, 0, 0
    end
    eq(hover(1431), "Forest" .. fishing)
    eq(lookups, 1431)
    eq(hover(1418), "Forest")
    for _, answer in ipairs({ { 0, 0 }, { 20, 0 }, { 0, 32 }, { secret, 32 }, { 20, secret }, { "20", "32" }, {} }) do
        g.C_Map.GetMapLevels = function() return unpack(answer, 1, 2) end
        eq(hover(1431), colored("ffd100"))
    end
    for _, fn in ipairs({ fail, false, secret }) do
        g.C_Map.GetMapLevels = fn or nil
        eq(hover(1431), colored("ffd100"))
    end
    g.C_Map.GetMapLevels = native

    -- Without a usable map ID the zone keeps its plain name.
    local lookup = g.C_Map.GetMapInfoAtPosition
    M.zones[secret] = M.zones[1431]
    for _, id in ipairs({ secret, "1431", -1, 0.5, false }) do
        g.C_Map.GetMapInfoAtPosition = function() return { mapID = id or nil, name = "Forest" } end
        eq(hover(), "Forest")
    end
    for _, value in ipairs({ secret, restricted, { mapID = 1431 }, { mapID = 1431, name = secret }, false }) do
        g.C_Map.GetMapInfoAtPosition = function() return value or nil end
        eq(hover(), false)
    end
    g.C_Map.GetMapInfoAtPosition, M.zones[secret] = lookup, nil

    -- The displayed zone's own name gets the same details.
    map.id = 1431
    map:OnMapChanged()
    eq(hover(nil), colored("ffd100"))
    -- Explored areas, markers and pins keep their own text.
    g.C_MapExplorationInfo.GetExploredAreaIDsAtPosition = function() return { 81 } end
    eq(hover(nil), "Explored · North")
    g.C_MapExplorationInfo.GetExploredAreaIDsAtPosition = nil
    E.Edit(M, "account", "places", { { id = 1431, x = 0.5, y = 0.5, name = "Mine" } })
    E.Edit(M, "account", "pins", true)
    eq(hover(nil), W.GlyphText("EkoMaps") .. " · Mine")
    E.Edit(M, "account", "pins", false)
    s.player[1431] = { 0.1, 0.2 }
    E.Edit(M, "account", "coords", true)
    eq(hover(nil), "You 10.0, 20.0    Cursor 50.0, 50.0\n" .. colored("ffd100"))
    -- Exploration guide owns the zone text. Coordinates alone show none.
    E.Edit(M, "account", "explore", false)
    eq(hover(nil), "You 10.0, 20.0    Cursor 50.0, 50.0")
    E.Edit(M, "account", "explore", true)
    E.Edit(M, "account", "coords", false)

    -- Combat changes nothing, whether the map was open or opens during it.
    s.fire("PLAYER_REGEN_DISABLED")
    s.combat = true
    eq(hover(1429), "Forest · Level |cff8080801–10|r\nFishing: 1 to start, 25 to catch every fish")
    map:Hide()
    map:Show()
    level = 60
    eq(hover(1431), colored("808080"))
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(hover(1431), colored("808080"))
    E.Edit(M, "account", "explore", false)
    eq(v.info:IsShown(), false)
    eq(v.root.handlers.OnUpdate, nil)
    eq(#E.Diagnostics.List(), 0)
end
