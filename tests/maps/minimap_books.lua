local setup, minimap = dofile("tests/maps/map.lua"), dofile("tests/maps/minimap.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local map = setup(s)
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local W, L = E.Widgets, M.L
    local t = minimap(s, M)
    g.Enum.UIMapType = { Continent = 2, Zone = 3 }
    g.C_Map.GetMapInfo = function() return { mapType = 3, name = "Map" } end
    g.C_Map.GetAreaInfo = function(id) return "Area " .. id end
    local side, class = "Alliance", "HUNTER"
    g.UnitFactionGroup = function() return side end
    g.UnitClass = function() return "Class", class end
    local function set(key, value) E.Edit(M, "account", key, value) end
    s.fire("PLAYER_LOGIN")
    if not forever then
        -- Retail has no local services, entrances or books to add.
        s.zone, s.player[1455] = 1455, { 0.5, 0.5 }
        for _, key in ipairs({ "mailbox", "dungeon", "book" }) do set(key, true) end
        eq(M.travel, nil)
        eq(t.layer(), nil)
        return
    end

    -- Wetlands: one library book and one dungeon entrance.
    local item, quest, carried, title, requests, completed = 209848, 78146, 0, nil, 0, false
    g.C_Item.GetItemCount = function(id) return id == item and carried or 0 end
    g.C_Item.GetItemInfo = function(id)
        eq(id, item)
        requests = requests+1
        return title
    end
    g.C_QuestLog = { IsQuestFlaggedCompleted = function(id) return id == quest and completed end }
    g.GetRealZoneText = function(id) return "Instance " .. id end
    s.zone, s.player[1437] = 1437, { 0.33574, 0.47967-0.04 }
    local events = setmetatable({}, { __index = function(_, name) return M.events.events[name] end })
    set("book", true)
    -- The world map stays closed and no title is requested before a hover.
    eq(map:IsVisible(), false)
    eq(t.icons(), 1)
    local book = t.at(0, -20)
    eq(book.kind, "book")
    eq(requests, 0)
    eq(events.QUEST_TURNED_IN, true)
    eq(events.BAG_UPDATE_DELAYED, true)
    eq(events.GET_ITEM_INFO_RECEIVED, nil)
    local place = "33.6, 48.0"
    local glyph = W.GlyphText("book") .. " · "
    eq(t.hover(0, -20), glyph .. place .. "\n" .. L.bookAt78146)
    eq(requests, 1)
    eq(events.GET_ITEM_INFO_RECEIVED, true)
    t.hover(0, -20)
    eq(requests, 1)

    -- With both maps open each keeps its own pending title.
    map.id, map.x, map.y = 1437, 0.33574, 0.47967
    map:Show()
    local v = M.view
    eq(#v.travel, 1)
    eq(requests, 2)
    title = "Lost Scroll"
    s.fire("GET_ITEM_INFO_RECEIVED", 1, true)
    eq(events.GET_ITEM_INFO_RECEIVED, true)
    s.fire("GET_ITEM_INFO_RECEIVED", item, true)
    eq(requests, 4)
    eq(events.GET_ITEM_INFO_RECEIVED, nil)
    local named = glyph .. "Lost Scroll · " .. place .. "\n" .. L.bookAt78146
    eq(t.hover(0, -20), named)
    eq(v.info.label.text, named)

    -- Closing either one leaves the other's listeners in place.
    map:Hide()
    eq(events.QUEST_TURNED_IN, true)
    set("minimapIcons", false)
    eq(events.QUEST_TURNED_IN, nil)
    map:Show()
    eq(events.QUEST_TURNED_IN, true)
    set("minimapIcons", true)
    eq(events.QUEST_TURNED_IN, true)

    -- Picking a copy up hides it on both, also while the world map is closed
    -- for combat. Losing it brings it back.
    carried = 1
    s.fire("BAG_UPDATE_DELAYED")
    eq(#v.travel, 0)
    eq(t.icons(), 0)
    carried = 0
    s.fire("BAG_UPDATE_DELAYED")
    eq(#v.travel, 1)
    eq(t.icons(), 1)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(v.travel, nil)
    eq(events.BAG_UPDATE_DELAYED, true)
    carried = 1
    s.fire("BAG_UPDATE_DELAYED")
    eq(t.icons(), 0)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(#v.travel, 0)

    -- The maps can show different zones. A book on either one is enough.
    carried = 0
    s.fire("BAG_UPDATE_DELAYED")
    map.id = 23
    map:OnMapChanged()
    eq(#v.travel, 0)
    eq(events.QUEST_TURNED_IN, true)
    s.zone, map.id = 23, 1437
    s.fire("ZONE_CHANGED_NEW_AREA")
    map:OnMapChanged()
    eq(t.icons(), 0)
    eq(#v.travel, 1)
    eq(events.QUEST_TURNED_IN, true)
    s.zone = 1437
    s.fire("ZONE_CHANGED_NEW_AREA")
    eq(t.icons(), 1)
    carried = 1
    s.fire("BAG_UPDATE_DELAYED")

    -- With the filter off, both say how far this character got.
    set("hideCollected", false)
    eq(#v.travel, 1)
    eq(t.hover(0, -20), glyph .. "Lost Scroll · " .. place .. "\n" .. L.bookAt78146 .. "\n" .. L.bookCollected)
    completed = true
    s.fire("QUEST_TURNED_IN", quest)
    eq(t.hover(0, -20):match("[^\n]+$"), L.bookCompleted)
    eq(v.info.line.label.text, L.bookCompleted)
    eq(events.BAG_UPDATE_DELAYED, nil)
    set("hideCollected", true)
    eq(t.icons(), 0)
    completed, carried = false, 0
    set("book", false)
    eq(next(M.events.events), nil)
    map:Hide()

    set("dungeon", true)
    s.player[1437] = { 0.478, 0.563 }
    s.fire("MINIMAP_UPDATE_ZOOM")
    eq(t.icons(), 1)
    eq(t.at(0, 0).kind, "dungeon")
    eq(t.hover(0, 0), W.GlyphText("dungeon") .. " · Instance 2998")
    set("dungeon", false)

    -- Services keep the side and class filters.
    s.zone = 1455
    s.player[1455], s.yards = { 0.5, 0.5 }, 5000
    set("classtrainer", true)
    local function snapshot()
        local points = {}
        for _, p in ipairs(M.travelPoints(1455)) do points[#points+1] = p.name end
        return #points
    end
    local hunters = t.icons()
    eq(hunters > 0, true)
    eq(hunters, snapshot())
    class = "PRIEST"
    M.refreshIcons()
    eq(t.icons(), snapshot())
    eq(t.icons() ~= hunters, true)
    side = "Horde"
    M.refreshIcons()
    eq(t.icons(), snapshot())
    side, class = "Alliance", "HUNTER"

    -- A dense city. Every service in one list, a few of them close by. A step
    -- reads the position once and touches only frames inside the view.
    for _, key in ipairs(M.serviceKinds) do
        if key ~= "classtrainer" then set(key, true) end
    end
    local total = snapshot()
    eq(total > 60, true)
    s.yards = 40
    s.fire("MINIMAP_UPDATE_ZOOM")
    local layer, moved, created, reads = t.layer(), 0, 0, 0
    local count = t.icons()
    eq(count < total/2, true)
    for _, frame in ipairs(layer.children) do
        frame.SetPoint = function(self, ...)
            moved = moved+1
            self.point = { ... }
        end
    end
    local create, position = g.CreateFrame, g.C_Map.GetPlayerMapPosition
    local lists, points = 0, M.travelPoints
    M.travelPoints = function(id) lists = lists+1 return points(id) end
    g.CreateFrame = function(...) created = created+1 return create(...) end
    g.C_Map.GetPlayerMapPosition = function(...) reads = reads+1 return position(...) end
    s.fire("PLAYER_STARTED_MOVING")
    moved, reads = 0, 0
    local bound = 0
    for step = 1, 100 do
        s.player[1455] = { 0.5+step/1000, 0.5 }
        t.tick()
        bound = bound+t.icons()
    end
    eq(reads, 100)
    eq(moved <= bound and moved > 0, true)
    -- The first map drew every service at once, so a walk needs no new frame.
    eq(created, 0)
    eq(lists, 0)
    -- Moving without a change of place touches nothing.
    moved = 0
    t.tick()
    eq(moved, 0)
    s.fire("PLAYER_STOPPED_MOVING")
    eq(layer.handlers.OnUpdate, nil)
    g.CreateFrame, g.C_Map.GetPlayerMapPosition, M.travelPoints = create, position, points
    M:Disable()
    eq(t.icons(), 0)
    eq(next(M.events.events), nil)
    eq(next(layer.events), nil)
    eq(#E.Diagnostics.List(), 0)
    eq(#s.errors, 0)

    -- The minimap needs no world map at all.
    local alone = newClient()
    setup(alone).forbidden = true
    local E2, M2 = alone.load(true), alone.loadAddon("EkoMaps")
    local t2 = minimap(alone, M2)
    alone.env.C_QuestLog, alone.env.C_Item.GetItemCount = g.C_QuestLog, g.C_Item.GetItemCount
    alone.zone, alone.player[1437] = 1437, { 0.33574, 0.47967 }
    alone.fire("PLAYER_LOGIN")
    E2.Edit(M2, "account", "book", true)
    eq(M2.view, nil)
    eq(t2.icons(), 1)
    alone.fire("UI_SCALE_CHANGED")
    eq(M2.events.events.QUEST_TURNED_IN, true)
    eq(t2.icons(), 1)
end
