local setup = dofile("tests/maps/map.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local map, _, canvas = setup(s)
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local east, west = forever and 1415 or 13, forever and 1414 or 12
    local wet = forever and 1437 or 56
    local secret, sources, reads = {}, {}, {}
    local areas = { [150] = "Menethil", [271] = "Southshore", [442] = "Auberdine", [513] = "Theramore" }
    g.issecretvalue = function(value) return value == secret end
    g.Enum.UIMapType = { Continent = 2, Zone = 3 }
    g.C_Map.GetMapInfo = function(id)
        return { name = "Map " .. id, mapType = (id == east or id == west) and 2 or 3 }
    end
    g.C_Map.GetAreaInfo = function(area) return areas[area] or tostring(area) end
    g.C_AreaPoiInfo.GetAreaPOIForMap = function(id)
        reads[id] = (reads[id] or 0) + 1
        return sources[id] or {}
    end
    local function site(name, x, y)
        return { name = name, position = g.CreateVector2D(x, y) }
    end
    g.C_AreaPoiInfo.GetAreaPOIInfo = function(id, poi)
        if poi == 5874 then return site(id == east and "Continent" or "Theramore", 0.0646, 0.6229) end
        if poi == 5875 then return site("Howling Fjord", 0.0452, 0.5667) end
        if poi == 5878 then return site("Valiance Keep", 0.1823, 0.2574) end
        if poi == 5873 then return site("Menethil", 0.7156, 0.5630) end
        if poi == 5881 then return site("Hidden", secret, 0.4) end
        if poi == 6014 then return site("Portal", 0.4, 0.4) end
    end
    local prefix = E.Widgets.GlyphText("boat") .. " · "
    local function switch(id, n)
        map.id = id
        map:OnMapChanged()
        eq(#M.view.travel, n)
        for _, p in ipairs(M.view.travel) do
            eq(p.id, id)
            eq(p.kind, "boat")
            -- Some client fonts render the arrow as a missing-glyph box.
            eq(p.name:find("→", 1, true), nil)
        end
    end
    local function hover(label, x, y)
        for _, p in ipairs(M.view.travel) do
            if p.name == prefix .. label then
                eq(math.abs(p.x-x) < 0.0001, true)
                eq(math.abs(p.y-y) < 0.0001, true)
                map.x, map.y = p.x, p.y
                M.view.root.handlers.OnUpdate(M.view.root, 0.2)
                eq(M.view.info.label.text, p.name)
                return
            end
        end
        error("Missing harbor " .. label)
    end

    s.fire("PLAYER_LOGIN")
    map.id = east
    map:Show()
    eq(next(reads), nil)
    E.Edit(M, "account", "boat", true)
    if forever then
        switch(east, 5)
        local fromMenethil = M.L.boatStops:format("Southshore", "Auberdine")
        local fromSouthshore = M.L.boatStops:format("Auberdine", "Menethil")
        local fromAuberdine = M.L.boatStops:format("Menethil", "Southshore")
        if g.GetLocale() == "enUS" then eq(fromMenethil, "Southshore, then Auberdine") end
        hover("Theramore\n" .. prefix .. fromMenethil, 0.471035, 0.480425)
        hover(fromSouthshore, 0.47031, 0.36517)
        switch(west, 7)
        hover("702\n" .. prefix .. fromAuberdine .. "\n" .. prefix .. "17203", 0.44089, 0.25612)
        switch(wet, 2)
        hover("Theramore", 0.04745, 0.63757)
        hover(fromMenethil, 0.04486, 0.56655)
        areas[442] = secret
        switch(wet, 2)
        hover("Southshore", 0.04486, 0.56655)
        areas[442] = "Auberdine"
        switch(1424, 1)
        hover(fromSouthshore, 0.50669, 0.70435)
        switch(1439, 3)
        hover(fromAuberdine, 0.32345, 0.44132)
        eq(next(reads), nil)
    else
        eq(#M.view.travel, 0)
        sources[56] = { 5874, 5875, 5875, 6014, secret }
        sources[84] = { 5878, 6014 }
        sources[210] = { 5881 }
        sources[70] = { 5873 }
        switch(east, 2)
        hover("Theramore\n" .. prefix .. "Howling Fjord", 0.47011, 0.58253)
        hover("Valiance Keep", 0.4215, 0.7450)
        eq(reads[70], nil)
        local before = reads[56]
        canvas:SetScale(2)
        map:OnCanvasScaleChanged()
        canvas:SetSize(800, 400)
        eq(reads[56], before)
        sources[56], sources[84] = { 5874 }, secret
        s.fire("AREA_POIS_UPDATED")
        eq(#M.view.travel, 1)
        hover("Theramore", 0.47107, 0.58532)
        sources[east] = { 5874 }
        s.fire("AREA_POIS_UPDATED")
        eq(#M.view.travel, 1)
        hover("Continent", 0.0646, 0.6229)
        sources[east], sources[56] = {}, { 5874, 5875 }
        switch(wet, 2)
        hover("Theramore", 0.0646, 0.6229)
        switch(west, 1)
        hover("Menethil", 0.59235, 0.66494)
        E.Edit(M, "account", "portal", true)
    end
    -- Place a flight master five units east of the first harbor. The
    -- symbols and their hover areas should separate, even after pool reuse.
    canvas:SetScale(1)
    map.id = east
    map:OnMapChanged()
    local dock = M.view.travel[1]
    local width = canvas:GetWidth()
    g.Enum.FlightPathFaction = { Neutral = 0, Horde = 1, Alliance = 2 }
    g.UnitFactionGroup = function() return "Neutral" end
    g.C_TaxiMap = { GetTaxiNodesForMap = function()
        local wing = site("Wing", dock.x+5/width, dock.y)
        wing.nodeID, wing.faction = 99999, 0
        return { wing }
    end }
    E.Edit(M, "account", "flight", true)
    local wing, ship
    for _, frame in ipairs(M.view.pool) do
        if frame.position and frame.position.name == dock.name then ship = frame end
        if frame.position and frame.position.name == E.Widgets.GlyphText("flight") .. " · Wing" then wing = frame end
    end
    eq(ship.glyph:GetWidth(), 12)
    eq(math.abs(wing.point[4]-ship.point[4]-14) < 0.001, true)
    eq(ship.position.x, dock.x)
    map.x, map.y = ship.point[4]/width, dock.y
    M.view.root.handlers.OnUpdate(M.view.root, 0.2)
    eq(M.view.info.label.text, dock.name)
    map.x = wing.position.x
    M.view.root.handlers.OnUpdate(M.view.root, 0.2)
    eq(M.view.info.label.text, wing.position.name)
    canvas:SetScale(4)
    map:OnCanvasScaleChanged()
    eq(ship.point[4], width*dock.x*4)
    canvas:SetScale(1)
    map:OnCanvasScaleChanged()
    eq(math.abs(wing.point[4]-ship.point[4]-14) < 0.001, true)
    E.Edit(M, "account", "flight", false)
    eq(M.view.pool[1].point[4], width*dock.x)
    E.Edit(M, "character", "boat", false)
    eq(M.view.pool[1]:IsShown(), false)
    local before = reads[56]
    map.id = east
    map:OnMapChanged()
    s.fire("AREA_POIS_UPDATED")
    eq(reads[56], before)
    eq(#E.Diagnostics.List(), 0)
end
