local setup = dofile("tests/maps/map.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local map, _, canvas = setup(s)
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local L, reads, hidden, names = M.L, 0, {}, {}
    g.issecretvalue = function(value) return value == hidden end
    -- Instance names come from the client. A missing ID must never read the
    -- player's current zone instead.
    g.GetRealZoneText = function(id)
        reads = reads+1
        eq(M.id(id), true)
        if names[id] ~= nil then return names[id] or nil end
        return "Instance " .. id
    end
    g.Enum.UIMapType = { Continent=2, Zone=3 }
    g.C_Map.GetMapInfo = function(id)
        return { name="Map", mapType=(id == 1414 or id == 1415) and 2 or 3 }
    end
    g.C_Map.GetAreaInfo = function(id) return "Area " .. id end
    g.C_Item.GetItemInfo = function(id) return "Book " .. id end
    g.UnitFactionGroup = function() return "Alliance" end
    map.id, map.x, map.y = 1427, 0, 0
    s.fire("PLAYER_LOGIN")
    map:Show()
    eq(M.world, false)
    eq(reads, 0)
    if not forever then
        -- Retail already offers native entrance pins and a filter for them.
        eq(M.dungeons, nil)
        E.Edit(M, "account", "dungeon", true)
        eq(M.world, false)
        eq(M.travel, nil)
        eq(reads, 0)
        for _, option in ipairs(M.subpage.options) do eq(option.key ~= "dungeon", true) end
        return
    end

    E.Widgets.ApplyFont(nil, 20)
    g.SlashCmdList.EKOMAPS("")
    local settings = g.EkoSystemOptions
    settings.search:SetText("EkoMaps " .. L.dungeon)
    local result = settings.results[1]
    eq(result.result.key, "dungeon")
    eq(result.icon.texture, E.Widgets.travelSheet)
    eq(result.icon.coords[1], 0.25)
    eq(result.icon.coords[3], 0.5)
    s.clickButton(result)
    local row = settings.rows[M.subpage][5]
    eq(row.value, false)
    eq(row.focus:IsVisible(), true)
    eq(settings.hint.text, L.dungeonHint)
    eq(row.title:GetUnboundedStringWidth() <= row.title:GetWidth(), true)
    s.clickButton(row.toggle)
    local v = M.view
    local gate = v.pool[1]
    eq(M.travel.dungeon, true)
    eq(#v.travel, 1)
    eq(gate.kind, "dungeon")
    eq(gate:IsMouseEnabled(), false)
    eq(gate:GetFrameLevel(), map.flightLevel)
    eq(gate.glyph.texture, E.Widgets.travelSheet)
    eq(gate.glyph.coords[1], 0.25)
    eq(gate.glyph:GetWidth(), 16)
    eq(gate.shiftX, 0)
    eq(gate.shiftY, 0)

    local function hover(frame)
        local p = frame.position
        local zoom = canvas:GetScale()
        map.x = p.x + frame.shiftX/(canvas:GetWidth()*zoom)
        map.y = p.y + frame.shiftY/(canvas:GetHeight()*zoom)
        v.root.handlers.OnUpdate(v.root, 0.2)
        return v.info:IsShown() and v.info.label.text
    end
    local function title(ids)
        local lines = {}
        for i, id in ipairs(ids) do lines[i] = E.Widgets.GlyphText("dungeon") .. " · Instance " .. id end
        return table.concat(lines, "\n")
    end
    -- Every instance inside Blackrock Mountain gets a line. Zoom and hover
    -- reuse the snapshot without asking for names again.
    eq(hover(gate), title({ 230, 229 }))
    local before = reads
    canvas:SetScale(2)
    map:OnCanvasScaleChanged()
    eq(hover(gate), title({ 230, 229 }))
    eq(reads, before)
    canvas:SetScale(1)
    map:OnCanvasScaleChanged()

    -- Skip a missing or restricted name and keep the rest. Drop the marker
    -- when none is available, with no error or stale text.
    names[230] = hidden
    M.refreshTravel()
    eq(hover(gate), title({ 229 }))
    names[229] = false
    M.refreshTravel()
    eq(#v.travel, 0)
    eq(gate:IsShown(), false)
    names[230], names[229] = "", "bad|Hname"
    M.refreshTravel()
    eq(#v.travel, 0)
    local lookup = g.GetRealZoneText
    g.GetRealZoneText = nil
    M.refreshTravel()
    eq(#v.travel, 0)
    g.GetRealZoneText = function() error("Unavailable") end
    M.refreshTravel()
    eq(#v.travel, 0)
    g.GetRealZoneText, names = lookup, {}

    -- The zone crossing keeps its place on the same gate. Move only the
    -- entrance, and leave the crossing selectable at its own position.
    E.Edit(M, "account", "crossing", true)
    local crossing, entrance
    for _, frame in ipairs(v.pool) do
        local p = frame.position
        if p and p.kind == "dungeon" then entrance = frame end
        if p and p.targetMap == 1428 then crossing = frame end
    end
    eq(crossing.shiftX, 0)
    eq(crossing.shiftY, 0)
    eq(math.max(math.abs(entrance.shiftX), math.abs(entrance.shiftY)) >= 16, true)
    eq(hover(crossing), E.Widgets.GlyphText("crossing") .. " · Area 46")
    eq(hover(entrance), title({ 230, 229 }))
    eq(entrance.position.x, 0.348)

    -- Validate every record, then hover it among all other markers.
    for _, key in ipairs({ "flight", "boat", "portal", "book" }) do E.Edit(M, "account", key, true) end
    local maps, count, places = 0, 0, {}
    for id, entries in pairs(M.dungeons) do
        maps = maps+1
        eq(M.id(id), true)
        eq(id ~= 1414 and id ~= 1415, true)
        map.id = id
        map:OnMapChanged()
        local index = 0
        for i, frame in ipairs(v.pool) do
            local p = frame.position
            if p and (p.kind == "dungeon" or p.kind == "book") then
                for j = 1, i-1 do
                    local q = v.pool[j]
                    local dx = (q.position.x-p.x)*canvas:GetWidth() + q.shiftX-frame.shiftX
                    local dy = (q.position.y-p.y)*canvas:GetHeight() + q.shiftY-frame.shiftY
                    eq(math.max(math.abs(dx), math.abs(dy)) >= frame.radius*2, true)
                end
            end
            if p and p.kind == "dungeon" then
                index, count = index+1, count+1
                local entry = entries[index]
                eq(p.id, id)
                eq(p.x, entry[1])
                eq(p.y, entry[2])
                eq(p.x > 0 and p.x < 1 and p.y > 0 and p.y < 1, true)
                eq(#entry >= 3, true)
                for k = 3, #entry do
                    eq(M.id(entry[k]), true)
                    places[entry[k]] = (places[entry[k]] or 0)+1
                end
                eq(frame.glyph:GetWidth(), 16)
                eq(hover(frame), title({ unpack(entry, 3) }))
                eq(v.info:GetHeight() >= v.info.label:GetStringHeight()+10, true)
            end
        end
        eq(index, #entries)
        map.x, map.y = 0, 0
    end
    eq(maps, 28)
    eq(count, 37)
    -- One for each separate way in, or for a city and its zone.
    for id, total in pairs({ [230]=2, [229]=2, [429]=3, [329]=2, [189]=1, [70]=2, [2999]=2, [3052]=2, [3065]=1 }) do
        eq(places[id], total)
    end
    -- No announced opening for these raids. See the research notes.
    for _, id in ipairs({ 309, 409, 469, 509, 531, 533 }) do eq(places[id], nil) end

    -- Continents stay free of entrances, even with names available.
    for _, id in ipairs({ 1414, 1415 }) do
        map.id = id
        before = reads
        map:OnMapChanged()
        eq(reads, before)
        for _, p in ipairs(v.travel) do eq(p.kind ~= "dungeon", true) end
    end

    -- Account and Character stay independent. Off releases only this layer.
    for _, key in ipairs({ "flight", "boat", "crossing", "portal", "book" }) do E.Edit(M, "account", key, false) end
    map.id, map.x, map.y = 1453, 0.524, 0.7
    map:OnMapChanged()
    eq(#v.travel, 1)
    E.Edit(M, "character", "dungeon", false)
    eq(M.travel, nil)
    eq(gate:IsShown(), false)
    E.Undo()
    eq(M.travel.dungeon, true)
    eq(gate:IsShown(), true)
    -- A saved pin on the same spot wins on hover and keeps its full size.
    E.Edit(M, "account", "places", { { id=1453, x=0.524, y=0.7, name="Mine" } })
    E.Edit(M, "account", "pins", true)
    v.root.handlers.OnUpdate(v.root, 0.2)
    eq(v.info.label.text, E.Widgets.GlyphText("EkoMaps") .. " · Mine")
    eq(v.pool[2].glyph:GetWidth(), 24)
    E.Edit(M, "account", "pins", false)
    s.loaded.ForeverDungeonJournal = true
    eq(M:Hint(), L.conflict:format("DungeonJournal"))
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(gate:IsShown(), false)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(gate:IsShown(), true)
    map:Hide()
    eq(gate.position, nil)
    M:Disable()
    eq(next(M.events.events), nil)
    eq(#E.Diagnostics.List(), 0)
end
