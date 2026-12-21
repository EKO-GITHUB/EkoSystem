-- A Legacy achievement can already have credit, omit a discovery or still
-- need it. The character's terrain should stay missing in all three cases.
return function(newClient, eq, forever)
    local s = newClient()
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local index = M.terrainIndex()
    local extras = { [1200]=1, [2031]=15, [2054]=1, [2126]=2, [2132]=1, [2134]=1, [2177]=1 }
    for id, art in pairs(index) do
        local count = 0
        for _, area in ipairs(art) do
            if area.optional then count = count+1 end
        end
        eq(count, forever and extras[id] or 0)
        if not forever then eq(art.legacy, nil) end
    end
    if not forever then return end
    local map, _, canvas = dofile("tests/maps/map.lua")(s)
    map.BorderFrame = g.CreateFrame("Frame", nil, map)
    map.TitleCanvasSpacerFrame = g.CreateFrame("Frame", nil, map)
    for _, key in ipairs({ "NineSlice", "TitleContainer", "PortraitContainer" }) do
        map.BorderFrame[key] = g.CreateFrame("Frame", nil, map.BorderFrame)
    end
    local pin = g.CreateFrame("Frame", nil, canvas)
    function pin:GetMap() return map end
    function map:EnumeratePinsByTemplate() return next, { [pin] = true } end
    map.id = 1435
    local artID, known, hidden = 2161, {}, {}
    local art = index[artID]
    local strand = art.criteria[1233]
    eq(art.legacy, 782)
    eq(strand, art.assets[551])
    eq(strand.ids[1], 300)
    for _, area in ipairs(art) do
        if area ~= strand then known[#known+1] = { fileDataIDs = { area[5] } } end
    end
    g.issecretvalue = function(value) return value == hidden end
    g.issecrettable = function() return false end
    g.Enum.UIMapType = { Zone = 3 }
    g.C_Map.GetMapArtID = function() return artID end
    g.C_Map.GetMapInfo = function() return { mapType = 3 } end
    g.C_Map.GetMapArtLayers = function()
        return { { layerWidth=art.width, layerHeight=art.height, tileWidth=256, tileHeight=256 } }
    end
    g.C_Map.GetAreaInfo = function(id) return id == 300 and "Strand" or "Area " .. id end
    g.C_MapExplorationInfo.GetExploredMapTextures = function() return known end
    g.C_MapExplorationInfo.GetExploredAreaIDsAtPosition = function() return {} end
    local reads, count, done, issue = 0, 10, false
    g.GetAchievementNumCriteria = function(id)
        eq(id, 782)
        reads = reads+1
        return count
    end
    g.GetAchievementCriteriaInfo = function(_, i)
        if i == 11 then return "Other name", 43, done, nil, nil, nil, nil, 551, nil, 123749 end
        if i == 10 then
            if issue == "error" then error("unavailable") end
            if issue == "duplicate" then i = 9 end
            if issue == "unknown" then return "", 43, false, nil, nil, nil, nil, 99999 end
            if issue == "restricted" then return "", 43, hidden, nil, nil, nil, nil, 550 end
        end
        return "", 43, true, nil, nil, nil, nil, nil, nil, 1233-i
    end
    s.fire("PLAYER_LOGIN")
    E.Edit(M, "account", "terrain", true)
    map:Show()
    local view = M.view
    local eye = view.eye
    eye.handlers.OnEnter(eye)
    local tip = view.checklist
    eq(view.missing, 1)
    eq(tip.hint.text, M.L.optionalHint)
    eq(tip.rows[1].label.text, M.L.optionalArea:format("Strand"))
    eq(tip.rows[1].check:IsShown(), false)
    local tile = pin.children[1]
    eq(tile.texture, strand[5])
    eq(tile.vertex[1], 1)
    eq(tile:GetAlpha(), 0.55)
    map.x, map.y = strand.cx/art.width, strand.cy/art.height
    eye.handlers.OnClick(eye)
    eq(tip.hint.text, M.L.optionalCount:format(1))
    eq(tile.vertex[1] > tile.vertex[3], true)
    eq(view.info.value, "Strand\n" .. M.L.mapOnly)
    local before = reads
    view.root.handlers.OnUpdate(view.root, 0.2)
    eq(reads, before)
    count = 11
    s.fire("CRITERIA_UPDATE")
    eq(tile.vertex[1] < tile.vertex[3], true)
    eq(view.info.value, "Strand")
    eq(tip.hint.text, M.L.unexploredCount:format(1))
    done = true
    s.fire("CRITERIA_UPDATE")
    eq(tile.vertex[1] > tile.vertex[3], true)
    eq(view.missing, 1)
    eq(view.info.value, "Strand\n" .. M.L.alreadyCredited)
    count = 10
    for _, reason in ipairs({ "duplicate", "unknown", "restricted", "error" }) do
        issue = reason
        s.fire("CRITERIA_UPDATE")
        eq(tile.vertex[1] < tile.vertex[3], true)
        eq(view.info.value, "Strand")
    end
    issue, count = nil, 0
    s.fire("CRITERIA_UPDATE")
    eq(tile.vertex[1] < tile.vertex[3], true)
    count = 10
    g.C_Map.GetWorldPosFromMapPos = function(_, p)
        if p:GetXY() == 0 then return 0, g.CreateVector2D(-9620.83, -2222.92) end
        return 0, g.CreateVector2D(-11150, -4516.67)
    end
    s.fire("MAP_EXPLORATION_UPDATED")
    local cell
    for _, t in ipairs(pin.children) do
        if t.color and t:IsShown() then cell = t break end
    end
    eq(cell.color[1] > cell.color[3], true)
    eq(tile.vertex[1], 1)
    eq(tile:GetAlpha(), 0.55)
    map.x, map.y = (cell.point[2]+cell.width/2)/art.width, (-cell.point[3]+cell.height/2)/art.height
    M.updateMapText()
    eq(view.info.value, "Strand\n" .. M.L.mapOnly)
    count, done = 11, false
    s.fire("CRITERIA_UPDATE")
    eq(cell.color[1] < cell.color[3], true)
    known[#known+1] = { fileDataIDs = { strand[5] } }
    s.fire("MAP_EXPLORATION_UPDATED")
    eq(view.missing, 0)
    eq(cell:IsShown(), false)
    eq(next(view.terrain.optional), nil)
    eq(tip.hint.text, M.L.fullyExplored)
    map.id, artID, art, known = 2521, 2031, index[2031], {}
    g.C_Map.GetWorldPosFromMapPos = nil
    map:OnMapChanged()
    eq(M.events.events.CRITERIA_UPDATE, nil)
    eq(view.missing, 15)
    eq(tile.vertex[1] > tile.vertex[3], true)
    map:Hide()
    eq(tile:IsShown(), false)
    M:Disable()
    eq(next(M.events.events), nil)
    eq(#E.Diagnostics.List(), 0)
end
