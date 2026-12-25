-- The eye works independently of the exploration guide and coordinates.
return function(newClient, eq, forever)
    local s = newClient()
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local map, _, canvas = dofile("tests/maps/map.lua")(s)
    map.BorderFrame = g.CreateFrame("Frame", nil, map)
    for _, key in ipairs({ "NineSlice", "TitleContainer", "PortraitContainer" }) do
        map.BorderFrame[key] = g.CreateFrame("Frame", nil, map.BorderFrame)
    end
    map.TitleCanvasSpacerFrame = g.CreateFrame("Frame", nil, map)
    local pin = g.CreateFrame("Frame", nil, canvas)
    function pin:GetMap() return map end
    function map:EnumeratePinsByTemplate() return next, { [pin] = true } end

    map.id = forever and 1429 or 37
    local original = forever and 2153 or 41
    local index = M.terrainIndex()
    local artID, art = original, index[original]
    local known, hidden = {}, {}
    g.issecretvalue = function(value) return value == hidden end
    g.issecrettable = function() return false end
    g.Enum.UIMapType = { Zone = 3 }
    g.C_Map.GetMapArtID = function(id) assert(id == map.id) return artID end
    g.C_Map.GetMapInfo = function() return { mapType = 3 } end
    g.C_Map.GetMapArtLayers = function()
        return { { layerWidth=art.width, layerHeight=art.height, tileWidth=256, tileHeight=256 } }
    end
    local long = "Verwunschene Schlucht · Лес · 숲 · 叢林"
    g.C_Map.GetAreaInfo = function(id)
        if id == 1519 then return long end
        if id == 120 then return hidden end
        if id == 60 then return "West" end
        if id == 81 then return "Native" end
        return "Area " .. id
    end
    g.C_MapExplorationInfo.GetExploredMapTextures = function() return known end
    if forever then
        g.GetAchievementNumCriteria = function(id) return id == 776 and #art or 0 end
        g.GetAchievementCriteriaInfo = function(_, i)
            return long, 43, known[i] ~= nil, nil, nil, nil, nil, 120+i
        end
    end
    s.fire("PLAYER_LOGIN")
    E.Edit(M, "account", "opacity", 90)
    map:Show()
    local view = M.view
    local eye = view.eye
    eq(eye:IsVisible(), true)
    eq(eye:IsEnabled(), true)
    eq(eye.motionWhileDisabled, true)
    eq(view.checklist, nil)
    eye.handlers.OnEnter(eye)
    local tip = view.checklist
    eq(tip:IsVisible(), true)
    eq(tip:IsMouseEnabled(), false)
    eq(tip.title.text, M.L.highlight)
    eq(tip.hint.text, M.L.highlightHint)
    eq(#tip.rows, #art)
    eq(#pin.children, 0)
    eq(view.root.handlers.OnUpdate, nil)
    eq(eye.selected, false)
    local function rowFor(name)
        for _, row in ipairs(tip.rows) do
            if row.label:IsVisible() and row.label.text == name then return row end
        end
        error("Missing " .. name)
    end
    eq(rowFor(long).check:IsShown(), false)
    eq(rowFor("West").label:GetAlpha(), 1)
    known[1] = { fileDataIDs = { art[1][5] } }
    s.fire("MAP_EXPLORATION_UPDATED")
    local done = rowFor(long)
    eq(done.check:IsVisible(), true)
    eq(done.check:GetAlpha(), 1)
    eq(done.check.vertex[2] > math.max(done.check.vertex[1], done.check.vertex[3]), true)
    eq(done.label:GetAlpha() < 1, true)
    eq(rowFor("West").check:IsShown(), false)
    eq(#pin.children, 0)
    eye.handlers.OnClick(eye)
    eq(tip.hint.text, M.L.unexploredCount:format(#art-1))
    eye.handlers.OnLeave(eye)
    eq(tip:IsShown(), false)
    local function hover(x, y)
        map.x, map.y = x, y
        view.root.handlers.OnUpdate(view.root, 0.2)
        return view.info.value
    end
    eq(hover(art[2].cx/art.width, art[2].cy/art.height), "West")
    eq(hover(art[1].cx/art.width, art[1].cy/art.height), long)
    g.C_MapExplorationInfo.GetExploredAreaIDsAtPosition = function() return { hidden, 81 } end
    eq(hover(0.5, 0.5), M.L.explored:format("Native"))
    g.C_MapExplorationInfo.GetExploredAreaIDsAtPosition = function() return hidden end
    eq(hover(1, 1), nil)
    eq(hover(hidden, 0.25), nil)

    -- Elwynn's actual world bounds on continent 0. Two points within one
    -- texture rectangle need not belong to the same discovery area.
    local calls = 0
    g.C_Map.GetWorldPosFromMapPos = function(id, p)
        assert(id == map.id)
        calls = calls+1
        local x, y = p:GetXY()
        assert(x == y)
        if x == 0 then return 0, g.CreateVector2D(-7939.58, 1535.42) end
        assert(x == 1)
        return 0, g.CreateVector2D(-10254.2, -1935.42)
    end
    s.fire("MAP_EXPLORATION_UPDATED")
    local grid = assert(view.terrain.grid)
    for i in ipairs(art) do eq(grid.covered[i], true) end
    eq(hover(0.23, 0.624), "West")
    eq(hover(0.308, 0.091), long)
    eq(hover(0.475, 0.43), "Area 9")
    eq(hover(0.42, 0.52), nil)
    eq(calls, 2)
    local clock, cell, dot, fills = nil, nil, nil, 0
    for _, t in ipairs(pin.children) do
        if t.handlers.OnUpdate then clock = t end
        if t:IsShown() and t.sublevel == 1 then dot = t end
        if t:IsShown() and t.color then
            fills = fills+1
            local point = { x=(t.point[2]+t.width/2)/art.width, y=(-t.point[3]+t.height/2)/art.height }
            local i = assert(M.cellAt(grid, point))
            assert(i ~= 1)
            cell = t
        end
    end
    eq(fills > 0 and fills < #grid.rects, true)
    clock.handlers.OnUpdate(clock, 1)
    eq(cell:GetAlpha() < 0.5, true)
    eq(dot:GetAlpha(), 1)
    canvas:SetSize(1250, 800)
    eq(calls, 2)
    eq(cell:GetAlpha() < 0.5, true)
    local count = #pin.children
    map:Hide()
    eq(cell:IsShown(), false)
    eq(dot:IsShown(), false)
    eq(clock.handlers.OnUpdate, nil)
    map:Show()
    eq(#pin.children, count)
    eq(view.terrain.grid, grid)
    eq(hover(0.23, 0.624), "West")
    E.Edit(M, "account", "terrain", true)
    eq(view.terrain.grid, grid)
    clock.handlers.OnUpdate(clock, 1)
    eq(cell:GetAlpha() < 0.5, true)
    for _, t in ipairs(pin.children) do
        if type(t.texture) == "number" then eq(t:GetAlpha(), 0.55) end
    end
    E.Edit(M, "account", "terrain", false)
    eq(hover(0.42, 0.52), nil)
    -- With the guide on as well, the zone fills the gaps between those names.
    E.Edit(M, "account", "explore", true)
    eq(hover(0.23, 0.624), "West")
    local zone = "Forest"
    if forever then
        zone = M.L.zoneLevel:format(zone, "1–10") .. "\n" .. M.L.zoneFishing:format(1, 25)
    end
    eq(hover(0.42, 0.52), zone)
    E.Edit(M, "account", "explore", false)
    eq(hover(0.42, 0.52), nil)
    -- Simulate a phase with no cells for the second discovery. Only its
    -- image should fall back. The other names still follow terrain cells.
    local originalCells = M.terrainCells
    g.C_Map.GetWorldPosFromMapPos = function(id, p)
        if p:GetXY() == 0 then return 42, g.CreateVector2D(-7939.58, 1535.42) end
        return 42, g.CreateVector2D(-10254.2, -1935.42)
    end
    M.terrainCells = function(world)
        assert(world == 42)
        local cells = {}
        for id, runs in pairs(originalCells(0)) do
            if id ~= 60 and id ~= 120 then cells[id] = runs end
        end
        return cells
    end
    s.fire("MAP_EXPLORATION_UPDATED")
    eq(view.terrain.grid.covered[2], nil)
    eq(view.terrain.grid.covered[5], true)
    eq(hover(0.23, 0.624), "West")
    eq(hover(0.475, 0.43), "Area 9")
    eq(hover(0.42, 0.52), nil)
    M.terrainCells = originalCells
    g.C_Map.GetWorldPosFromMapPos = function() return 0, hidden end
    s.fire("MAP_EXPLORATION_UPDATED")
    eq(cell:IsShown(), false)
    eq(view.terrain.grid, nil)
    eq(hover(art[2].cx/art.width, art[2].cy/art.height), "West")
    eye.handlers.OnClick(eye)
    eq(view.info:IsVisible(), false)
    eq(view.root.handlers.OnUpdate, nil)
    eye.handlers.OnEnter(eye)
    g.UIParent:SetSize(1280, 720)
    E.Widgets.ApplyFont(nil, 20)
    artID = forever and 2160 or 338
    art = index[artID]
    map:OnMapChanged()
    eq(tip:IsVisible(), true)
    eq(#tip.rows, #art)
    eq(tip.rows[#art].label.point[2] > tip.rows[1].label.point[2], true)
    eq(tip:GetHeight()*tip:GetScale() <= 688, true)
    eq(tip:GetWidth()*tip:GetScale() <= 1248, true)
    for _, row in ipairs(tip.rows) do
        eq(row.label:GetAlpha(), 1)
        eq(row.check:IsShown(), false)
        eq(row.label:GetWidth() >= row.label:GetUnboundedStringWidth(), true)
    end
    artID = -1
    map:OnMapChanged()
    eq(eye:IsEnabled(), false)
    eq(eye:GetAlpha(), E.Widgets.theme.disabledAlpha)
    eq(tip.hint.text, M.L.highlightUnavailable)
    eye.handlers.OnClick(eye)
    eq(view.inspect, false)
    eq(tip.rows[1].label:IsShown(), false)
    eq(tip.rule:IsShown(), false)
    artID, art = original, index[original]
    known = {}
    for i, area in ipairs(art) do known[i] = { fileDataIDs={ area[5] } } end
    map:OnMapChanged()
    eq(tip.rows[#art+1].label:IsShown(), false)
    for i = 1, #art do eq(tip.rows[i].check:IsShown(), true) end
    eq(eye:IsEnabled(), false)
    eq(tip.hint.text, M.L.fullyExplored)
    eye.handlers.OnClick(eye)
    eq(view.inspect, false)
    map:Hide()
    eq(tip:IsShown(), false)
    eq(view.root.handlers.OnUpdate, nil)
    map:Show()
    eq(tip:IsShown(), false)
    -- Discoveries can change without hovering, even when both layers are off.
    known = {}
    s.fire("MAP_EXPLORATION_UPDATED")
    eq(eye:IsEnabled(), true)
    eq(eye.selected, false)
    eq(view.root.handlers.OnUpdate, nil)
    pin.forbidden = true
    s.fire("MAP_EXPLORATION_UPDATED")
    eq(eye:IsEnabled(), false)
    pin.forbidden = false
    eye.handlers.OnEnter(eye)
    eq(tip.hint.text, M.L.highlightUnavailable)
    known = hidden
    s.fire("MAP_EXPLORATION_UPDATED")
    eq(eye:IsEnabled(), false)
    eq(tip.hint.text, M.L.highlightUnavailable)
    eq(tip.rows[1].label:IsShown(), false)
    eq(view.root.handlers.OnUpdate, nil)
    M:Disable()
    eq(tip:IsShown(), false)
    eq(#E.Diagnostics.List(), 0)
end
