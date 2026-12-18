local _, M = ...
local W = EkoSystem.Widgets
local owner, used, tiles = nil, 0, {}

-- A single permanent pin is scaled, clipped and faded by the native canvas.
-- Only pool our own textures. Dropping the asset releases high-resolution art.
function M.ClearTerrain()
    for i = 1, used do W.SetMapTile(tiles[i]) end
    used = 0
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

local function draw(region, highlight)
    local width, height, index = region[3], region[4], 5
    for y = 0, height-1, 256 do
        for x = 0, width-1, 256 do
            local tile = tiles[used+1] or W.MapTile(owner)
            used = used+1
            tiles[used] = tile
            W.SetMapTile(tile, region[index], region[1]+x, region[2]+y,
                math.min(256, width-x), math.min(256, height-y), highlight)
            index = index + 1
        end
    end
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
    if owner ~= pin then owner, tiles = pin, {} end
    local known = knownTextures(id)
    if not known then return end
    -- The generator verifies each region has a unique first tile in this art.
    local missing = 0
    for _, region in ipairs(art) do
        if not known[region[5]] then
            draw(region, highlight)
            missing = missing+1
        end
    end
    return missing
end

function M.ShowTerrain(map, highlight)
    M.ClearTerrain()
    if not M.available(map) or not issecretvalue or not issecrettable or not C_MapExplorationInfo
        or not C_MapExplorationInfo.GetExploredMapTextures or InCombatLockdown() then return end
    local ok, count = pcall(render, map, highlight)
    if ok then return count end
    M.ClearTerrain()
end

-- An inspection lasts for one map opening. Never change the saved preference
-- or claim that a missing texture is a quest or an achievement.
function M.updateTerrain()
    local view = M.view
    if not view then return end
    view.missing = nil
    if not view.visible then view.inspect = false end
    if view.visible and (M.terrain or view.inspect) then
        view.missing = M.ShowTerrain(view.map, view.inspect)
    else
        M.ClearTerrain()
    end
    view.eye:SetState(view.inspect, true)
    if GameTooltip and GameTooltip:IsOwned(view.eye) then view.describeEye(view.eye) end
end
