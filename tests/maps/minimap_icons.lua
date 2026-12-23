local setup, minimap = dofile("tests/maps/map.lua"), dofile("tests/maps/minimap.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local map = setup(s)
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local W, mini = E.Widgets, g.Minimap
    local t = minimap(s, M)
    local secret, faction, taxiReads = {}, "Alliance", 0
    g.issecretvalue = function(value) return value == secret end
    g.Enum.UIMapType = { Continent = 2, Zone = 3 }
    g.Enum.FlightPathFaction = { Neutral = 0, Horde = 1, Alliance = 2 }
    g.UnitFactionGroup = function() return faction end
    g.C_Map.GetMapInfo = function() return { mapType = 3, name = "Map" } end
    local function site(name, east, north, node, side)
        return { name = name, position = g.CreateVector2D(0.4+east/1000, 0.6-north/500), nodeID = node, faction = side }
    end
    local nodes = {
        site("East", 20, 0, 9001, 2), site("North", 0, 50, 9002, 0), site("Rim", 92, 0, 9003, 0),
        site("Outside", 94, 0, 9004, 0), site("Corner", 80, 80, 9005, 0), site("Enemy", -20, 0, 9006, 1),
        site("Harbor", 26, 3, 9007, 0),
    }
    local other = { site("Elsewhere", 10, 10, 9010, 0) }
    g.C_TaxiMap = { GetTaxiNodesForMap = function(id)
        taxiReads = taxiReads+1
        return id == 23 and nodes or id == 24 and other or {}
    end }
    local function set(key, value) E.Edit(M, "account", key, value) end

    -- Nothing happens before a symbol is on. An older profile has no value
    -- for the switch and uses the default.
    s.fire("PLAYER_LOGIN")
    eq(M.minimapIcons, true)
    eq(E.Profiles.get(E.db, E.context, M.name, "account", "minimapIcons"), nil)
    eq(t.layer(), nil)
    eq(taxiReads, 0)
    set("minimapIcons", false)
    set("minimapIcons", true)
    eq(M.world, false)
    eq(M.travel, nil)
    eq(t.layer(), nil)

    -- The world map stays closed throughout.
    set("flight", true)
    eq(map:IsVisible(), false)
    eq(t.icons(), 4)
    eq(taxiReads, 1)
    local layer = t.layer()
    local east = t.at(20, 0)
    eq(east.kind, "flight")
    eq(east.radius, 6)
    eq(east:GetWidth(), 14)
    eq(east.point[1], "CENTER")
    eq(east.point[2], layer)
    eq(layer.allPoints, mini)
    eq(t.at(0, 50) ~= nil, true)
    eq(t.at(92, 0) ~= nil, true)
    eq(t.at(94, 0), nil)
    eq(t.at(-20, 0), nil)
    eq(t.at(80, 80), nil)
    faction = "Horde"
    s.fire("TAXI_NODE_STATUS_CHANGED")
    eq(t.at(-20, 0) ~= nil, true)
    eq(t.at(20, 0), nil)
    faction = "Alliance"
    s.fire("TAXI_NODE_STATUS_CHANGED")
    eq(t.at(20, 0) ~= nil, true)

    -- Never a mouse target, and always below the launcher and other buttons.
    local strata = { BACKGROUND = 1, LOW = 2, MEDIUM = 3 }
    mini:SetFrameStrata("LOW")
    eq(layer:IsMouseEnabled(), false)
    local _, visible = t.icons()
    for _, frame in ipairs(visible) do
        eq(frame:IsMouseEnabled(), false)
        eq(frame.wheel, nil)
        for _, script in ipairs({ "OnEnter", "OnLeave", "OnMouseDown", "OnMouseUp", "OnMouseWheel" }) do eq(frame.handlers[script], nil) end
        eq(strata[frame:GetFrameStrata()] < strata[E.mapButton:GetFrameStrata()], true)
        eq(frame:GetFrameLevel() <= mini:GetFrameLevel()+2, true)
    end
    for _, script in ipairs({ "OnEnter", "OnLeave", "OnUpdate", "OnMouseUp", "OnMouseWheel" }) do eq(mini.handlers[script], nil) end

    -- Zoom, indoors and size all change how many yards fit.
    eq(layer.handlers.OnUpdate, nil)
    s.yards = 50
    s.fire("MINIMAP_UPDATE_ZOOM")
    eq(t.at(40, 0) ~= nil, true)
    eq(t.icons(), 2)
    s.yards = 100
    s.fire("MINIMAP_UPDATE_ZOOM")
    mini:SetSize(100, 100)
    layer.handlers.OnSizeChanged(layer, 100, 100)
    eq(t.at(10, 0) ~= nil, true)
    eq(t.at(0, 25) ~= nil, true)
    eq(t.at(46, 0), nil)
    mini:SetSize(200, 200)
    layer.handlers.OnSizeChanged(layer, 200, 200)
    eq(t.icons(), 4)

    -- A square minimap reaches into its corners. Any other shape stays round.
    g.GetMinimapShape = function() return "SQUARE" end
    s.fire("MINIMAP_UPDATE_ZOOM")
    eq(t.at(80, 80) ~= nil, true)
    eq(t.at(94, 0), nil)
    for _, shape in ipairs({ "ROUND", "CORNER-TOPLEFT", secret, 5 }) do
        g.GetMinimapShape = function() return shape end
        s.fire("MINIMAP_UPDATE_ZOOM")
        eq(t.at(80, 80), nil)
        eq(t.icons(), 4)
    end
    g.GetMinimapShape = function() error("broken") end
    s.fire("MINIMAP_UPDATE_ZOOM")
    eq(t.icons(), 4)
    g.GetMinimapShape = nil

    -- Facing east puts the eastern point ahead and the northern one left.
    s.rotates, s.facing = true, math.pi*3/2
    s.fire("CVAR_UPDATE", "mapFade", "1")
    eq(t.at(20, 0) ~= nil, true)
    s.fire("CVAR_UPDATE", secret, secret)
    eq(t.at(20, 0) ~= nil, true)
    s.fire("CVAR_UPDATE", "rotateMinimap", "1")
    eq(t.at(0, 20) ~= nil, true)
    eq(t.at(-50, 0) ~= nil, true)
    s.facing = math.pi/2
    t.tick(0.01)
    eq(t.at(0, 20) ~= nil, true)
    t.tick()
    eq(t.at(0, -20) ~= nil, true)
    eq(t.at(50, 0) ~= nil, true)
    -- The square is the frame's own, so check it after turning.
    g.GetMinimapShape = function() return "SQUARE" end
    s.facing = math.pi/4
    t.tick()
    eq(t.at(0, 113.137), nil)
    g.GetMinimapShape = nil
    -- Without a heading a turned map cannot be placed. The hybrid minimap
    -- ignores the setting and needs none.
    for _, facing in ipairs({ secret, "north", false }) do
        s.facing = facing
        t.tick()
        eq(t.icons(), 0)
    end
    s.ignored = true
    s.fire("MINIMAP_UPDATE_ZOOM")
    eq(t.at(20, 0) ~= nil, true)
    eq(layer.handlers.OnUpdate, nil)
    s.ignored = secret
    s.fire("MINIMAP_UPDATE_ZOOM")
    eq(t.icons(), 0)
    s.ignored, s.facing = false, 0
    s.rotates = nil
    s.fire("CVAR_UPDATE", "rotateMinimap", "0")
    eq(t.icons(), 0)
    s.rotates = false
    s.fire("CVAR_UPDATE", "rotateMinimap", "0")
    eq(t.icons(), 4)
    eq(layer.handlers.OnUpdate, nil)

    -- Follow the player only while moving or on a taxi, reusing the frames.
    local frames, reads = #s.frames, taxiReads
    s.fire("PLAYER_STARTED_MOVING")
    eq(layer.handlers.OnUpdate ~= nil, true)
    s.player[23] = { 0.41, 0.6 }
    t.tick(0.01)
    eq(t.at(20, 0) ~= nil, true)
    t.tick()
    local near = t.at(10, 0)
    -- The arrow stays visible under a symbol the player stands on.
    eq(near:GetAlpha() < 0.5, true)
    eq(t.at(84, 0) ~= nil, true)
    s.player[23] = { 0.4, 0.6 }
    s.fire("PLAYER_STOPPED_MOVING")
    eq(layer.handlers.OnUpdate, nil)
    eq(t.at(20, 0):GetAlpha(), 1)
    s.taxi = true
    s.fire("PLAYER_CONTROL_LOST")
    eq(layer.handlers.OnUpdate ~= nil, true)
    s.player[23] = { 0.38, 0.6 }
    t.tick()
    eq(t.at(40, 0) ~= nil, true)
    s.player[23], s.taxi = { 0.4, 0.6 }, false
    t.tick()
    eq(layer.handlers.OnUpdate, nil)
    eq(t.icons(), 4)
    eq(taxiReads, reads)
    eq(#s.frames <= frames+10, true)

    -- Combat changes nothing here, including a zone change on the way.
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(t.icons(), 4)
    s.fire("PLAYER_STARTED_MOVING")
    s.player[23] = { 0.42, 0.6 }
    t.tick()
    eq(t.at(0, 0) ~= nil, true)
    s.zone, s.player[24] = 24, { 0.4, 0.6 }
    t.tick()
    eq(t.icons(), 1)
    eq(t.at(10, 10) ~= nil, true)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    s.fire("PLAYER_STOPPED_MOVING")
    eq(t.icons(), 1)
    -- An empty map waits for the next one, by event or while walking.
    s.zone, s.player[25] = 25, { 0.4, 0.6 }
    s.fire("ZONE_CHANGED_NEW_AREA")
    eq(t.icons(), 0)
    s.fire("PLAYER_STARTED_MOVING")
    reads = taxiReads
    s.zone, s.player[23] = 23, { 0.4, 0.6 }
    t.tick(0.1)
    eq(taxiReads, reads)
    t.tick(0.5)
    eq(t.icons(), 4)
    s.fire("PLAYER_STOPPED_MOVING")

    -- Instances and restricted places withhold the position. Hide, then return.
    local function hides(change, restore)
        change()
        s.fire("MINIMAP_UPDATE_ZOOM")
        eq(t.icons(), 0)
        restore()
        s.fire("MINIMAP_UPDATE_ZOOM")
        eq(t.icons(), 4)
    end
    hides(function() s.player[23] = nil end, function() s.player[23] = { 0.4, 0.6 } end)
    hides(function() s.player[23] = { secret, 0.6 } end, function() s.player[23] = { 0.4, 0.6 } end)
    hides(function() s.zone = nil end, function() s.zone = 23 end)
    hides(function() s.zone = secret end, function() s.zone = 23 end)
    for _, value in ipairs({ secret, 0, -5, math.huge, "far" }) do
        hides(function() s.yards = value end, function() s.yards = 100 end)
    end
    local api, size = g.C_Minimap, g.C_Map.GetMapWorldSize
    hides(function() g.C_Minimap = nil end, function() g.C_Minimap = api end)
    hides(function() mini:SetSize(10, 10) end, function() mini:SetSize(200, 200) end)
    for _, value in ipairs({ secret, 0 }) do
        g.C_Map.GetMapWorldSize = function() return value, 500 end
        M.refreshIcons()
        eq(t.icons(), 0)
        g.C_Map.GetMapWorldSize = size
        M.refreshIcons()
        eq(t.icons(), 4)
    end
    mini.forbidden = true
    M.refreshIcons()
    eq(t.icons(), 0)
    eq(next(layer.events), nil)
    mini.forbidden = false
    M.refreshIcons()
    eq(t.icons(), 4)

    -- Hover follows the native handler. Read every name under the pointer.
    local tip, wing = g.GameTooltip, W.GlyphText("flight") .. " · "
    eq(t.hover(0, 50), wing .. "North")
    eq(tip.anchor, "ANCHOR_LEFT")
    eq(tip.owner, t.at(0, 50))
    eq(t.hover(23, 1), wing .. "East\n" .. wing .. "Harbor")
    eq(t.hover(20+8, -6), nil)
    eq(t.hover(-60, 0), nil)
    eq(tip.owner, g.UIParent)
    -- Keep the game's own blip first in its tooltip and in its place.
    s.blip = "Tracked ore"
    eq(t.hover(-60, 0), "Tracked ore")
    eq(t.hover(0, 50), "Tracked ore\n" .. wing .. "North")
    eq(tip.owner, g.UIParent)
    eq(tip.anchor, "ANCHOR_CURSOR")
    tip.IsShown = function() return secret end
    t.hover(0, 50)
    eq(#tip.lines, 1)
    tip.IsShown, s.blip = nil, nil
    s.cursorX = 0
    g.GetCursorPosition = function() return secret, secret end
    g.Minimap_OnUpdate(mini)
    eq(tip:IsShown(), false)
    g.GetCursorPosition = function() return (500+s.cursorX)*0.75, (300+s.cursorY)*0.75 end
    eq(t.hover(0, 50), wing .. "North")

    -- The minimap can be closed on its own.
    mini:Hide()
    eq(t.icons(), 0)
    s.player[23] = { 0.41, 0.6 }
    mini:Show()
    eq(t.at(-10, 50) ~= nil, true)
    s.player[23] = { 0.4, 0.6 }
    s.fire("MINIMAP_UPDATE_ZOOM")

    -- The switch leaves the world map alone. A kind that is off is off here too.
    map.id = 23
    map:Show()
    eq(#M.view.travel, 6)
    local function silent()
        eq(t.icons(), 0)
        eq(next(layer.events), nil)
        eq(layer.handlers.OnUpdate, nil)
        eq(layer:IsShown(), false)
        eq(t.hover(0, 50), nil)
        local before = taxiReads
        s.fire("MINIMAP_UPDATE_ZOOM")
        s.fire("CVAR_UPDATE", "rotateMinimap", "1")
        eq(taxiReads, before)
    end
    set("minimapIcons", false)
    silent()
    eq(#M.view.travel, 6)
    eq(M.view.pool[1]:IsVisible(), true)
    E.Undo()
    eq(t.icons(), 4)
    E.Edit(M, "character", "minimapIcons", false)
    silent()
    E.Undo()
    eq(t.icons(), 4)
    map:Hide()
    eq(t.icons(), 4)
    set("flight", false)
    eq(M.travel, nil)
    silent()
    set("crossing", true)
    eq(t.icons(), 0)
    set("flight", true)
    eq(t.icons(), 4)
    local pooled = #s.frames
    M:Disable()
    silent()
    eq(M.active, false)
    eq(next(M.events.events), nil)
    E.Refresh()
    eq(t.icons(), 4)
    eq(#s.frames, pooled)

    -- A failure removes these icons and nothing else.
    map:Show()
    set("minimapIcons", false)
    local setLevel = layer.GetFrameLevel
    layer.GetFrameLevel = function() error("broken") end
    set("minimapIcons", true)
    layer.GetFrameLevel = setLevel
    eq(#E.Diagnostics.List(), 1)
    eq(E.Diagnostics.List()[1].feature, "minimapIcons")
    eq(M.failed, nil)
    silent()
    eq(#M.view.travel >= 6, true)
    eq(M.view.pool[1]:IsVisible(), true)
    E.Refresh()
    silent()
    eq(#E.Diagnostics.List(), 1)
    eq(#s.errors, 0)

    -- Without the native hover handler the icons still work.
    local plain = newClient()
    setup(plain)
    local E2, M2 = plain.load(true), plain.loadAddon("EkoMaps")
    local t2 = minimap(plain, M2)
    plain.env.Minimap_OnUpdate, plain.env.Enum.FlightPathFaction = nil, g.Enum.FlightPathFaction
    plain.env.C_TaxiMap = g.C_TaxiMap
    plain.fire("PLAYER_LOGIN")
    E2.Edit(M2, "account", "flight", true)
    eq(t2.at(0, 50) ~= nil, true)
    eq(#E2.Diagnostics.List(), 0)
end
