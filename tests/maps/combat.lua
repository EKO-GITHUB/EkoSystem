local setup = dofile("tests/maps/map.lua")

-- The world map keeps drawing in combat. Only the player's own changes wait.
return function(newClient, eq, forever)
    local wet, arathi = forever and 1437 or 56, forever and 1417 or 14
    local function near(actual, expected)
        eq(math.abs(actual-expected) < 0.001, true)
    end

    -- One client with every feature on. The map itself can load later.
    local clients = {}
    local function client(before)
        local s = newClient()
        local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
        local t = { s = s, g = g, E = E, M = M, registered = 0, broken = 0, attempts = {} }
        clients[#clients+1] = t
        function t.load()
            local map, _, canvas = setup(s)
            t.map, t.canvas, t.art, t.writes = map, canvas, {}, 0
            local function child(parent, name, kind)
                local f = g.CreateFrame(kind or "Frame", nil, parent)
                parent[name] = f
                return f
            end
            -- Enough native art for the map style, with a recycled name.
            local border = child(map, "BorderFrame")
            child(map, "TitleCanvasSpacerFrame")
            for _, name in ipairs({ "NineSlice", "TitleContainer", "PortraitContainer" }) do
                local region = child(border, name)
                region:SetAlpha(0.6)
                t.art[#t.art+1] = region
                function region:SetAlpha(alpha)
                    if s.combat and t.refuse == "Skin" then
                        t.writes = t.writes+1
                        return t.deny("Texture:SetAlpha()")
                    end
                    self.alpha = alpha
                end
            end
            local nav = child(map, "NavBar")
            t.crumb = child(nav, "homeButton", "Button")
            t.crumb:SetSize(120, 30)
            child(t.crumb, "text", "FontString"):SetText("Wetlands")
            nav.navList = { t.crumb }
            g.Enum.UIMapType = { Continent = 2, Zone = 3 }
            g.MapCanvasMixin = { MouseAction = { Up = 1, Down = 2, Click = 3 } }
            g.C_Map.GetMapInfo = function(id) return { mapType = 3, name = "Zone " .. id } end
            g.C_Map.GetAreaInfo = function(id) return "Area " .. id end
            g.C_Map.GetMapLinksForMap = function() return {} end
            s.zone, s.player[wet], s.player[arathi] = wet, { 0.1, 0.2 }, nil
            map.id, map.x, map.y = wet, 0.511, 0.081
            -- Selecting a map acquires Blizzard's own pins again. That and the
            -- click registry must stay untouched by addons in combat. Count
            -- each violation, because EkoMaps catches errors from these calls.
            local function outside()
                if s.combat then t.broken = t.broken+1 end
            end
            function map:SetMapID(id)
                outside()
                self.id = id
                self:OnMapChanged()
            end
            function map:AddCanvasClickHandler(handler)
                outside()
                t.click, t.registered = handler, t.registered+1
            end
            function map:RemoveCanvasClickHandler()
                outside()
                t.click = nil
            end
            map.AddGlobalPinMouseActionHandler = outside
            map.RemoveGlobalPinMouseActionHandler = outside
            for _, key in ipairs({ "Scale", "Alpha", "Point" }) do
                local set = map["Set" .. key]
                t.attempts[key] = 0
                map["Set" .. key] = function(self, first, parent, ...)
                    -- Blizzard's own code can always place its panel.
                    if parent ~= "UIParent" then
                        if self.protected then t.broken = t.broken+1 end
                        if s.combat and t.refuse == key then
                            t.attempts[key] = t.attempts[key]+1
                            return t.deny("WorldMapFrame:Set" .. key .. "()")
                        end
                    end
                    set(self, first, parent == "UIParent" and g.UIParent or parent, ...)
                end
            end
        end
        function t.deny(action)
            if t.mode == "error" then error("refused") end
            s.fire("ADDON_ACTION_BLOCKED", M.name, t.mode == "unnamed" and "UNKNOWN()" or action)
        end
        function t.set(key, value) E.Edit(M, "account", key, value) end
        -- Blizzard places the panel at its usual spot on every opening.
        function t.open()
            t.map:Show()
            t.map:SetPoint("TOPLEFT", "UIParent", "TOPLEFT", 20/t.map:GetScale(), -64/t.map:GetScale())
        end
        function t.window(scale, alpha, left, top)
            near(t.map:GetScale(), scale)
            near(t.map:GetAlpha(), alpha)
            near(t.map:GetLeft()*scale, left)
            near(g.UIParent:GetHeight()-t.map:GetTop()*scale, top)
        end
        function t.saved() t.window(1.2, 0.8, 480, 270) end
        function t.native() t.window(1, 1, 20, 64) end
        -- Lockdown begins right after PLAYER_REGEN_DISABLED.
        function t.fight()
            s.fire("PLAYER_REGEN_DISABLED")
            s.combat = true
        end
        function t.peace()
            s.combat = false
            s.fire("PLAYER_REGEN_ENABLED")
        end
        function t.tools(enabled)
            local v = M.view
            for _, tool in ipairs({ v.button, v.gear, v.travelButton }) do eq(tool:IsEnabled(), enabled) end
            eq(v.dragArea:IsVisible(), enabled)
            eq(v.grip:IsVisible(), enabled)
        end
        function t.pins()
            local count = 0
            for _, pin in ipairs(M.view.pool) do if pin:IsVisible() then count = count+1 end end
            return count
        end
        function t.here()
            local v = M.view
            v.root.handlers.OnUpdate(v.root, 0.2)
            return v.headerCoords and v.numbers.here:GetText() or v.info.label.text
        end
        -- The style covers the native art, or the native art shows.
        function t.styled(on)
            eq(M.view.styled, on)
            for _, region in ipairs(t.art) do eq(region:GetAlpha(), on and 0 or 0.6) end
            local face = M.view.skin.faces[t.crumb]
            eq(face ~= nil and face:IsShown() and face.label.text == t.crumb.text.text, on)
        end
        if not before then t.load() end
        s.fire("PLAYER_LOGIN")
        for key, value in pairs({ scale = 120, opacity = 80, fade = true, coords = true, pins = true,
            crossing = true, navigation = true, minimap = true, windowPosition = { x = 0.25, y = 0.25 },
            places = { { id = wet, x = 0.6, y = 0.6, name = "Camp" }, { id = arathi, x = 0.4, y = 0.4, name = "Mill" } } }) do
            t.set(key, value)
        end
        return t
    end

    -- The first opening ever, after Blizzard's map loads in the same fight.
    local t = client(true)
    local s, g, E, M = t.s, t.g, t.E, t.M
    t.fight()
    eq(M.view, nil)
    t.load()
    local map = t.map
    s.fire("ADDON_LOADED", "Blizzard_WorldMap")
    eq(M.view.map, map)
    eq(M.view.root:IsShown(), false)
    t.open()
    t.saved()
    t.tools(false)
    eq(t.registered, 0)
    local v = M.view
    local pins = t.pins()
    eq(pins, #v.travel+1)
    eq(#v.travel > 0, true)
    eq(t.here(), "10.0, 20.0")
    t.styled(true)
    eq(v.info.label.text:find("Area 45", 1, true) ~= nil, true)

    -- Another map, a zoom step and walking all follow in combat.
    map.id = arathi
    t.crumb.text:SetText("Arathi")
    map:OnMapChanged()
    eq(v.id, arathi)
    t.styled(true)
    eq(v.pool[#v.travel+1].position.name, "Mill")
    map.id = wet
    map:OnMapChanged()
    eq(t.pins(), pins)
    t.canvas:SetScale(2)
    map:OnCanvasScaleChanged()
    eq(v.pool[1]:GetScale(), 0.5)
    t.canvas:SetScale(1)
    map:OnCanvasScaleChanged()
    s.fire("PLAYER_STARTED_MOVING")
    near(map:GetAlpha(), 0.45)
    s.player[wet] = { 0.3, 0.4 }
    eq(t.here(), "30.0, 40.0")
    M.events.handlers.OnUpdate(M.events, 0.3)
    eq(M.mini.label.text, "30.0, 40.0")
    s.fire("PLAYER_STOPPED_MOVING")
    near(map:GetAlpha(), 0.8)
    s.fire("ZONE_CHANGED_NEW_AREA")
    t.saved()
    t.tools(false)

    -- Closing gives Blizzard its own window back. Opening applies ours again.
    for _ = 1, 2 do
        map:Hide()
        t.native()
        t.styled(false)
        eq(t.pins(), 0)
        t.open()
        t.saved()
        t.styled(true)
        eq(t.pins(), pins)
    end
    eq(t.registered, 0)
    t.peace()
    t.saved()
    t.tools(true)
    eq(t.registered, 1)
    eq(t.click(map, "LeftButton", map.x, map.y), true)
    eq(map.id, arathi)
    map.id = wet
    map:OnMapChanged()

    -- Combat starts with an editor, a drag, a tooltip and guidance active.
    M.navigate({ id = wet, x = 0.3, y = 0.6, name = "Bridge" })
    M.open()
    v.button.handlers.OnEnter(v.button)
    eq(g.GameTooltip.hint, M.L.hint)
    local x, undo = 200, E.undo
    g.GetCursorPosition = function() return x, 200 end
    v.dragArea.handlers.OnDragStart(v.dragArea)
    x = 260
    v.dragArea.handlers.OnUpdate(v.dragArea)
    near(map:GetLeft()*map:GetScale(), 560)
    t.fight()
    t.saved()
    t.tools(false)
    eq(M.panel:IsShown(), false)
    eq(v.dragArea.handlers.OnUpdate, nil)
    v.dragArea.handlers.OnDragStop(v.dragArea)
    eq(E.undo, undo)
    eq(E.Profiles.get(E.db, E.context, M.name, "account", "windowPosition").x, 0.25)
    eq(g.GameTooltip.text, M.name)
    eq(g.GameTooltip.hint, E.L.locked)
    v.button.handlers.OnLeave(v.button)
    for button, title in pairs({ [v.button] = M.name, [v.gear] = E.L.title, [v.travelButton] = M.L.worldIcons }) do
        eq(button.motionWhileDisabled, true)
        button.handlers.OnEnter(button)
        eq(g.GameTooltip.text, title)
        eq(g.GameTooltip.hint, E.L.locked)
        button.handlers.OnLeave(button)
        button.handlers.OnClick(button)
    end
    eq(M.panel:IsShown() or v.travelButton.menu:IsShown(), false)
    eq(g.EkoSystemOptions == nil or not g.EkoSystemOptions:IsShown(), true)

    -- A crossing click belongs to Blizzard until combat ends.
    eq(t.click(map, "LeftButton", map.x, map.y) and true or false, false)
    eq(map.id, wet)
    local facing = 0
    g.GetPlayerFacing = function() return facing end
    s.fire("PLAYER_STARTED_MOVING")
    eq(M.route:IsShown(), true)
    facing = 1
    M.route.handlers.OnUpdate(M.route)
    near(M.route.angle, M.route.bearing+1)
    s.player[wet] = { 0.3, 0.5 }
    M.events.handlers.OnUpdate(M.events, 0.3)
    eq(M.route.detail.text, M.L.range:format(50))
    s.fire("PLAYER_STOPPED_MOVING")
    M.navigate(nil)
    eq(M.destination.name, "Bridge")
    map:Hide()
    eq(type(t.click), "function")
    t.peace()
    eq(t.click, nil)
    t.native()
    t.open()
    t.tools(true)
    v.gear.handlers.OnEnter(v.gear)
    eq(g.GameTooltip.hint ~= E.L.locked, true)
    eq(t.registered, 2)

    -- Turning the last feature off keeps the menu open. Combat closes it.
    for _, key in ipairs({ "scale", "opacity" }) do t.set(key, 100) end
    for _, key in ipairs({ "fade", "coords", "pins", "navigation", "minimap" }) do t.set(key, false) end
    s.clickButton(v.travelButton)
    t.set("crossing", false)
    eq(M.world, true)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(v.travelButton.menu:IsShown(), false)
    eq(M.world, false)
    eq(v.root:IsShown(), false)
    t.native()
    t.peace()
    eq(t.click, nil)
    eq(next(M.events.events), nil)
    eq(#E.Diagnostics.List(), 0)
    eq(#s.errors, 0)

    -- A protected native frame is left alone until combat ends.
    t = client()
    map, M = t.map, t.M
    t.fight()
    map.protected = true
    t.open()
    t.native()
    eq(t.pins(), pins)
    eq(M.view.root:IsVisible(), true)
    eq(t.here():find("10.0, 20.0", 1, true) ~= nil, true)
    t.styled(false)
    t.tools(false)
    map.protected = false
    t.peace()
    t.saved()
    t.styled(true)
    t.tools(true)
    t.fight()
    map.protected = true
    map:Hide()
    t.saved()
    eq(t.pins(), 0)
    map.protected = false
    t.peace()
    t.native()
    eq(#t.E.Diagnostics.List(), 0)

    -- A refusal in combat pauses one part, once, and never outside combat.
    for _, mode in ipairs({ "named", "unnamed", "error" }) do
        for _, key in ipairs({ "Scale", "Alpha", "Point" }) do
            t = client()
            map, M, t.mode, t.refuse = t.map, t.M, mode, key
            local function paused()
                local scale = key == "Scale" and 1 or 1.2
                near(map:GetScale(), scale)
                near(map:GetAlpha(), key == "Alpha" and 1 or 0.8)
                near(map:GetLeft()*scale, key == "Point" and 20 or 480)
                eq(t.attempts[key], 1)
                eq(t.pins(), pins)
                eq(t.here():find("10.0, 20.0", 1, true) ~= nil, true)
            end
            for _ = 1, 2 do
                t.fight()
                for _ = 1, 2 do
                    t.open()
                    paused()
                    t.map:OnMapChanged()
                    paused()
                    map:Hide()
                end
                t.open()
                t.peace()
                -- The part works again without closing the map.
                t.saved()
                t.tools(true)
                eq(next(M.blocked), nil)
                eq(M:Hint(), M.L.hint)
                -- Nothing is written when the next fight finds it in place.
                t.fight()
                t.saved()
                map:Hide()
                eq(t.pins(), 0)
                t.peace()
                t.native()
                eq(t.attempts[key], 1)
            end
            local reports = t.E.Diagnostics.List()
            eq(#reports, mode == "error" and 0 or 1)
            if reports[1] then eq(reports[1].count, 1) end
        end
    end

    -- The style pauses the same way. A map styled before the fight keeps the
    -- faces over the art that Blizzard's frames cannot get back yet.
    for _, mode in ipairs({ "named", "unnamed" }) do
        t = client()
        map, M, t.mode, t.refuse = t.map, t.M, mode, "Skin"
        for _ = 1, 2 do
            t.fight()
            for _ = 1, 2 do
                t.open()
                -- A report that names SetAlpha pauses the opacity too.
                near(map:GetScale(), 1.2)
                near(map:GetLeft()*1.2, 480)
                t.styled(false)
                eq(t.pins(), pins)
                eq(t.writes, 1)
                map:Hide()
            end
            t.open()
            t.peace()
            t.styled(true)
            map:Hide()
            t.styled(false)
        end
        eq(M:Hint(), M.L.hint)

        t = client()
        map, M, t.mode, t.refuse = t.map, t.M, mode, "Skin"
        t.open()
        for _ = 1, 2 do
            t.fight()
            for _ = 1, 2 do
                map:Hide()
                t.open()
                eq(M.view.styled, true)
                for _, region in ipairs(t.art) do eq(region:GetAlpha(), 0) end
                eq(t.pins(), pins)
                eq(t.writes, 1)
            end
            t.peace()
            t.styled(true)
        end
        map:Hide()
        t.styled(false)
    end

    -- The same refusal outside combat still stops the part for the session.
    t = client()
    t.open()
    t.s.fire("ADDON_ACTION_BLOCKED", t.M.name, "WorldMapFrame:SetPoint()")
    eq(t.M.blocked.Point, true)
    eq(t.M:Hint(), t.E.L.unavailable)

    -- An error in combat removes our drawings now and restores the map later.
    t = client()
    map, M = t.map, t.M
    t.open()
    M.navigate({ id = wet, x = 0.3, y = 0.6, name = "Bridge" })
    t.fight()
    eq(M.mini:IsShown() and M.route:IsShown(), true)
    M.travelPoints = function() error("draw") end
    map:OnMapChanged()
    eq(M.failed, true)
    eq(t.pins(), 0)
    eq(M.view.root:IsShown(), false)
    eq(M.mini:IsShown() or M.route:IsShown(), false)
    eq(M.events.handlers.OnUpdate, nil)
    t.saved()
    t.peace()
    t.native()
    eq(t.click, nil)
    eq(next(M.events.events), nil)
    eq(#t.E.Diagnostics.List(), 1)
    for _, used in ipairs(clients) do eq(used.broken, 0) end
end
