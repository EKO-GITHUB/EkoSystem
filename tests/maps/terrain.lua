local function checkArt(index, eq, forever)
    local maps, regions, tiles = 0, 0, 0
    for _, art in pairs(index) do
        maps = maps+1
        local first, centers = {}, {}
        for _, area in ipairs(art) do
            local x, y, w, h = unpack(area, 1, 4)
            assert(#area.ids >= 1)
            local ids = {}
            for _, id in ipairs(area.ids) do
                assert(id > 0 and id%1 == 0 and not ids[id])
                ids[id] = true
            end
            assert(x >= 0 and y >= 0 and w > 0 and h > 0)
            assert(x+w <= art.width and y+h <= art.height)
            assert(x < area.cx and area.cx < x+w and y < area.cy and area.cy < y+h)
            local key = area.cx .. "," .. area.cy
            assert(not centers[key])
            centers[key] = true
            if not area[5] then
                assert(area.criterion and #area == 4 and art[area.index] == area)
            else
                assert(not first[area[5]])
                first[area[5]] = true
                local count = math.ceil(w/256)*math.ceil(h/256)
                assert(#area == count+4)
                for i = 5, #area do assert(area[i] > 0 and area[i]%1 == 0) end
                regions, tiles = regions+1, tiles+count
            end
        end
    end
    eq(maps, forever and 44 or 140)
    eq(regions, forever and 569 or 1825)
    eq(tiles, forever and 964 or 11249)
end

-- Each dotted divider belongs to the two closest region centers. It must
-- stay within both images, including when a region spans multiple tiles.
local function checkDots(pin, art, known)
    local dots, shades = {}, {}
    for _, tile in ipairs(pin.children) do
        if tile.texture and tile.vertex then shades[tile.texture] = tile.vertex[1] end
    end
    for _, dot in ipairs(pin.children) do
        if dot.sublevel == 1 and dot:IsShown() then
            local x, y = dot.point[4], -dot.point[5]
            local nearest, a, b = math.huge
            for _, region in ipairs(art) do
                local distance = (x-region.cx)^2 + (y-region.cy)^2
                if math.abs(distance-nearest) < 0.00001 then b = region
                elseif distance < nearest then nearest, a, b = distance, region, nil end
            end
            assert(a and b and not known[a[5]] and not known[b[5]])
            assert(shades[a[5]] and shades[b[5]] and shades[a[5]] ~= shades[b[5]])
            for _, region in ipairs({ a, b }) do
                assert(region[1] <= x and x <= region[1]+region[3])
                assert(region[2] <= y and y <= region[2]+region[4])
            end
            dots[#dots+1] = dot
        end
    end
    return dots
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
    local accountCredit
    if forever then
        g.GetAchievementNumCriteria = function(id) assert(id == 776) return 1 end
        g.GetAchievementCriteriaInfo = function()
            return "Stormwind", 43, accountCredit or known[1] ~= nil, nil, nil, nil, nil, 121, nil, 1149
        end
    end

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
    M.ShowTerrain(map)
    eq(tile:IsShown(), true)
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
    local art = M.terrainIndex()[artID]
    eq(art[1].ids[1], 1519)
    eq(art[2].ids[1], forever and 60 or 120)
    eq(art[2].ids[#art[2].ids], 60)
    eq(eye.selected, false)
    local create = pin.CreateTexture
    pin.CreateTexture = function() error("unavailable dot") end
    eye.handlers.OnClick(eye)
    eq(M.view.missing, nil)
    eq(tile.texture, nil)
    eq(#pin.children, count+1)
    pin.CreateTexture = create
    s.fire("MAP_EXPLORATION_UPDATED")
    eq(eye.selected, true)
    eq(M.view.missing, 12)
    eq(tile.vertex[1], E.Widgets.override[1])
    eq(tile:GetAlpha(), 1)
    eq(edge.vertex[1], tile.vertex[1])
    if forever then
        -- Earlier account credit cannot reveal this character's gray map.
        accountCredit = true
        s.fire("CRITERIA_UPDATE")
        eq(M.view.missing, 12)
        eq(tile.texture, first)
        eq(tile:GetAlpha(), 1)
        eq(tile.vertex[1] > tile.vertex[3], true)
        eq(M.view.terrain.optional[art[1]], M.L.alreadyCredited)
        accountCredit = nil
    end
    local dots = checkDots(pin, art, {})
    eq(#dots > 100, true)
    local clock = pin.children[#pin.children]
    eq(clock:IsMouseEnabled(), false)
    eq(pin.handlers.OnUpdate, nil)
    local function step()
        clock.handlers.OnUpdate(clock, 1)
        eq(dots[1]:GetAlpha(), 1)
        eq(native:GetAlpha(), 1)
        eq(edge:GetAlpha(), tile:GetAlpha())
    end
    step()
    eq(tile:GetAlpha() < 0.5, true)
    step()
    eq(tile:GetAlpha(), 1)
    local pooled = #pin.children
    map:Hide()
    eq(clock.handlers.OnUpdate, nil)
    eq(tile.texture, nil)
    eq(dots[1]:IsShown(), false)
    map:Show()
    eq(#pin.children, pooled)
    eq(eye.selected, true)
    eq(tile.vertex[1], E.Widgets.override[1])
    step()
    map.GamepadMapTrimTexture = map:CreateTexture()
    s.fire("INPUT_DEVICE_INTERFACE_TRANSITION")
    eq(eye:IsVisible(), false)
    eq(tile:GetAlpha(), 0.55)
    eq(clock.handlers.OnUpdate, nil)
    eq(dots[1]:IsShown(), false)
    map.GamepadMapTrimTexture:Hide()
    s.fire("INPUT_DEVICE_INTERFACE_TRANSITION")
    eq(eye.selected, true)
    eq(dots[1]:IsShown(), true)
    known[1] = area
    s.fire("MAP_EXPLORATION_UPDATED")
    eq(tile.texture, second)
    eq(#checkDots(pin, art, { [first] = true }) < #dots, true)
    for i, region in ipairs(art) do known[i] = { fileDataIDs = { region[5] } } end
    s.fire("MAP_EXPLORATION_UPDATED")
    eq(M.view.missing, 0)
    eq(eye:IsEnabled(), false)
    eq(eye.selected, false)
    eq(M.view.root.handlers.OnUpdate, nil)
    eye.handlers.OnEnter(eye)
    eq(M.view.checklist.hint.text, M.L.fullyExplored)
    eye.handlers.OnClick(eye)
    eq(M.view.inspect, true)
    eye.handlers.OnLeave(eye)
    eq(M.view.checklist:IsShown(), false)
    eq(clock.handlers.OnUpdate, nil)
    eq(tile.texture, nil)
    eq(#checkDots(pin, art, {}), 0)
    known = {}
    local load = edge.SetTexture
    edge.SetTexture = function(self, file) if file then return false end return load(self, file) end
    s.fire("MAP_EXPLORATION_UPDATED")
    eq(M.view.missing, nil)
    eq(tile.texture, nil)
    eq(clock.handlers.OnUpdate, nil)
    eq(#checkDots(pin, art, {}), 0)
    edge.SetTexture = load
    s.fire("MAP_EXPLORATION_UPDATED")
    eq(eye:IsEnabled(), true)
    eq(eye.selected, true)
    eq(#pin.children, pooled)
    step()
    eye.handlers.OnClick(eye)
    eq(eye.selected, false)
    eq(tile.vertex[1], 1)
    eq(tile:GetAlpha(), 0.55)
    eq(clock.handlers.OnUpdate, nil)
    eq(dots[1]:IsShown(), false)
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
    eq(tile.texture, second)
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
    eq(clock.handlers.OnUpdate, nil)
    map:Show()
    eq(tile.texture, second)
    eq(eye.selected, true)
    artID = -1
    map:OnMapChanged()
    eq(clock.handlers.OnUpdate, nil)
    eq(eye:IsEnabled(), false)
    eq(eye.selected, false)
    eye.handlers.OnClick(eye)
    eq(M.view.inspect, true)
    eq(tile.texture, nil)
    eq(dots[1]:IsShown(), false)
    artID = original
    map:OnMapChanged()
    eq(eye.selected, true)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(type(clock.handlers.OnUpdate), "function")
    eq(tile.texture, second)
    -- The eye only changes the drawing, so it stays usable.
    eye.handlers.OnClick(eye)
    eq(eye.selected, false)
    eq(tile.texture, nil)
    eye.handlers.OnClick(eye)
    eq(eye.selected, true)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(eye.selected, true)
    eq(tile.texture, second)
    eye.handlers.OnClick(eye)
    map:Hide()
    map:Show()
    eq(tile.texture, nil)
    eq(eye.selected, false)
    E.Edit(M, "account", "coords", false)
    E.Edit(M, "character", "terrain", true)
    eq(tile.texture, second)
    eye.handlers.OnClick(eye)
    local api = g.C_MapExplorationInfo
    g.C_MapExplorationInfo.GetExploredMapTextures = function() error("unavailable") end
    s.fire("MAP_EXPLORATION_UPDATED")
    eq(tile.texture, nil)
    eq(clock.handlers.OnUpdate, nil)
    g.C_MapExplorationInfo = nil
    absent()
    g.C_MapExplorationInfo = api
    api.GetExploredMapTextures = function() return known end
    s.fire("MAP_EXPLORATION_UPDATED")
    eq(type(clock.handlers.OnUpdate), "function")
    M:Disable()
    eq(eye.selected, false)
    eq(clock.handlers.OnUpdate, nil)
    eq(dots[1]:IsShown(), false)
    eq(tile.texture, nil)
    eq(next(M.events.events), nil)
    eq(#E.Diagnostics.List(), 0)

    -- A block in combat pauses the preview for that fight and the next ones,
    -- without another attempt. Outside combat it works as before.
    M:Apply({ terrain = true })
    eye.handlers.OnClick(eye)
    local attempts = 0
    tile.SetAlpha = function(self, alpha)
        if not s.combat then self.alpha = alpha return end
        attempts = attempts + 1
        s.fire("ADDON_ACTION_BLOCKED", "EkoMaps", "SetAlpha()")
    end
    for _ = 1, 2 do
        s.combat = true
        s.fire("PLAYER_REGEN_DISABLED")
        eq(attempts, 1)
        eq(clock.handlers.OnUpdate, nil)
        eq(eye:IsEnabled(), false)
        eq(tile.texture, nil)
        s.combat = false
        s.fire("PLAYER_REGEN_ENABLED")
        eq(next(M.blocked), nil)
        eq(eye:IsEnabled(), true)
        eq(tile.texture, second)
        step()
    end

    -- A reported block must stop the pulse even when the call returns normally.
    attempts = 0
    tile.SetAlpha = function()
        attempts = attempts + 1
        s.fire("ADDON_ACTION_BLOCKED", "EkoMaps", "SetAlpha()")
    end
    step()
    eq(clock.handlers.OnUpdate, nil)
    eq(eye:IsEnabled(), false)
    eq(tile.texture, nil)
    eq(dots[1]:IsShown(), false)
    map:Hide()
    map:Show()
    eq(attempts, 1)
    eq(clock.handlers.OnUpdate, nil)
end
