local _, M = ...
local W = EkoSystem.Widgets
local owner, used, tiles = nil, 0, {}
local clock, phase, elapsed, rendering
local dots, visibleDots = {}, 0
local cells, visibleCells, blinking = {}, 0, {}

-- A single permanent pin is scaled, clipped and faded by the native canvas.
-- Only pool our own textures. Dropping the asset releases high-resolution art.
function M.ClearTerrain()
    if clock then clock:SetScript("OnUpdate", nil) end
    for i = 1, visibleDots do dots[i]() end
    visibleDots = 0
    for i = 1, visibleCells do W.SetMapCell(cells[i]) end
    visibleCells = 0
    for i = 1, #blinking do blinking[i] = nil end
    for i = 1, used do W.SetMapTile(tiles[i]) end
    used = 0
end

local function updateEye(view)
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
    if M.blocked.Terrain then return end
    M.blocked.Terrain = true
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
        if M.blocked.Terrain then return end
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
    return { x = x+low*dx, y = y+low*dy, dx = dx, dy = dy, length = high-low, a = a[5], b = b[5] }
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

local function borders(art, known, grid)
    local scale = art.width/1002
    local function place(x, y)
        local dot = dots[visibleDots+1] or W.MapDot(owner)
        if not dot or M.blocked.Terrain then return false end
        visibleDots = visibleDots+1
        dots[visibleDots] = dot
        dot(x, y, scale)
        return true
    end
    if grid then
        for _, point in ipairs(grid.dots) do
            if not known[art[point[1]][5]] or point[2] and not known[art[point[2]][5]] then
                if not place(point[3], point[4]) then return false end
            end
        end
    end
    for _, edge in ipairs(edges) do
        if not known[edge.a] and not known[edge.b] then
            local count = math.floor(edge.length/(11*scale))
            for i = 1, count do
                local offset = edge.length*(i-0.5)/count
                if not place(edge.x+offset*edge.dx, edge.y+offset*edge.dy) then return false end
            end
        end
    end
    return true
end

local function plain(value)
    if M.table(value) then return value end
end

local function knownTextures(id)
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
        if not M.id(first) then return end
        known[first] = true
    end
    return known
end

local function draw(region, shade)
    local width, height, index = region[3], region[4], 5
    for y = 0, height-1, 256 do
        for x = 0, width-1, 256 do
            local tile = tiles[used+1] or W.MapTile(owner)
            used = used+1
            tiles[used] = tile
            if M.blocked.Terrain or not W.SetMapTile(tile, region[index], region[1]+x, region[2]+y,
                math.min(256, width-x), math.min(256, height-y), shade) then return false end
            if shade then blinking[#blinking+1] = tile end
            index = index + 1
        end
    end
    return true
end

-- Reading the checklist must work without enabling the preview or drawing tiles.
local function snapshot(map)
    if M.blocked.Terrain or not M.available(map) or not issecretvalue or not issecrettable or not C_MapExplorationInfo
        or not C_MapExplorationInfo.GetExploredMapTextures or InCombatLockdown() then return end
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
    local known = knownTextures(id)
    if known then return { id = id, art = art, known = known, names = {} } end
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

function M.terrainChecklist(view)
    local data = view.terrain
    local rows = {}
    if data then
        for _, area in ipairs(data.art) do
            rows[#rows+1] = { name = nameOf(data, area), done = data.known[area[5]] == true }
        end
        table.sort(rows, function(a, b)
            if a.done ~= b.done then return b.done end
            return a.name < b.name
        end)
    end
    return rows
end

-- Follow the same centers as the dotted dividers and reject the open
-- space outside the exploration images.
function M.terrainName(p, data)
    if p.id ~= data.id then return end
    if data.grid then
        local i = M.cellAt(data.grid, p)
        if i then return nameOf(data, data.art[i]) end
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
    if nearest then return nameOf(data, nearest) end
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
    -- The generator verifies each region has a unique first tile in this art.
    local missing = 0
    for _, region in ipairs(art) do
        if not known[region[5]] then missing = missing+1 end
    end
    -- The eye and its tooltip need the same validated snapshot even with
    -- both layers off. Never allocate artwork or start a clock to check it.
    data.highlight = highlight and missing > 0
    if checkOnly or missing == 0 then return missing, data end
    if owner ~= pin then owner, tiles, dots, cells, clock = pin, {}, {}, {}, nil end
    local grid = highlight and M.cellMap(data.id, art)
    data.grid = grid
    if highlight then layout(art, grid) end
    for i, region in ipairs(art) do
        if not known[region[5]] then
            if grid and grid.covered[i] then
                if M.terrain and not draw(region) then return end
            elseif not draw(region, highlight and shades[i]) then return end
        end
    end
    if highlight then
        if grid then
            for _, rect in ipairs(grid.rects) do
                if not known[art[rect.i][5]] then
                    local cell = cells[visibleCells+1] or W.MapCell(owner)
                    if not cell or M.blocked.Terrain then return end
                    visibleCells = visibleCells+1
                    cells[visibleCells] = cell
                    W.SetMapCell(cell, rect, shades[rect.i])
                    blinking[#blinking+1] = cell
                end
            end
        end
        if not borders(art, known, grid) then return end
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
    if ok and count and not M.blocked.Terrain then return count, data end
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
