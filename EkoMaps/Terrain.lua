local _, M = ...
local W, L = EkoSystem.Widgets, M.L
local owner, used, tiles = nil, 0, {}
local clock, phase, elapsed, rendering
local blinking = {}
local function pool(foreground)
    return { foreground=foreground, dots={}, cells={}, visibleDots=0, visibleCells=0 }
end
local background, overlay = pool(false), pool(true)

local function clear(layer)
    for i = 1, layer.visibleDots do layer.dots[i]() end
    for i = 1, layer.visibleCells do W.SetMapCell(layer.cells[i]) end
    layer.visibleDots, layer.visibleCells = 0, 0
end

-- A single permanent pin is scaled, clipped and faded by the native canvas.
-- Only pool our own textures. Dropping the asset releases high-resolution art.
function M.ClearTerrain()
    if clock then clock:SetScript("OnUpdate", nil) end
    clear(background)
    clear(overlay)
    for i = 1, #blinking do blinking[i] = nil end
    for i = 1, used do W.SetMapTile(tiles[i]) end
    used = 0
end

local function updateEye(view)
    if view.terrain and (view.terrain.art.objectives or view.terrain.art.legacy) then
        EkoSystem.Listen(M.events, "CRITERIA_UPDATE")
    else
        M.events:UnregisterEvent("CRITERIA_UPDATE")
    end
    local enabled = view.missing ~= nil and view.missing > 0
    view.eye:SetState(enabled and view.inspect, enabled)
    if view.checklist and view.checklist:IsShown() then
        if view.eye:IsVisible() then view.describeEye(view.eye) else view.checklist:Hide() end
    end
    M.updateMapText()
end

-- A block can be reported synchronously in the middle of drawing. Let the
-- renderer release the partially drawn set as soon as the call returns.
function M.stopTerrain()
    if M.stopped("Terrain") then return end
    M.block("Terrain")
    if not rendering then M.ClearTerrain() end
    local view = M.view
    if view then
        view.terrain, view.missing = nil, nil
        updateEye(view)
    end
end

-- Pulse the shading alone. No map reads, layout or texture loads on a tick.
local blink = EkoSystem.Diagnostics.Guard(M, "terrain", "OnUpdate", function(_, dt)
    elapsed = elapsed + dt
    if elapsed < 1/30 then return end
    phase, elapsed = (phase+elapsed)%2, 0
    local alpha = 0.65 + 0.35*math.cos(math.pi*phase)
    for i = 1, #blinking do
        blinking[i]:SetAlpha(alpha)
        if M.stopped("Terrain") then return end
    end
end, M.stopTerrain)

-- The client exposes rectangular texture extents, not region outlines.
-- Clip the perpendicular bisector to their overlap and to points no closer
-- to any third center. Include discovered areas so other edges never shift.
local function divider(art, a, b)
    local left, top = math.max(a[1], b[1]), math.max(a[2], b[2])
    local right, bottom = math.min(a[1]+a[3], b[1]+b[3]), math.min(a[2]+a[4], b[2]+b[4])
    if left >= right or top >= bottom then return end
    local x, y = (a.cx+b.cx)/2, (a.cy+b.cy)/2
    local dx, dy = a.cy-b.cy, b.cx-a.cx
    local length = math.sqrt(dx*dx+dy*dy)
    dx, dy = dx/length, dy/length
    local low, high = -math.huge, math.huge
    -- Intersect the distance along the line with rate*t <= limit.
    local function clip(rate, limit)
        if rate > 0 then high = math.min(high, limit/rate)
        elseif rate < 0 then low = math.max(low, limit/rate)
        elseif limit < 0 then return false end
        return low < high
    end
    if not (clip(-dx, x-left) and clip(dx, right-x) and clip(-dy, y-top) and clip(dy, bottom-y)) then return end
    for _, c in ipairs(art) do
        if c ~= a and c ~= b then
            local u, v = c.cx-x, c.cy-y
            if not clip(2*(dx*u+dy*v), u*u+v*v-length*length/4) then return end
        end
    end
    return { x = x+low*dx, y = y+low*dy, dx = dx, dy = dy, length = high-low, a = a, b = b }
end

