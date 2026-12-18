local function checkArt(index, eq, forever)
    local maps, regions, tiles = 0, 0, 0
    for _, art in pairs(index) do
        maps = maps+1
        local first = {}
        for _, area in ipairs(art) do
            local x, y, w, h = unpack(area, 1, 4)
            assert(x >= 0 and y >= 0 and w > 0 and h > 0)
            assert(x+w <= art.width and y+h <= art.height)
            assert(not first[area[5]])
            first[area[5]] = true
            local count = math.ceil(w/256)*math.ceil(h/256)
            assert(#area == count+4)
            for i = 5, #area do assert(area[i] > 0 and area[i]%1 == 0) end
            regions, tiles = regions+1, tiles+count
        end
    end
    eq(maps, forever and 44 or 140)
    eq(regions, forever and 569 or 1825)
    eq(tiles, forever and 964 or 11249)
end

-- Use Elwynn's actual art IDs and first two tile groups on each client.
return function(newClient, eq, forever)
    local s = newClient()
    local g = s.env
    local E = s.load(true)
    local M = s.loadAddon("EkoMaps")
    checkArt(M.terrainIndex(), eq, forever)
    local map, _, canvas = dofile("tests/maps/map.lua")(s)
    map.BorderFrame = g.CreateFrame("Frame", nil, map)
    map.TitleCanvasSpacerFrame = g.CreateFrame("Frame", nil, map)
    for _, key in ipairs({ "NineSlice", "TitleContainer", "PortraitContainer" }) do
        map.BorderFrame[key] = g.CreateFrame("Frame", nil, map.BorderFrame)
    end
    local pin = g.CreateFrame("Frame", nil, canvas)
    local native = pin:CreateTexture(nil, "ARTWORK")
    native:SetTexture(101)
    local artID, id = forever and 2153 or 41, forever and 1429 or 37
    local first, second = forever and 8061980 or 438421, forever and 8061971 or 438426
    local count = forever and 18 or 30
    local area = { fileDataIDs = { first, first+1, first+2, first+3 } }
    local known, hidden = {}, {}
    local layer = { layerWidth=1002, layerHeight=668, tileWidth=256, tileHeight=256 }
    g.Enum.UIMapType = { Zone = 3 }
    g.issecretvalue = function(value) return value == hidden end
    g.issecrettable = function(value) return value == s.hiddenTable end
    function map:GetCanvas() return canvas end
    function map:GetMapID() return id end
    function map:EnumeratePinsByTemplate(name)
        assert(name == "MapExplorationPinTemplate")
        return next, { [pin] = true }
    end
    function pin:GetMap() return map end
    g.C_Map = {
        GetMapArtID = function(mapID) assert(mapID == id) return artID end,
        GetMapInfo = function() return { mapType = 3 } end,
        GetMapArtLayers = function() return { layer } end,
    }
    g.C_MapExplorationInfo = { GetExploredMapTextures = function() return known end }

    M.ShowTerrain(map)
    eq(#pin.children, count+1)
    local tile = pin.children[2]
    eq(tile.texture, first)
    eq(tile.layer, "BACKGROUND")
    eq(tile.gray, true)
    eq(tile:GetAlpha(), 0.55)
    local edge = pin.children[5]
    eq(edge.texture, first+3)
    eq(edge:GetHeight(), forever and 256 or 166)
    eq(edge.coords[4], edge:GetHeight()/256)
    known[1] = area
    M.ShowTerrain(map)
    eq(tile.texture, second)
    eq(tile.point[2], forever and 124 or 116)
    eq(tile.point[3], forever and -327 or -355)
    eq(#pin.children, count+1)
    eq(pin.children[count+1]:IsShown(), false)
    eq(pin.children[count+1].texture, nil)
    eq(native:IsShown(), true)
    eq(native.texture, 101)

    -- Withdraw all old previews when the phase, layer or read becomes unsafe.
    local function absent()
        M.ShowTerrain(map)
        eq(tile:IsShown(), false)
        eq(tile.texture, nil)
        eq(native:IsShown(), true)
    end
    local original = artID
    artID = -1
    absent()
    artID = hidden
    absent()
    artID = original
    layer.tileWidth = 128
    absent()
    layer.tileWidth = 256
    pin.forbidden = true
    absent()
    pin.forbidden = false
    known[1] = hidden
    absent()
    known[1] = area
    s.hiddenTable = area.fileDataIDs
    absent()
    s.hiddenTable = nil
    s.combat = true
    absent()
    s.combat = false
    M.ShowTerrain(map)
    eq(tile:IsShown(), true)
    M.ClearTerrain()
    eq(tile:IsShown(), false)
    -- Opening a real map through the setting needs no cursor or travel tick.
    known[1] = nil
    s.fire("PLAYER_LOGIN")
    eq(M.events.events.MAP_EXPLORATION_UPDATED, nil)
    E.Edit(M, "account", "terrain", true)
    eq(M.events.events.MAP_EXPLORATION_UPDATED, true)
    eq(tile:IsShown(), false)
    map:Show()
    eq(tile.texture, first)
    local eye = M.view.eye
    eye.handlers.OnClick(eye)
    eq(eye.selected, true)
    eq(M.view.missing, 12)
    eq(tile.vertex[1], E.Widgets.override[1])
    eq(tile:GetAlpha(), 1)
    eye.handlers.OnClick(eye)
    eq(eye.selected, false)
    eq(tile.vertex[1], 1)
    eq(tile:GetAlpha(), 0.55)
    eq(M.view.root.handlers.OnUpdate, nil)
    eq(M.events.handlers.OnUpdate, nil)
    known[1] = area
    s.fire("MAP_EXPLORATION_UPDATED")
    eq(tile.texture, second)
    artID = -1
    map:OnMapChanged()
    eq(tile:IsShown(), false)
    artID = original
    map:OnMapChanged()
    eq(tile.texture, second)
    map:Hide()
    eq(tile.texture, nil)
    s.fire("MAP_EXPLORATION_UPDATED")
    eq(tile:IsShown(), false)
    map:Show()
    eq(tile.texture, second)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(tile:IsShown(), false)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(tile.texture, second)
    E.Edit(M, "character", "terrain", false)
    eq(next(M.events.events), nil)
    eq(tile.texture, nil)
    E.Edit(M, "account", "coords", true)
    eye.handlers.OnClick(eye)
    eq(tile.texture, second)
    eq(M.view.missing, 11)
    map:Hide()
    map:Show()
    eq(tile.texture, nil)
    eq(eye.selected, false)
    E.Edit(M, "account", "coords", false)
    E.Edit(M, "character", "terrain", true)
    eq(tile.texture, second)
    g.C_MapExplorationInfo.GetExploredMapTextures = function() error("unavailable") end
    s.fire("MAP_EXPLORATION_UPDATED")
    eq(tile.texture, nil)
    g.C_MapExplorationInfo = nil
    absent()
    M:Disable()
    eq(next(M.events.events), nil)
    eq(#E.Diagnostics.List(), 0)
end
