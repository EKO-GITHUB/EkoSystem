-- Forever's Zul'Gurub is required by Explore Stranglethorn Vale even though
-- it has no map texture. All 26 visible discoveries can already be colored.
return function(newClient, eq, forever)
    local s = newClient()
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local map, _, canvas = dofile("tests/maps/map.lua")(s)
    map.BorderFrame = g.CreateFrame("Frame", nil, map)
    map.TitleCanvasSpacerFrame = g.CreateFrame("Frame", nil, map)
    for _, key in ipairs({ "NineSlice", "TitleContainer", "PortraitContainer" }) do
        map.BorderFrame[key] = g.CreateFrame("Frame", nil, map.BorderFrame)
    end
    local pin = g.CreateFrame("Frame", nil, canvas)
    function pin:GetMap() return map end
    function map:EnumeratePinsByTemplate() return next, { [pin] = true } end

    local artID = forever and 2160 or 41
    map.id = forever and 1434 or 37
    local art, known, secret = M.terrainIndex()[artID], {}, {}
    for _, region in ipairs(art) do
        if region[5] then known[#known+1] = { fileDataIDs = { region[5] } } end
    end
    g.issecretvalue = function(value) return value == secret end
    g.issecrettable = function() return false end
    g.Enum.UIMapType = { Zone = 3 }
    g.C_Map.GetMapArtID = function() return artID end
    g.C_Map.GetMapInfo = function() return { mapType = 3 } end
    g.C_Map.GetMapArtLayers = function()
        return { { layerWidth=art.width, layerHeight=art.height, tileWidth=256, tileHeight=256 } }
    end
    g.C_Map.GetAreaInfo = function(id) return id == 19 and "Zul'Gurub" or "Area " .. id end
    g.C_Map.GetWorldPosFromMapPos = function(id, p)
        assert(id == 1434)
        if p:GetXY() == 0 then return 0, g.CreateVector2D(-11168.75, 2220.83325) end
        return 0, g.CreateVector2D(-15422.916, -4160.4165)
    end
    g.C_MapExplorationInfo.GetExploredMapTextures = function() return known end
    local calls, done, criterion, asset = 0, false, 1222, 527
    g.GetAchievementNumCriteria = function(id)
        calls = calls+1
        assert(id == 781)
        return 27
    end
    g.GetAchievementCriteriaInfo = function(id, i)
        assert(id == 781)
        if i ~= 13 then return "Other", 43, true, nil, nil, nil, nil, 500, nil, 1200 end
        return "Zul'Gurub", 43, done, nil, nil, nil, nil, asset, nil, criterion
    end
    s.fire("PLAYER_LOGIN")
    E.Edit(M, "account", "terrain", true)
    map:Show()
    local view = M.view
    local eye = view.eye
    eye.handlers.OnEnter(eye)
    local tip = view.checklist
    if not forever then
        eq(tip.hint.text, M.L.fullyExplored)
        eq(calls, 0)
        eq(M.events.events.CRITERIA_UPDATE, nil)
        return
    end
    eq(#known, 26)
    eq(view.missing, 1)
    eq(#tip.rows, 27)
    eq(tip.rows[1].label.text, "Zul'Gurub")
    eq(tip.rows[1].check:IsShown(), false)
    eq(eye:IsEnabled(), true)
    eq(#pin.children, 0)
    eye.handlers.OnClick(eye)
    eq(tip.hint.text, M.L.unexploredCount:format(1))
    local entry = { id=1434, x=0.513, y=0.176 }
    eq(M.terrainName(entry, view.terrain), "Zul'Gurub")
    eq(M.terrainName({ id=1434, x=0.50, y=0.176 }, view.terrain), nil)
    local cell, dot, clock
    for _, t in ipairs(pin.children) do
        if t.color and t:IsShown() then cell = cell or t end
        if t.sublevel == 1 and t:IsShown() then dot = t end
        if t.handlers.OnUpdate then clock = t end
        assert(type(t.texture) ~= "number")
    end
    assert(cell and dot and clock)
    eq(cell.layer, "OVERLAY")
    eq(dot.layer, "OVERLAY")
    done, criterion = true, 123723 -- A tree node in place of the criterion ID.
    known[27] = { fileDataIDs={}, offsetX=483, offsetY=8, textureWidth=256, textureHeight=256 }
    s.fire("CRITERIA_UPDATE")
    eq(view.missing, 0)
    eq(tip.hint.text, M.L.fullyExplored)
    for _, row in ipairs(tip.rows) do eq(row.check:IsShown(), true) end
    eq(eye:IsEnabled(), false)
    eq(cell:IsShown(), false)
    eq(dot:IsShown(), false)
    eq(clock.handlers.OnUpdate, nil)
    known[27].fileDataIDs = { 0 }
    s.fire("MAP_EXPLORATION_UPDATED")
    eq(view.missing, 0)
    known[27].offsetX = secret
    s.fire("MAP_EXPLORATION_UPDATED")
    eq(view.missing, nil)
    known[27] = nil
    done, criterion, asset = false, 1222, nil
    g.C_Map.GetWorldPosFromMapPos = nil
    s.fire("MAP_EXPLORATION_UPDATED")
    eq(view.missing, 1)
    eq(M.terrainName(entry, view.terrain), "Zul'Gurub")
    eq(cell:IsShown(), true)
    local function unknown()
        s.fire("CRITERIA_UPDATE")
        eq(tip.hint.text, M.L.checkAchievement:format("Zul'Gurub"))
        eq(eye:IsEnabled(), false)
        eq(cell:IsShown(), false)
        eq(tip.rows[1].check:IsShown(), false)
    end
    done = secret
    unknown()
    done, criterion = false, secret
    unknown()
    criterion = 9999
    unknown()
    g.GetAchievementCriteriaInfo = function() error("unavailable") end
    unknown()
    g.GetAchievementNumCriteria = nil
    unknown()
    known[26] = nil
    s.fire("MAP_EXPLORATION_UPDATED")
    eq(view.missing, 1)
    eq(eye:IsEnabled(), true)
    map:Hide()
    eq(M.events.events.CRITERIA_UPDATE, nil)
    M:Disable()
    eq(next(M.events.events), nil)
    eq(#E.Diagnostics.List(), 0)
end
