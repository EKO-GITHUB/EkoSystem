local setup = dofile("tests/maps/map.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local map, _, canvas = setup(s)
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local queries, names, credit, hidden = 0, 0, {}, {}
    local title
    g.issecretvalue = function(value) return value == hidden end
    g.C_QuestLog = { IsQuestFlaggedCompleted = function(id)
        queries = queries+1
        return credit[id]
    end }
    g.C_Item.GetItemInfo = function(id)
        names = names+1
        eq(id, 209848)
        return title
    end
    g.Enum.UIMapType = { Continent=2, Zone=3 }
    g.C_Map.GetMapInfo = function(id)
        return { name="Map", mapType=(id == 1414 or id == 1415) and 2 or 3 }
    end
    map.id, map.x, map.y = 1437, 0.33574, 0.47967
    s.fire("PLAYER_LOGIN")
    map:Show()
    eq(M.world, false)
    eq(queries+names, 0)
    eq(M.events.events.QUEST_TURNED_IN, nil)
    eq(#M.subpage.options, forever and 7 or 4)
    if not forever then
        eq(M.books, nil)
        E.Edit(M, "account", "book", true)
        eq(M.world, false)
        eq(M.travel, nil)
        eq(queries+names, 0)
        return
    end
    E.Widgets.ApplyFont(nil, 20)
    g.SlashCmdList.EKOMAPS("")
    local settings = g.EkoSystemOptions
    settings.search:SetText("EkoMaps " .. M.L.book)
    local result = settings.results[1]
    eq(result.result.key, "book")
    eq(result.icon.texture, E.Widgets.travelSheet)
    eq(result.icon.coords[3], 0.5)
    s.clickButton(result)
    local row = settings.rows[M.subpage][6]
    eq(row.value, false)
    eq(row.focus:IsVisible(), true)
    eq(settings.hint.text, M.L.bookHint)
    eq(row.title:GetUnboundedStringWidth() <= row.title:GetWidth(), true)
    s.clickButton(row.toggle)
    local v = M.view
    local book = v.pool[1]
    eq(M.travel.flight, nil)
    eq(#v.travel, 1)
    eq(book.kind, "book")
    eq(book:IsMouseEnabled(), false)
    eq(book:GetFrameLevel(), map.flightLevel)
    eq(book.glyph.texture, E.Widgets.travelSheet)
    eq(book.glyph.coords[3], 0.5)
    eq(book.glyph:GetWidth(), 16)
    eq(v.info.label.text, E.Widgets.GlyphText("book") .. " · 33.6, 48.0\n" .. M.L.bookAt78146)
    eq(names, 1)
    eq(M.events.events.GET_ITEM_INFO_RECEIVED, true)
    eq(M.events.events.QUEST_TURNED_IN, true)
    local reads = queries
    s.fire("QUEST_TURNED_IN", hidden)
    s.fire("QUEST_TURNED_IN", 78143)
    s.fire("GET_ITEM_INFO_RECEIVED", 209846, true)
    s.fire("GET_ITEM_INFO_RECEIVED", hidden, true)
    canvas:SetScale(2)
    map:OnCanvasScaleChanged()
    v.root.handlers.OnUpdate(v.root, 0.2)
    eq(names, 1)
    eq(queries, reads)
    title = "Die Schriftrollen · 卷轴"
    s.fire("GET_ITEM_INFO_RECEIVED", 209848, true)
    eq(names, 2)
    eq(M.events.events.GET_ITEM_INFO_RECEIVED, nil)
    eq(v.info.label.text, E.Widgets.GlyphText("book") .. " · " .. title .. " · 33.6, 48.0\n" .. M.L.bookAt78146)
    eq(queries, reads)
    credit[78146] = true
    s.fire("QUEST_TURNED_IN", 78146)
    eq(#v.travel, 0)
    eq(book:IsShown(), false)
    eq(v.info:IsShown(), false)
    eq(M.events.events.QUEST_TURNED_IN, nil)

    -- Restricted or missing data must leave a usable position and no stale title.
    credit[78146], title = hidden, hidden
    M.refreshTravel()
    eq(book:IsShown(), true)
    eq(v.info.label.text, E.Widgets.GlyphText("book") .. " · 33.6, 48.0\n" .. M.L.bookAt78146)
    s.fire("GET_ITEM_INFO_RECEIVED", 209848, false)
    eq(M.events.events.GET_ITEM_INFO_RECEIVED, nil)
    g.C_QuestLog, g.C_Item.GetItemInfo = nil, nil
    M.refreshTravel()
    eq(v.info.label.text, E.Widgets.GlyphText("book") .. " · 33.6, 48.0\n" .. M.L.bookAt78146)
    map:Hide()
    eq(M.events.events.QUEST_TURNED_IN, nil)
    eq(M.events.events.GET_ITEM_INFO_RECEIVED, nil)
    eq(book.position, nil)
    map.id, map.x, map.y = 1413, 0.45986, 0.36270
    g.C_Item.GetItemInfo = function(id)
        names = names+1
        return "Book " .. id
    end
    map:Show()
    eq(v.info.label.text, E.Widgets.GlyphText("book") .. " · Book 209846 · 46.0, 36.3\n" .. M.L.bookAt78143)

    -- Check both projections against the local quest and item pairs. Hover
    -- every book, including crowded ports and the two Blackrock markers.
    map.x, map.y = 0, 0
    canvas:SetScale(1)
    map:OnCanvasScaleChanged()
    g.UnitFactionGroup = function() return "Alliance" end
    g.C_Map.GetAreaInfo = function(id) return "Area " .. id end
    g.GetRealZoneText = function(id) return "Instance " .. id end
    for _, key in ipairs({ "flight", "boat", "crossing", "portal", "dungeon" }) do E.Edit(M, "account", key, true) end
    local zones, projected, localCount, maps = {}, {}, 0, 0
    for id, entries in pairs(M.books) do
        maps = maps+1
        map.id = id
        local before = names
        map:OnMapChanged()
        eq(names, before)
        local continent = id == 1414 or id == 1415
        local seen = continent and projected or zones
        if id == 1414 then eq(#entries, 13) end
        if id == 1415 then eq(#entries, 25) end
        if not continent then localCount = localCount+#entries end
        local count = 0
        for i, marker in ipairs(v.pool) do
            local p = marker.position
            if p and p.kind == "book" then
                count = count+1
                local quest, x, y, item = unpack(entries[count])
                eq(M.id(quest) and M.id(item), true)
                eq(seen[quest], nil)
                seen[quest] = item
                eq(p.x, x)
                eq(p.y, y)
                eq(marker.glyph:GetWidth(), continent and 12 or 16)
                map.x = x + marker.shiftX/canvas:GetWidth()
                map.y = y + marker.shiftY/canvas:GetHeight()
                for j = 1, i-1 do
                    local other = v.pool[j]
                    local dx = (other.position.x-map.x)*canvas:GetWidth()+other.shiftX
                    local dy = (other.position.y-map.y)*canvas:GetHeight()+other.shiftY
                    eq(math.max(math.abs(dx), math.abs(dy)) >= marker.radius*2, true)
                end
                v.root.handlers.OnUpdate(v.root, 0.2)
                local hint = M.L["bookAt" .. quest]
                eq(hint ~= nil and hint ~= "", true)
                eq(v.info.label.text, E.Widgets.GlyphText("book") .. " · Book " .. item .. " · " .. M.pair(p) .. "\n" .. hint)
                eq(v.info:GetHeight() >= v.info.label:GetStringHeight()+10, true)
            end
        end
        eq(count, #entries)
        map.x, map.y = 0, 0
    end
    eq(maps, 32)
    eq(localCount, 38)
    for quest, item in pairs(zones) do eq(projected[quest], item) end
    eq(zones[79535], 213165)
    eq(zones[79953], nil)
    eq(zones[81951], nil)
    s.loaded["Library Books"] = true
    eq(M:Hint(), M.L.conflict:format("Library Books"))
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(M.events.events.QUEST_TURNED_IN, nil)
    eq(book:IsShown(), false)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    E.Edit(M, "character", "book", false)
    eq(M.travel.book, nil)
    eq(M.events.events.QUEST_TURNED_IN, nil)
    eq(M.events.events.GET_ITEM_INFO_RECEIVED, nil)
    eq(M.travel.flight, true)
    eq(s.loaded["Library Books"], true)
    -- Extra fields on an old personal pin must not trigger item lookups
    -- or allow a hover to mutate the account profile.
    local pin = { id=1437, x=0.33574, y=0.47967, name="Mine", kind="book", item=209848 }
    E.Edit(M, "account", "places", { pin })
    E.Edit(M, "account", "pins", true)
    for _, key in ipairs({ "flight", "boat", "crossing", "portal", "dungeon" }) do E.Edit(M, "account", key, false) end
    map.id, map.x, map.y = pin.id, pin.x, pin.y
    local before = names
    map:OnMapChanged()
    eq(v.travel, nil)
    eq(v.info.label.text, E.Widgets.GlyphText("EkoMaps") .. " · Mine")
    eq(names, before)
    eq(pin.item, 209848)
    M:Disable()
    eq(next(M.events.events), nil)
    eq(#E.Diagnostics.List(), 0)
end