local last, edges, shades
local function layout(art, grid)
    if last == (grid or art) then return end
    edges, shades = {}, {}
    for i, area in ipairs(art) do
        local taken = {}
        for j = 1, i-1 do
            if grid and grid.neighbors[i][j] then
                taken[shades[j]] = true
            elseif not grid or not grid.covered[i] and not grid.covered[j] then
                local edge = divider(art, area, art[j])
                if edge then
                    edges[#edges+1] = edge
                    taken[shades[j]] = true
                end
            end
        end
        local shade = 1
        while taken[shade] do shade = shade+1 end
        shades[i] = shade
    end
    last = grid or art
end

-- The client can already show artwork at a place that still needs a visit.
-- That happens at achievement objectives and where it crosses two images.
local function buried(data, area)
    return data.known[area] == false and (area.criterion or data.textures[area[5]])
end

local function borders(data, grid)
    local art, known = data.art, data.known
    local scale = art.width/1002
    local function place(x, y, layer)
        local index = layer.visibleDots+1
        local dot = layer.dots[index] or W.MapDot(owner, layer.foreground)
        if not dot or M.stopped("Terrain") then return false end
        layer.visibleDots, layer.dots[index] = index, dot
        dot(x, y, scale)
        return true
    end
    if grid then
        for _, point in ipairs(grid.dots) do
            local a, b = art[point[1]], art[point[2]]
            if known[a] == false or known[b] == false then
                local above = buried(data, a) or b and buried(data, b)
                if not place(point[3], point[4], above and overlay or background) then return false end
            end
        end
    end
    for _, edge in ipairs(edges) do
        if known[edge.a] == false and known[edge.b] == false then
            local count = math.floor(edge.length/(11*scale))
            for i = 1, count do
                local offset = edge.length*(i-0.5)/count
                if not place(edge.x+offset*edge.dx, edge.y+offset*edge.dy, background) then return false end
            end
        end
    end
    return true
end

local function plain(value)
    if M.table(value) then return value end
end

-- A tileless discovery can appear as an empty texture group on the map.
-- Only accept that exception for the exact reviewed overlay.
local function tileless(area, files, empty)
    if not empty or M.secret(area.offsetX) or M.secret(area.offsetY)
        or M.secret(area.textureWidth) or M.secret(area.textureHeight) then return false end
    for _, rect in ipairs(empty) do
        if area.offsetX == rect[1] and area.offsetY == rect[2]
            and area.textureWidth == rect[3] and area.textureHeight == rect[4] then
            for _, file in ipairs(files) do
                if M.secret(file) or file ~= 0 then return false end
            end
            return true
        end
    end
    return false
end

local function knownTextures(id, empty)
    local explored = C_MapExplorationInfo.GetExploredMapTextures(id)
    if issecretvalue(explored) then return end
    if explored == nil then return {} end -- Map with no discoveries.
    if not plain(explored) then return end
    local known = {}
    for _, area in ipairs(explored) do
        if not plain(area) then return end
        local files = plain(area.fileDataIDs)
        if not files then return end
        local first = files[1]
        if M.id(first) then
            known[first] = true
        elseif not tileless(area, files, empty) then return end
    end
    return known
end

-- Forever maps every Legacy criterion to its current discovery. Retail
-- keeps its smaller set of exceptional objectives with shared or absent art.
local function objective(art, criterion, kind, asset)
    if art.legacy then
        local row = art.criteria[criterion]
        local byAsset = kind == 43 and art.assets[asset]
        if row and byAsset and row ~= byAsset then return end
        return row or byAsset
    end
    for _, area in ipairs(art.objectives) do
        if criterion == area.criterion or kind == 43 and asset == area.asset then return area end
    end
end

-- The live list can omit a criterion present in the exported tree. Only
-- infer omissions after matching the entire list, without relying on order
-- or translated text. Keep explicit objectives independent of texture state.
local function objectives(data)
    local art = data.art
    local achievement = art.legacy or art.objectives and art.objectives[1].achievement
    if not achievement then return end
    local count = M.read(GetAchievementNumCriteria, achievement)
    if not M.id(count) or count > 100 or M.secret(GetAchievementCriteriaInfo)
        or type(GetAchievementCriteriaInfo) ~= "function" then return end
    local progress, complete = {}, true
    for i = 1, count do
        local ok, name, kind, done, _, _, _, _, asset, _, criterion =
            pcall(GetAchievementCriteriaInfo, achievement, i)
        if not ok or M.secret(criterion) or M.secret(kind) or M.secret(asset) then return end
        local area = objective(art, criterion, kind, asset)
        if not area or M.secret(done) or type(done) ~= "boolean" then
            complete = false
        else
            if progress[area] ~= nil or kind ~= 43 then complete = false end
            progress[area] = done
            if area.criterion then
                data.known[area] = done
                data.names[area] = M.cleanName(name)
            end
        end
    end
    if art.legacy and complete then return progress end
end

local function draw(region, shade, optional, natural)
    local width, height, index = region[3], region[4], 5
    for y = 0, height-1, 256 do
        for x = 0, width-1, 256 do
            local tile = tiles[used+1] or W.MapTile(owner)
            used = used+1
            tiles[used] = tile
            if M.stopped("Terrain") or not W.SetMapTile(tile, region[index], region[1]+x, region[2]+y,
                math.min(256, width-x), math.min(256, height-y), shade, optional, natural) then return false end
            if shade then blinking[#blinking+1] = tile end
            index = index + 1
        end
    end
    return true
end

-- Reading the checklist must work without enabling the preview or drawing tiles.
local function snapshot(map)
    if M.stopped("Terrain") or not M.available(map) or not issecretvalue or not issecrettable or not C_MapExplorationInfo
        or not C_MapExplorationInfo.GetExploredMapTextures then return end
    local id = map:GetMapID()
    if not M.id(id) then return end
    local artID = C_Map.GetMapArtID(id)
    if not M.id(artID) then return end
    local art = M.terrainIndex()[artID]
    if not art then return end
    local info = plain(C_Map.GetMapInfo(id))
    if not info or issecretvalue(info.mapType) or info.mapType ~= Enum.UIMapType.Zone then return end
    local layers = plain(C_Map.GetMapArtLayers(id))
    if not layers or #layers ~= 1 then return end
    local layer = plain(layers[1])
    if not layer or issecretvalue(layer.layerWidth) or issecretvalue(layer.layerHeight)
        or issecretvalue(layer.tileWidth) or issecretvalue(layer.tileHeight)
        or layer.layerWidth ~= art.width or layer.layerHeight ~= art.height
        or layer.tileWidth ~= 256 or layer.tileHeight ~= 256 then return end
    local textures = knownTextures(id, art.emptyOverlays)
    if not textures then return end
    local data = { id = id, art = art, known = {}, names = {}, textures = textures, optional = {} }
    local progress = objectives(data)
    for _, region in ipairs(art) do
        -- An account achievement can precede this character's discovery.
        -- A shared image needs both checks, except for unrelated preview art.
        if not region.criterion then data.known[region] = textures[region.reveal or region[5]] == true
        elseif region[5] and not region.previewOnly and not textures[region[5]] then
            data.known[region] = false
        end
        if region[5] and data.known[region] == false then
            if region.optional or progress and progress[region] == nil then
                data.optional[region] = L.mapOnly
            elseif progress and progress[region] then
                data.optional[region] = L.alreadyCredited
            end
        end
    end
    return data
end

local function nameOf(data, area)
    if not data.names[area] then
        for _, id in ipairs(area.ids) do
            local name = M.areaName(id)
            if name then data.names[area] = name break end
        end
    end
    return data.names[area] or ("#" .. area.ids[1])
end

local function description(data, area)
    local name = nameOf(data, area)
    local reason = data.optional[area]
    return reason and name .. "\n" .. reason or name
end

-- The native hover name can describe the already discovered surface over
-- an outstanding objective. Prefer the actual target only within its cells.
local none = {}
local function buriedAt(p, data, list, index)
    for _, area in ipairs(list or none) do
        if buried(data, area) then
            if data.grid and data.grid.covered[area.index] then
                if index == area.index then return description(data, area) end
            else
                local box = area.fallback
                local x, y = p.x*data.art.width, p.y*data.art.height
                if x >= box.x and x < box.x+box.w and y >= box.y and y < box.y+box.h then return description(data, area) end
            end
        end
    end
end

function M.objectiveAt(p, data)
    if p.id ~= data.id then return end
    local index = data.grid and M.cellAt(data.grid, p)
    -- A required entrance can sit on optional surface terrain, as with
    -- Undercity over the Ruins of Lordaeron. The foreground target wins.
    local name = buriedAt(p, data, data.art.objectives, index) or buriedAt(p, data, data.art.crossed, index)
    if name then return name end
    if index and data.optional[data.art[index]] then return description(data, data.art[index]) end
end

function M.terrainChecklist(view)
    local data = view.terrain
    local rows, unknown = {}, {}
    if data then
        for _, area in ipairs(data.art) do
            local name = nameOf(data, area)
            if data.optional[area] then name = L.optionalArea:format(name) end
            if data.known[area] == nil then unknown[#unknown+1] = name end
            rows[#rows+1] = { name = name, done = data.known[area] == true }
        end
        table.sort(rows, function(a, b)
            if a.done ~= b.done then return b.done end
            return a.name < b.name
        end)
    end
    return rows, #unknown > 0 and table.concat(unknown, ", ") or nil
end

-- Follow the same centers as the dotted dividers and reject the open
-- space outside the exploration images.
function M.terrainName(p, data)
    if p.id ~= data.id then return end
    if data.grid then
        local i = M.cellAt(data.grid, p)
        if i then return description(data, data.art[i]) end
    end
    local x, y = p.x*data.art.width, p.y*data.art.height
    local nearest, best
    for i, area in ipairs(data.art) do
        if (not data.grid or not data.grid.covered[i]) and x >= area[1] and x < area[1]+area[3]
            and y >= area[2] and y < area[2]+area[4] then
            local distance = (x-area.cx)^2 + (y-area.cy)^2
            if not best or distance < best then nearest, best = area, distance end
        end
    end
    if nearest then return description(data, nearest) end
end

local function render(map, highlight, checkOnly)
    local data = snapshot(map)
    if not data then return end
    local art, known = data.art, data.known

    local pin
    for current in map:EnumeratePinsByTemplate("MapExplorationPinTemplate") do
        if pin or not plain(current) then return end
        pin = current
    end
    if not M.available(pin) or M.read(pin.IsProtected, pin) ~= false
        or M.read(pin.IsAnchoringRestricted, pin) ~= false or M.read(pin.GetMap, pin) ~= map
        or M.read(pin.GetParent, pin) ~= map:GetCanvas() then return end
    local missing = 0
    for _, region in ipairs(art) do
        if known[region] == false then missing = missing+1 end
    end
    -- The eye and its tooltip need the same validated snapshot even with
    -- both layers off. Never allocate artwork or start a clock to check it.
    data.highlight = highlight and missing > 0
    if checkOnly then return missing, data end
    if owner ~= pin then owner, tiles, background, overlay, clock = pin, {}, pool(false), pool(true), nil end
    local preview = M.terrain or not highlight
    highlight = data.highlight
    -- Without the highlight, only an area the client colored by mistake needs
    -- cells. They turn its artwork gray in place of the usual preview.
    local function marked(region)
        return known[region] == false and (highlight or region.reveal and data.textures[region[5]])
    end
    local cells = highlight
    for _, region in ipairs(art.crossed or none) do cells = cells or marked(region) end
    local grid = cells and M.cellMap(data.id, art)
    data.grid = grid
    if highlight then layout(art, grid) end
    local function fill(rect, i)
        local layer = buried(data, art[i]) and overlay or background
        local index = layer.visibleCells+1
        local cell = layer.cells[index] or W.MapCell(owner, layer.foreground)
        if not cell or M.stopped("Terrain") then return false end
        layer.visibleCells, layer.cells[index] = index, cell
        if not highlight then return W.SetMapCell(cell, rect, nil, nil, art[i]) end
        W.SetMapCell(cell, rect, shades[i], data.optional[art[i]] ~= nil)
        blinking[#blinking+1] = cell
        return true
    end
    for i, region in ipairs(art) do
        local fallback = marked(region) and not (grid and grid.covered[i])
        if fallback and (not region[5] or region.previewOnly or data.textures[region[5]]) then
            if not fill(region.fallback, i) then return end
            fallback = false
        end
        if region[5] and not data.textures[region[5]] and (preview or fallback) then
            -- A visited area without its image gets it back in normal colors.
            if not draw(region, fallback and shades[i], data.optional[region] ~= nil,
                region.reveal and known[region]) then return end
        end
    end
    if grid then
        for _, rect in ipairs(grid.rects) do
            if marked(art[rect.i]) and not fill(rect, rect.i) then return end
        end
    end
    if highlight then
        if not borders(data, grid) then return end
        if not clock then
            clock = CreateFrame("Frame", nil, owner)
            clock:EnableMouse(false)
        end
        phase, elapsed = 0, 0
        clock:SetScript("OnUpdate", blink)
    end
    return missing, data
end

function M.ShowTerrain(map, highlight, checkOnly)
    M.ClearTerrain()
    rendering = true
    local ok, count, data = pcall(render, map, highlight, checkOnly)
    rendering = false
    if ok and count and not M.stopped("Terrain") then return count, data end
    M.ClearTerrain()
end

-- Keep the eye selection between openings, independently of the gray
-- preview. Hiding the map tears down only the visible artwork and clock.
function M.updateTerrain(resized)
    local view = M.view
    if not view then return end
    if not M.world then view.inspect = false end
    local inspect = view.inspect and view.eye:IsVisible()
    -- The canvas already scales its pin. Leave all its regions and the
    -- blink phase alone through repeated resize and zoom callbacks.
    if resized and view.visible and view.terrain and view.id == view.terrain.id
        and view.terrain.highlight == (inspect and view.missing > 0)
        and view.terrain.art == M.terrainIndex()[M.read(C_Map and C_Map.GetMapArtID, view.id)] then
        M.updateMapText()
        return
    end
    view.missing, view.terrain = nil, nil
    if view.visible and (M.terrain or view.eye:IsVisible()) then
        view.missing, view.terrain = M.ShowTerrain(view.map, inspect, not (M.terrain or inspect))
    else
        M.ClearTerrain()
    end
    updateEye(view)
end
