-- Forever's client draws Pestilent Scar with the image of The Infectis Scar
-- and the other way round. Shade and preview the places, not the images.
return function(newClient, eq, forever)
    local s = newClient()
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local index = M.terrainIndex()
    for id, art in pairs(index) do
        local reveals = 0
        for _, row in ipairs(art) do if row.reveal then reveals = reveals+1 end end
        eq(reveals, forever and id == 2134 and 2 or 0)
    end
    if not forever then return end

    local map, _, canvas = dofile("tests/maps/map.lua")(s)
    map.BorderFrame = g.CreateFrame("Frame", nil, map)
    map.TitleCanvasSpacerFrame = g.CreateFrame("Frame", nil, map)
    for _, key in ipairs({ "NineSlice", "TitleContainer", "PortraitContainer" }) do
        map.BorderFrame[key] = g.CreateFrame("Frame", nil, map.BorderFrame)
    end
    local pin = g.CreateFrame("Frame", nil, canvas)
    local native = pin:CreateTexture(nil, "ARTWORK")
    native:SetTexture("native")
    function pin:GetMap() return map end
    function map:EnumeratePinsByTemplate() return next, { [pin] = true } end

    local infectis, pestilent = 2623, 2622
    -- The first file the client reports for each area, from WorldMapOverlay.
    local reported = { [infectis] = 7997962, [pestilent] = 7997969 }
    local image = { [infectis] = 7997969, [pestilent] = 7997962 }
    local names = { [infectis] = "The Infectis Scar", [pestilent] = "Pestilent Scar" }
    local credit = { [1092] = infectis, [1087] = pestilent }
    local artID, unexplored, credited = 2134, {}, false
    local art = index[artID]
    map.id = 1423
    g.issecretvalue = function() return false end
    g.issecrettable = function() return false end
    g.Enum.UIMapType = { Zone = 3 }
    g.C_Map.GetMapArtID = function() return artID end
    g.C_Map.GetMapInfo = function() return { mapType = 3 } end
    g.C_Map.GetMapArtLayers = function()
        return { { layerWidth=1002, layerHeight=668, tileWidth=256, tileHeight=256 } }
    end
    g.C_Map.GetAreaInfo = function(id) return names[id] or "Area " .. id end
    local function project(id, p)
        if id ~= 1423 then return end
        if p:GetXY() == 0 then return 0, g.CreateVector2D(3691.6669921875, -2256.25) end
        return 0, g.CreateVector2D(825, -6558.333984375)
    end
    g.C_Map.GetWorldPosFromMapPos = project
    g.C_MapExplorationInfo.GetExploredAreaIDsAtPosition = function() return {} end
    g.C_MapExplorationInfo.GetExploredMapTextures = function()
        local list = {}
        for _, row in ipairs(index[artID]) do
            local id = row.ids[1]
            if artID == 2134 and not unexplored[id] then
                list[#list+1] = { fileDataIDs = { reported[id] or row[5] } }
            end
        end
        return list
    end
    g.GetAchievementNumCriteria = function(id) return id == 771 and 22 or 0 end
    g.GetAchievementCriteriaInfo = function(_, i)
        local criterion = 1080+i
        return "", 43, credited or not unexplored[credit[criterion]], nil, nil, nil, nil, nil, nil, criterion
    end
    s.fire("PLAYER_LOGIN")
    E.Edit(M, "account", "coords", true)
    map:Show()
    local view = M.view
    local eye = view.eye
    local grid = M.cellMap(1423, art)

    -- The terrain is the evidence. Every image has to show its own area.
    local cells, inside = {}, {}
    for y, row in pairs(grid.rows) do
        for x, i in pairs(row) do
            local px, py = (x+0.5-grid.left)*grid.w, (y+0.5-grid.top)*grid.h
            local r = art[i]
            cells[i] = (cells[i] or 0)+1
            if px >= r[1] and px < r[1]+r[3] and py >= r[2] and py < r[2]+r[4] then
                inside[i] = (inside[i] or 0)+1
            end
        end
    end
    for i in ipairs(art) do eq((inside[i] or 0)/cells[i] > 0.6, true) end
    -- A gray cell takes its piece from the first tile of the image.
    for _, rect in ipairs(grid.rects) do
        local r = art[rect.i]
        if r.reveal then
            assert(rect.x >= r[1] and rect.x+rect.w <= r[1]+math.min(256, r[3]))
            assert(rect.y >= r[2] and rect.y+rect.h <= r[2]+math.min(256, r[4]))
        end
    end

    local function areaAt(x, y)
        local i = M.cellAt(grid, { x=x/1002, y=y/668 })
        return i and art[i].ids[1]
    end
    local function look()
        local seen = { cells={}, dots={}, tiles={}, count=0 }
        for _, t in ipairs(pin.children) do
            if t.handlers.OnUpdate then seen.clock = t end
            if t:IsShown() and t.layer and t ~= native then
                if t.sublevel == nil then
                    local id = areaAt(t.point[2]+t.width/2, -t.point[3]+t.height/2)
                    seen.cells[id or 0] = t
                    seen.count = seen.count+1
                elseif t.sublevel == 1 then seen.dots[#seen.dots+1] = t
                elseif type(t.texture) == "number" then seen.tiles[t.texture] = t end
            end
        end
        eq(native:IsShown(), true)
        eq(native.texture, "native")
        eq(native:GetAlpha(), 1)
        return seen
    end
    local function set(preview, inspect)
        E.Edit(M, "account", "terrain", preview)
        view.inspect = inspect
        M.updateTerrain()
        return look()
    end
    local function hover(x, y)
        map.x, map.y = x, y
        M.updateMapText()
        return view.info.value
    end
    local spot = { [infectis] = { 0.46, 0.572 }, [pestilent] = { 0.654, 0.525 } }
    for id, p in pairs(spot) do eq(areaAt(p[1]*1002, p[2]*668), id) end
    -- Off the highlight, the area's own artwork turns gray where it stands.
    local function grayPiece(cell, id)
        local file = image[id]
        local left, top = id == infectis and 331 or 534, id == infectis and 299 or 247
        eq(cell.texture, file)
        eq(cell.gray, true)
        eq(cell:GetAlpha(), 1)
        eq(cell.layer, "OVERLAY")
        local x, y = cell.point[2]-left, -cell.point[3]-top
        for i, at in ipairs({ x, x+cell.width, y, y+cell.height }) do
            eq(math.abs(cell.coords[i]-at/256) < 0.00001, true)
        end
    end
    local function only(seen, id)
        eq(seen.cells[id] ~= nil, true)
        for other in pairs(seen.cells) do eq(other, id) end
    end

    -- One visited, one missing: the client has colored the missing area with
    -- the wrong image and left the visited one blank.
    for missing, visited in pairs({ [infectis]=pestilent, [pestilent]=infectis }) do
        unexplored = { [missing]=true }
        for _, preview in ipairs({ false, true }) do
            local seen = set(preview, true)
            eq(view.missing, 1)
            only(seen, missing)
            eq(seen.cells[missing].layer, "OVERLAY")
            eq(seen.cells[missing].color[3] > seen.cells[missing].color[1], true)
            eq(seen.cells[missing].texture, nil)
            eq(seen.cells[missing].gray, false)
            eq(#seen.dots > 0, true)
            for _, dot in ipairs(seen.dots) do
                eq(dot.layer, "OVERLAY")
                local x = dot.point[4]
                eq(missing == infectis and x < 520 or missing == pestilent and x > 600, true)
            end
            seen.clock.handlers.OnUpdate(seen.clock, 1)
            eq(seen.cells[missing]:GetAlpha() < 0.5, true)
            eq(hover(unpack(spot[missing])), names[missing])
            eq(hover(unpack(spot[visited])), names[visited])
            local tile = seen.tiles[image[visited]]
            eq(tile ~= nil, preview)
            eq(seen.tiles[image[missing]], nil)
            if preview then
                -- The visited area keeps its normal colors and never blinks.
                eq(tile.gray, false)
                eq(tile:GetAlpha(), 1)
                eq(tile.vertex[1], 1)
                eq(tile.layer, "BACKGROUND")
                local x = missing == infectis and 534 or 331
                eq(tile.point[2], x)
            end

            seen = set(preview, false)
            eq(view.missing, 1)
            eq(seen.clock, nil)
            eq(#seen.dots, 0)
            eq(seen.count > 0, preview)
            eq(seen.tiles[image[visited]] ~= nil, preview)
            if preview then
                only(seen, missing)
                grayPiece(seen.cells[missing], missing)
            end
        end
        -- An earlier character's credit makes the same place amber.
        credited = true
        s.fire("CRITERIA_UPDATE")
        local seen = set(false, true)
        only(seen, missing)
        eq(seen.cells[missing].layer, "OVERLAY")
        eq(seen.cells[missing].color[1] > seen.cells[missing].color[3], true)
        eq(hover(unpack(spot[missing])), names[missing] .. "\n" .. M.L.alreadyCredited)
        credited = false
        -- The checklist names the place that still needs a visit.
        s.fire("CRITERIA_UPDATE")
        eye.handlers.OnEnter(eye)
        eq(view.checklist.rows[1].label.text, names[missing])
        eq(view.checklist.rows[1].check:IsShown(), false)
        eq(view.checklist.rows[2].check:IsShown(), true)
        eye.handlers.OnLeave(eye)
        -- Without world positions a small square marks the same place.
        g.C_Map.GetWorldPosFromMapPos = nil
        for _, inspect in ipairs({ true, false }) do
            seen = set(true, inspect)
            only(seen, missing)
            eq(seen.count, 1)
            eq(seen.cells[missing].layer, "OVERLAY")
            if inspect then eq(seen.cells[missing].texture, nil) else grayPiece(seen.cells[missing], missing) end
            eq(seen.tiles[image[missing]], nil)
            eq(seen.tiles[image[visited]].gray, false)
            if inspect then eq(hover(unpack(spot[missing])), names[missing]) end
        end
        g.C_Map.GetWorldPosFromMapPos = project
    end

    -- With neither visited the client shows no artwork at either place.
    unexplored = { [infectis]=true, [pestilent]=true }
    local seen = set(true, true)
    eq(view.missing, 2)
    for id in pairs(names) do
        eq(seen.cells[id].layer, "BACKGROUND")
        eq(seen.tiles[image[id]].gray, true)
        eq(seen.tiles[image[id]]:GetAlpha(), 0.55)
        eq(hover(unpack(spot[id])), names[id])
    end
    for _, dot in ipairs(seen.dots) do eq(dot.layer, "BACKGROUND") end
    seen = set(true, false)
    eq(seen.count, 0)
    eq(seen.tiles[image[infectis]].gray, true)
    eq(seen.tiles[image[pestilent]].gray, true)
    seen = set(false, true)
    eq(next(seen.tiles), nil)
    eq(seen.count > 0, true)
    seen = set(false, false)
    eq(seen.count, 0)
    eq(next(seen.tiles), nil)

    -- With both visited the client's two images cover both places.
    unexplored = {}
    for _, preview in ipairs({ true, false }) do
        for _, inspect in ipairs({ true, false }) do
            seen = set(preview, inspect)
            eq(view.missing, 0)
            eq(seen.count, 0)
            eq(#seen.dots, 0)
            eq(next(seen.tiles), nil)
        end
    end

    -- Visiting the area clears its shading. Closing the map drops the rest.
    unexplored = { [infectis]=true }
    seen = set(true, false)
    local cell, tile = seen.cells[infectis], seen.tiles[image[pestilent]]
    local pooled = #pin.children
    unexplored = {}
    s.fire("MAP_EXPLORATION_UPDATED")
    eq(cell:IsShown(), false)
    eq(cell.texture, nil)
    eq(tile.texture, nil)
    unexplored = { [infectis]=true }
    s.fire("MAP_EXPLORATION_UPDATED")
    eq(cell:IsShown(), true)
    map:Hide()
    eq(look().count, 0)
    eq(tile.texture, nil)
    map:Show()
    eq(cell:IsShown(), true)
    eq(#pin.children, pooled)
    -- A pooled tile turns gray again in the next zone.
    map.id, artID = 1429, 2153
    map:OnMapChanged()
    seen = look()
    eq(seen.count, 0)
    eq(tile:IsShown(), true)
    for _, t in pairs(seen.tiles) do
        eq(t.gray, true)
        eq(t:GetAlpha(), 0.55)
    end
    map.id, artID = 1423, 2134
    map:OnMapChanged()
    -- Refused artwork withdraws the whole preview instead of half of it.
    local load = cell.SetTexture
    cell.SetTexture = function(self, file) if file then return false end return load(self, file) end
    seen = set(true, false)
    eq(view.missing, nil)
    eq(seen.count, 0)
    eq(next(seen.tiles), nil)
    cell.SetTexture = load
    seen = set(true, true)
    eq(seen.cells[infectis].layer, "OVERLAY")
    M:Disable()
    seen = look()
    eq(seen.count, 0)
    eq(#seen.dots, 0)
    eq(next(seen.tiles), nil)
    eq(seen.clock, nil)
    eq(next(M.events.events), nil)
    eq(#E.Diagnostics.List(), 0)
end
