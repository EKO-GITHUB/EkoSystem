local _, M = ...
local W = EkoSystem.Widgets
local owner, used, tiles = nil, 0, {}
local clock, phase, elapsed, rendering
local dots, visibleDots = {}, 0

-- A single permanent pin is scaled, clipped and faded by the native canvas.
-- Only pool our own textures. Dropping the asset releases high-resolution art.
function M.ClearTerrain()
    if clock then clock:SetScript("OnUpdate", nil) end
    for i = 1, visibleDots do dots[i]() end
    visibleDots = 0
    for i = 1, used do W.SetMapTile(tiles[i]) end
    used = 0
end

-- A block can be reported synchronously in the middle of drawing. Let the
-- renderer release the partially drawn set as soon as the call returns.
function M.stopTerrain()
    M.blocked.Terrain = true
    if not rendering then M.ClearTerrain() end
end

-- Pulse the shading alone. No map reads, layout or texture loads on a tick.
local blink = EkoSystem.Diagnostics.Guard(M, "terrain", "OnUpdate", function(_, dt)
    elapsed = elapsed + dt
    if elapsed < 1/30 then return end
    phase, elapsed = (phase+elapsed)%2, 0
    local alpha = 0.65 + 0.35*math.cos(math.pi*phase)
    for i = 1, used do
        tiles[i]:SetAlpha(alpha)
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
local function layout(art)
    if last == art then return end
    edges, shades = {}, {}
    for i, area in ipairs(art) do
        local taken = {}
        for j = 1, i-1 do
            local edge = divider(art, area, art[j])
            if edge then
                edges[#edges+1] = edge
                taken[shades[j]] = true
            end
        end
        local shade = 1
        while taken[shade] do shade = shade+1 end
        shades[i] = shade
    end
    last = art
end

local function borders(art, known)
    local scale = art.width/1002
    for _, edge in ipairs(edges) do
        if not known[edge.a] and not known[edge.b] then
            local count = math.floor(edge.length/(11*scale))
            for i = 1, count do
                local offset = edge.length*(i-0.5)/count
                local dot = dots[visibleDots+1] or W.MapDot(owner)
                if not dot or M.blocked.Terrain then return false end
                visibleDots = visibleDots+1
                dots[visibleDots] = dot
                dot(edge.x+offset*edge.dx, edge.y+offset*edge.dy, scale)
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
            index = index + 1
        end
    end
    return true
end

local function render(map, highlight)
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

    local pin
    for current in map:EnumeratePinsByTemplate("MapExplorationPinTemplate") do
        if pin or not plain(current) then return end
        pin = current
    end
    if not M.available(pin) or M.read(pin.IsProtected, pin) ~= false
        or M.read(pin.IsAnchoringRestricted, pin) ~= false or M.read(pin.GetMap, pin) ~= map
        or M.read(pin.GetParent, pin) ~= map:GetCanvas() then return end
    if owner ~= pin then owner, tiles, dots, clock = pin, {}, {}, nil end
    local known = knownTextures(id)
    if not known then return end
    -- The generator verifies each region has a unique first tile in this art.
    local missing = 0
    if highlight then layout(art) end
    for i, region in ipairs(art) do
        if not known[region[5]] then
            if not draw(region, highlight and shades[i]) then return end
            missing = missing+1
        end
    end
    if highlight and missing > 0 then
        if not borders(art, known) then return end
        if not clock then
            clock = CreateFrame("Frame", nil, owner)
            clock:EnableMouse(false)
        end
        phase, elapsed = 0, 0
        clock:SetScript("OnUpdate", blink)
    end
    return missing
end

function M.ShowTerrain(map, highlight)
    M.ClearTerrain()
    if M.blocked.Terrain or not M.available(map) or not issecretvalue or not issecrettable or not C_MapExplorationInfo
        or not C_MapExplorationInfo.GetExploredMapTextures or InCombatLockdown() then return end
    rendering = true
    local ok, count = pcall(render, map, highlight)
    rendering = false
    if ok and count and not M.blocked.Terrain then return count end
    M.ClearTerrain()
end

-- Keep the eye selection between openings, independently of the gray
-- preview. Hiding the map tears down only the visible artwork and clock.
function M.updateTerrain()
    local view = M.view
    if not view then return end
    view.missing = nil
    if not M.world then view.inspect = false end
    local inspect = view.inspect and view.eye:IsVisible()
    if view.visible and (M.terrain or inspect) then
        view.missing = M.ShowTerrain(view.map, inspect)
    else
        M.ClearTerrain()
    end
    view.eye:SetState(view.inspect, true)
    if GameTooltip and GameTooltip:IsOwned(view.eye) then view.describeEye(view.eye) end
end
