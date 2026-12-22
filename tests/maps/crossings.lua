local setup = dofile("tests/maps/map.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local map, scroll, canvas = setup(s)
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local wet, arathi, loch = forever and 1437 or 56, forever and 1417 or 14, forever and 1432 or 48
    local index = M.travelData()
    local count = 0
    for id, entries in pairs(index) do
        for _, entry in ipairs(entries) do
            if entry[1] == "crossing" then
                count = count+1
                local reverse = false
                for _, other in ipairs(index[entry.targetMap]) do
                    if other.targetMap == id then reverse = true break end
                end
                assert(reverse and entry.targetMap ~= id)
            else
                eq(entry.targetMap, nil)
            end
        end
    end
    eq(count, forever and 88 or 64)
    local secret, unavailable = {}, nil
    g.issecretvalue = function(value) return value == secret end
    g.Enum.UIMapType = { Continent = 2, Zone = 3 }
    g.MapCanvasMixin = { MouseAction = { Up = 1, Down = 2, Click = 3 } }
    g.C_Map.GetMapInfo = function(id) return { mapType = id == unavailable and secret or 3 } end
    g.C_Map.GetAreaInfo = function(id) return "Area " .. id end
    g.C_Map.GetMapLinksForMap = function(id)
        if id ~= wet then return {} end
        return { { name = "Bridge", linkedUiMapID = arathi, areaPoiID = 123, position = g.CreateVector2D(0.4, 0.6) } }
    end
    local clicks, pins, calls, registrations = nil, nil, 0, 0
    function map:AddCanvasClickHandler(handler, priority)
        eq(priority, -1)
        eq(clicks, nil)
        clicks, registrations = handler, registrations+1
    end
    function map:RemoveCanvasClickHandler(handler, priority)
        eq(priority, -1)
        eq(clicks, handler)
        clicks = nil
    end
    function map:AddGlobalPinMouseActionHandler(handler, priority)
        eq(priority, -1)
        eq(pins, nil)
        pins = handler
    end
    function map:RemoveGlobalPinMouseActionHandler(handler, priority)
        eq(priority, -1)
        eq(pins, handler)
        pins = nil
    end
    function map:SetMapID(id)
        calls = calls+1
        if self.decline then return end
        self.id = id
        self:OnMapChanged()
    end
    map.id, map.x, map.y = wet, 0.511, 0.081
    s.fire("PLAYER_LOGIN")
    map:Show()
    eq(clicks, nil)
    eq(pins, nil)
    E.Edit(M, "account", "crossing", true)
    local v = M.view
    local function click(button)
        return clicks(map, button or "LeftButton", map.x, map.y)
    end
    local function readout()
        v.root.handlers.OnUpdate(v.root, 0.2)
        return v.info.label.text
    end
    eq(M.events.events.GLOBAL_MOUSE_DOWN, nil)
    eq(readout(), E.Widgets.GlyphText("crossing") .. " · Area 45")
    assert(not click("RightButton") and not click("MiddleButton") and not click(secret))
    s.modified = true
    assert(not click())
    s.modified, s.cursor = false, "item"
    assert(not click())
    s.cursor = secret
    assert(not click())
    s.cursor, s.covered = nil, true
    assert(not click())
    s.covered, map.protected = false, true
    assert(not click())
    map.protected, map.forbidden = false, true
    assert(not click())
    map.forbidden, map.id = false, loch
    assert(not click())
    map.id, unavailable = wet, arathi
    assert(not click())
    map:OnMapChanged()
    eq(readout(), E.Widgets.GlyphText("crossing") .. " · Area 45")
    unavailable = nil
    map:OnMapChanged()
    canvas:SetScale(2)
    map:OnCanvasScaleChanged()
    map.x = 0.511 + 9/2000
    assert(not click())
    map.x = 0.511 + 7/2000
    eq(calls, 0)
    map.decline = true
    assert(not click())
    eq(calls, 1)
    map.decline = false
    eq(click(), true)
    eq(map.id, arathi)
    local function back()
        for _, p in ipairs(v.travel) do
            if p.targetMap == wet then
                map.x, map.y = p.x, p.y
                eq(click(), true)
                eq(map.id, wet)
                return
            end
        end
        error("Missing return crossing")
    end
    back()
    map.x, map.y = 0.503, 0.804
    eq(click(), true)
    eq(map.id, loch)
    back()
    eq(registrations, 1)
    -- Native links receive pin actions instead of canvas clicks.
    local pin = g.CreateFrame("Button", nil, canvas)
    function pin:GetMap() return map end
    function pin:GetLinkedUIMapID() return self.target end
    pin.pinTemplate, pin.target, pin.poiInfo = "OtherPinTemplate", arathi, { areaPoiID = 123 }
    map.x, map.y, s.mouseFocus = 0.4, 0.6, pin
    assert(not pins(map, 3, "LeftButton"))
    pin.pinTemplate, pin.target = "MapLinkPinTemplate", loch
    assert(not pins(map, 3, "LeftButton"))
    pin.target, pin.poiInfo.areaPoiID = arathi, 77
    assert(not pins(map, 3, "LeftButton"))
    pin.poiInfo.areaPoiID, pin.protected = 123, true
    assert(not pins(map, 3, "LeftButton"))
    pin.protected = false
    eq(readout(), E.Widgets.GlyphText("crossing") .. " · Bridge")
    assert(not pins(map, 1, "LeftButton") and not pins(map, 2, "LeftButton"))
    assert(not pins(map, 3, "RightButton"))
    eq(pins(map, 3, "LeftButton"), true)
    eq(map.id, arathi)
    s.mouseFocus = scroll
    back()
    E.Edit(M, "account", "pins", true)
    assert(M.change(nil, M.point(wet, map.x, map.y), "My pin"))
    eq(readout(), E.Widgets.GlyphText("EkoMaps") .. " · My pin")
    assert(not click())
    map.x, map.y = 0.503, 0.804
    local stale = clicks
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    assert(not stale(map, "LeftButton", map.x, map.y))
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    map:Hide()
    eq(clicks, nil)
    eq(pins, nil)
    assert(not stale(map, "LeftButton", map.x, map.y))
    map:Show()
    E.Edit(M, "character", "crossing", false)
    eq(clicks, nil)
    eq(pins, nil)
    E.Undo()
    eq(#E.Diagnostics.List(), 0)
    s.fire("ADDON_ACTION_BLOCKED", M.name, "WorldMapFrame:SetMapID()")
    eq(readout(), E.Widgets.GlyphText("crossing") .. " · Area 38")
    assert(not click())
    M:Disable()
    eq(clicks, nil)
    eq(pins, nil)
    eq(E.Diagnostics.List()[1].module, M.name)
    eq(E.Diagnostics.List()[1].feature, "SetMapID")
end
