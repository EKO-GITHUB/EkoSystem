local setup = dofile("tests/maps/map.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local map, scroll, canvas = setup(s)
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local wet = forever and 1437 or 56
    local continent = forever and 1415 or 13
    map.id = wet
    local secret, faction = {}, "Alliance"
    g.issecretvalue = function(value) return value == secret end
    g.issecrettable = function(t) return t.restricted end
    g.Enum.UIMapType = { Continent = 2, Zone = 3 }
    g.Enum.FlightPathFaction = { Neutral = 0, Horde = 1, Alliance = 2 }
    g.UnitFactionGroup = function() return faction end
    local taxiReads, linkReads, poiReads = 0, 0, 0
    local function site(name, x, y, node, side)
        return { name = name, position = g.CreateVector2D(x, y), nodeID = node, faction = side }
    end
    local nodes = {
        site("Harbor", 0.125, 0.25, 7, 2), site("Camp", 0.15, 0.55, 9, 1),
        site("Inn", 0.13, 0.25, 80, 0), site("Duplicate", 0.6, 0.7, 80, 0),
        site("Hidden", secret, 0.4, 11, 0), site(secret, 0.5, 0.6, 12, 0),
        site("Unknown", 0.6, 0.5, 13, secret), site("Bad", 1.01, 0.5, 14, 0),
        site("Bad", 0.1, 0.5, secret, 0), secret, { restricted = true },
    }
    g.C_TaxiMap = { GetTaxiNodesForMap = function()
        taxiReads = taxiReads+1
        return nodes
    end }
    g.C_Map.GetAreaInfo = function(area) return "Area " .. area end
    g.C_Map.GetMapInfo = function(id)
        return { mapType = id == continent and 2 or id == 36 and 4 or 3, name = "Map" }
    end
    g.C_Map.GetMapLinksForMap = function(id)
        linkReads = linkReads+1
        local function link(target, name)
            local p = site(name, 0.4, 0.5)
            p.linkedUiMapID, p.areaPoiID = target, 8
            return p
        end
        return { link(23, "Bridge"), link(id, "Self"), link(36, "Stairs"), link(secret, "Invalid"), secret }
    end
    local pois = { 5874, 6014, 123, secret }
    g.C_AreaPoiInfo.GetAreaPOIForMap = function() return pois end
    g.C_AreaPoiInfo.GetAreaPOIInfo = function(_, id)
        poiReads = poiReads+1
        if id == 5874 then return site("Dock", 0.2, 0.3) end
        if id == 6014 then return site("Gate", 0.3, 0.5) end
    end
    s.fire("PLAYER_LOGIN")
    map:Show()
    eq(M.active, false)
    eq(M.view, nil)
    eq(taxiReads+poiReads+linkReads, 0)
    -- Count only the world map's reads here.
    E.Edit(M, "account", "minimapIcons", false)
    eq(M.active, false)
    g.SlashCmdList.EKOMAPS("")
    local options = g.EkoSystemOptions
    eq(options.pageTabs[1].label:GetText(), M.L.maps)
    eq(options.pageTabs[2].label:GetText(), M.L.icons)
    options.search:SetText("EkoMaps " .. M.L.crossing)
    eq(options.results[1].result.key, "crossing")
    s.clickButton(options.results[1])
    eq(options.hint.text, M.L.travelHint)
    options.search:SetText("EkoMaps " .. M.L.flight)
    eq(options.results[1].result.key, "flight")
    s.clickButton(options.results[1])
    local rows = options.rows[M.subpage]
    eq(rows[1].focus:IsVisible(), true)
    eq(options.hint.text, M.L.travelHint)
    s.clickButton(rows[1].toggle)
    local v = M.view
    eq(#v.travel, 2)
    eq(M.events.events.GLOBAL_MOUSE_DOWN, nil)
    eq(M.events.events.AREA_POIS_UPDATED, nil)
    eq(M.events.events.TAXI_NODE_STATUS_CHANGED, true)
    eq(poiReads+linkReads, 0)
    local first = v.pool[1]
    local function checkSize(frame, size)
        eq(frame:GetWidth(), size+2)
        eq(frame:GetHeight(), size+2)
        eq(frame.glyph:GetWidth(), size)
        eq(frame.glyph:GetHeight(), size)
        for _, texture in ipairs(frame.children) do
            eq(texture:GetWidth(), size)
            eq(texture:GetHeight(), size)
        end
    end
    checkSize(first, 16)
    eq(first.kind, "flight")
    eq(first:IsMouseEnabled(), false)
    eq(first.glyph.texture, E.Widgets.travelSheet)
    eq(first.glyph.coords[1], 0)
    eq(first.glyph.coords[4], 0.5)
    eq(first:GetFrameLevel(), map.flightLevel)
    -- Questie's default Forever objectives and Blizzard's first quest pins.
    local questLevel = forever and 2020 or 2228
    eq(first:GetFrameLevel() < questLevel, true)
    eq(v.info.label.text, E.Widgets.GlyphText("flight") .. " · Harbor")
    map.x = 0.13
    v.root.handlers.OnUpdate(v.root, 0.2)
    eq(v.info.label.text, E.Widgets.GlyphText("flight") .. " · Inn")
    local reads = taxiReads
    map.forbidden = true
    s.fire("TAXI_NODE_STATUS_CHANGED")
    map.forbidden = false
    canvas:SetScale(2)
    map:OnCanvasScaleChanged()
    canvas:SetSize(800, 400)
    eq(first:GetScale(), 0.5)
    eq(first.point[4], 200)
    eq(first.point[5], -200)
    v.root.handlers.OnUpdate(v.root, 0.2)
    eq(taxiReads, reads)
    -- Reuse the same wing at both densities. A neighboring quest just
    -- outside its new bounds should not bring up a flight name.
    local function hover(offset)
        map.x = first.position.x - offset/(canvas:GetWidth()*canvas:GetScale())
        v.root.handlers.OnUpdate(v.root, 0.2)
        return v.info:IsShown()
    end
    eq(hover(7), true)
    eq(hover(9), false)
    map.id = continent
    map:OnMapChanged()
    eq(v.pool[1], first)
    checkSize(first, 12)
    if forever then checkSize(v.pool[3], 12) end -- Indexed flight after the two live nodes.
    eq(hover(5), true)
    eq(hover(7), false)
    canvas:SetScale(1)
    map:OnCanvasScaleChanged()
    eq(first:GetScale(), 1)
    eq(first.point[4], 100)
    eq(first.point[5], -100)
    eq(hover(7), false)
    local info = g.C_Map.GetMapInfo
    g.C_Map.GetMapInfo = function() return { mapType = secret } end
    M.refreshTravel()
    checkSize(first, 16)
    g.C_Map.GetMapInfo = nil
    M.refreshTravel()
    checkSize(first, 16)
    g.C_Map.GetMapInfo = info
    g.Enum.UIMapType.Continent = nil
    M.refreshTravel()
    checkSize(first, 16)
    g.Enum.UIMapType.Continent = 2
    M.refreshTravel()
    checkSize(first, 12)
    map.id = wet
    map:OnMapChanged()
    checkSize(first, 16)
    eq(hover(7), true)
    faction = "Horde"
    s.fire("TAXI_NODE_STATUS_CHANGED")
    eq(first.position.name, E.Widgets.GlyphText("flight") .. " · Camp")
    eq(#v.travel, 2)
    faction = secret
    s.fire("TAXI_NODE_STATUS_CHANGED")
    eq(#v.travel, 1)
    faction, nodes = "Alliance", {}
    s.fire("TAXI_NODE_STATUS_CHANGED")
    eq(#v.travel, forever and 1 or 0)
    if forever then eq(first.position.name, E.Widgets.GlyphText("flight") .. " · Area 150") end
    -- A retired station can share the exact spot of the one in service.
    local southshore = site("Southshore", 0.49442, 0.52101, 14, 2)
    local retired = site("zzOLDRiverglades, Farholde Keep", 0.49442, 0.52101, 3207, 2)
    map.id = forever and 1424 or 25
    for _, order in ipairs({ { southshore, retired }, { retired, southshore } }) do
        nodes = order
        map:OnMapChanged()
        eq(#v.travel, 1)
        eq(first.position.name, E.Widgets.GlyphText("flight") .. " · Southshore")
    end
    nodes = { retired }
    s.fire("TAXI_NODE_STATUS_CHANGED")
    eq(#v.travel, forever and 1 or 0)
    if forever then eq(first.position.name, E.Widgets.GlyphText("flight") .. " · Area 271") end
    local function stations(...)
        map:OnMapChanged()
        eq(#v.travel, select("#", ...))
        for i, name in ipairs({ ... }) do
            eq(v.travel[i].name, E.Widgets.GlyphText("flight") .. " · " .. name)
        end
    end
    -- The Eastern Plaguelands towers can only be learned on Retail.
    map.id = forever and 1423 or 23
    nodes = { site("Plaguewood", 0.2, 0.3, 84, 0), site("Northpass", 0.5, 0.2, 85, 0),
        site("Eastwall", 0.6, 0.4, 86, 0), site("Crown Guard", 0.35, 0.7, 87, 0),
        site("Light's Hope", 0.71699, 0.49555, 67, 2) }
    if forever then stations("Light's Hope")
    else stations("Plaguewood", "Northpass", "Eastwall", "Crown Guard", "Light's Hope") end
    -- Only druids can fly from Nighthaven, each from their own faction's stop.
    map.id = forever and 1450 or 80
    nodes = { site("Nighthaven A", 0.44, 0.45, 62, 2), site("Nighthaven H", 0.45, 0.46, 63, 1),
        site("Moonglade A", 0.47912, 0.6711, 49, 2), site("Moonglade H", 0.3215, 0.66335, 69, 1) }
    local unitClass, class = g.UnitClass, "PRIEST"
    g.UnitClass = function() return "Class", class end
    stations("Moonglade A")
    class = "DRUID"
    stations("Nighthaven A", "Moonglade A")
    faction = "Horde"
    stations("Nighthaven H", "Moonglade H")
    class = secret
    stations("Moonglade H")
    g.UnitClass = nil
    stations("Moonglade H")
    g.UnitClass, faction = unitClass, "Alliance"
    map.id, nodes = wet, {}
    map:OnMapChanged()
    s.clickButton(options.scopes[2])
    s.clickButton(rows[1].toggle)
    eq(M.active, false)
    eq(rows[1].path:IsVisible(), true)
    s.clickButton(rows[1].reset)
    eq(M.travel.flight, true)
    E.Undo()
    eq(M.active, false)
    reads = taxiReads
    s.clickButton(rows[4].toggle)
    eq(#v.travel, 3)
    eq(first.kind, "crossing")
    eq(first.glyph.coords[1], 0.75)
    eq(first.position.name, E.Widgets.GlyphText("crossing") .. " · Bridge")
    eq(v.pool[2].position.name, E.Widgets.GlyphText("crossing") .. " · Area 45")
    eq(v.pool[3].position.name, E.Widgets.GlyphText("crossing") .. " · Area 38")
    s.clickButton(rows[4].toggle)
    s.clickButton(rows[3].toggle)
    eq(#v.travel, forever and 2 or 1)
    eq(first.kind, "boat")
    eq(first.glyph.coords[1], 0.5)
    eq(poiReads, forever and 0 or 1)
    eq(taxiReads, reads)
    s.clickButton(rows[3].toggle)
    s.clickButton(rows[2].toggle)
    if forever then
        eq(#v.travel, 0)
        map.id = 1438
        map:OnMapChanged()
    end
    eq(#v.travel, 1)
    eq(first.kind, "portal")
    eq(first.glyph.coords[1], 0.25)
    eq(first.position.name, E.Widgets.GlyphText("portal") .. (forever and " · Area 1657" or " · Gate"))
    if not forever then
        pois = secret
        s.fire("AREA_POIS_UPDATED")
        eq(first:IsShown(), false)
        pois = { 6014 }
        s.fire("AREA_POIS_UPDATED")
        eq(first:IsShown(), true)
    end
    -- Exercise the same map with every layer enabled, then reuse the pool
    -- for a single portal and the player's own editor and guidance.
    nodes = { site("Village", 0.58, 0.94, 27, 2) }
    pois = { 5874, 6014 }
    map.flightLevel = 2018
    for _, i in ipairs({ 1, 3, 4 }) do s.clickButton(rows[i].toggle) end
    local counts = {}
    for i, point in ipairs(v.travel) do
        eq(v.pool[i].kind, point.kind)
        eq(v.pool[i].position, point)
        eq(v.pool[i].glyph:GetWidth(), 16)
        eq(v.pool[i]:GetFrameLevel(), map.flightLevel)
        counts[point.kind] = (counts[point.kind] or 0) + 1
    end
    eq(counts.flight, 1)
    eq(counts.boat, 1)
    eq(counts.portal, 1)
    eq(counts.crossing, forever and 1 or 3)
    for _, i in ipairs({ 1, 3, 4 }) do s.clickButton(rows[i].toggle) end
    eq(first.kind, "portal")
    eq(v.pool[2].position, nil)
    eq(v.pool[2]:IsShown(), false)
    options:Hide()
    s.mouseFocus = scroll
    map.x, map.y = first.position.x, first.position.y
    E.Edit(M, "account", "pins", true)
    local opened, saved
    local open = M.open
    M.open = function(p, edit) opened, saved = p, edit end
    s.fire("GLOBAL_MOUSE_DOWN", "MiddleButton")
    eq(saved, false)
    eq(opened.name, nil)
    assert(M.change(nil, opened, "Mine"))
    s.fire("GLOBAL_MOUSE_DOWN", "MiddleButton")
    eq(saved, true)
    eq(opened.name, "Mine")
    M.open = open
    -- The readout adds the drawn symbol. The saved pin keeps a plain name.
    local W = E.Widgets
    eq(v.info.label.text, W.GlyphText("EkoMaps") .. " · Mine")
    eq(v.pool[2].position, M.places()[1])
    eq(M.places()[1].name, "Mine")
    eq(E.Profiles.get(E.db, E.context, M.name, "account", "places")[1].name, "Mine")
    E.Edit(M, "account", "navigation", true)
    M.navigate({ id = map.id, x = map.x, y = map.y, name = "Destination" })
    eq(v.info.label.text, W.GlyphText("compass", W.warning) .. " · Destination")
    eq(v.pool[3].glyph.vertex[1], W.warning[1])
    eq(M.destination.name, "Destination")
    eq(M.destinationLabel, "Destination")
    eq(v.pool[3]:GetFrameLevel(), 3201)
    checkSize(v.pool[3], 24)
    E.Edit(M, "character", "portal", false)
    eq(first.glyph.texture, E.Widgets.sheet)
    checkSize(first, 24)
    eq(first:GetFrameLevel(), 3200)
    -- A travel marker reusing a personal pin must shed its waypoint level
    -- even when the map cannot supply a usable flight point level.
    map.flightLevel = secret
    E.Edit(M, "character", "flight", true)
    eq(first.kind, "flight")
    eq(first:GetFrameLevel(), canvas:GetFrameLevel()+1)
    eq(v.pool[2]:GetFrameLevel(), 3200)
    map.flightLevel = 2017
    M.refreshTravel()
    eq(first:GetFrameLevel(), map.flightLevel)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(first:IsShown(), true)
    reads = taxiReads
    s.fire("TAXI_NODE_STATUS_CHANGED")
    eq(taxiReads > reads, true)
    eq(first:IsShown(), true)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    map:Hide()
    reads = taxiReads
    s.fire("TAXI_NODE_STATUS_CHANGED")
    eq(taxiReads, reads)
    g.C_TaxiMap = nil
    map:Show()
    eq(#v.travel, forever and 1 or 0)
    M:Disable()
    eq(next(M.events.events), nil)
    eq(v.root.handlers.OnUpdate, nil)
    eq(first.position, nil)
    eq(#E.Diagnostics.List(), 0)
end
