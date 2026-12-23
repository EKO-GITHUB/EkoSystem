-- The parts of Blizzard's minimap, clock and addon menu that EkoMinimaps
-- touches, and a LibDBIcon that refuses writes to an addon's saved settings.
return function(s, forever)
    local g = s.env
    local x = { masks = {}, zooms = {}, timers = {}, over = {}, forbidden = {}, rotate = false, invites = 0, positions = {} }
    s.minimap = x
    s.now = s.now or 0
    s.combat = false
    g.issecretvalue = function(v) return x.secret ~= nil and v == x.secret end
    g.C_CVar = { GetCVarBool = function(name) assert(name == "rotateMinimap") return x.rotate end }
    g.C_Calendar = { GetNumPendingInvites = function() return x.invites end }
    g.C_Timer.NewTimer = function(seconds, fn)
        local timer = { due = s.now+seconds, fn = fn }
        x.timers[timer] = true
        function timer:Cancel() x.timers[self] = nil end
        return timer
    end
    function x.advance(seconds)
        s.now = s.now+seconds
        for timer in pairs(x.timers) do
            if timer.due <= s.now then timer:Cancel() timer.fn() end
        end
    end

    -- EkoMinimaps never moves, resizes, shows or hides these frames.
    local function native(frame)
        frame.IsMouseOver = function(self) return x.over[self] == true end
        for _, key in ipairs({ "SetPoint", "ClearAllPoints", "SetParent", "SetScale", "SetSize", "Show", "Hide", "SetShown" }) do
            local real = frame[key]
            frame[key] = function(...)
                x.forbidden[#x.forbidden+1] = x.native and nil or key
                if real then return real(...) end
            end
        end
        return frame
    end
    local function make(name, parent, mouse)
        local frame = g.CreateFrame("Frame", name, parent)
        frame.mouse = mouse
        return native(frame)
    end
    local cluster = make("MinimapCluster", g.UIParent, true)
    local map = native(g.Minimap)
    map.mouse, map.parent = true, cluster
    map.zoom = 0
    function map:GetZoom() return self.zoom end
    function map:SetZoom(level) self.zoom = level x.zooms[#x.zooms+1] = level end
    function map:SetMaskTexture(asset) x.masks[#x.masks+1] = asset end
    map.ZoomIn, map.ZoomOut = g.CreateFrame("Button", nil, map), g.CreateFrame("Button", nil, map)
    function x.zoom(level)
        map:SetZoom(level)
        map.ZoomIn:SetEnabled(level < 5)
        map.ZoomOut:SetEnabled(level > 0)
    end
    x.generic = forever and "ui-hud-minimap-frame-generic-mask" or [[Interface\CharacterFrame\TempPortraitAlphaMask]]
    if forever then x.masks[1] = x.generic end
    x.ring = native(g.CreateFrame("Texture", "MinimapCompassTexture", map))
    if forever then
        x.under = native(g.CreateFrame("Texture", "MinimapCompassTextureUnderlay", map))
        cluster.DielFrame = make(nil, cluster)
        x.dial = cluster.DielFrame
    else
        x.expansion = make("ExpansionLandingPageMinimapButton", map, true)
        for _, key in ipairs({ "MinimapLoopPulseAnim", "MinimapAlertAnim" }) do
            local anim = g.CreateFrame("AnimationGroup")
            function anim:IsPlaying() return self.playing == true end
            function anim:play(on)
                self.playing = on
                local run = self.handlers[on and "OnPlay" or "OnStop"]
                if run then run(self) end
            end
            x.expansion[key] = anim
        end
    end
    -- Blizzard changes the setting first. Forever then puts its mask back.
    function x.setRotation(on)
        x.rotate = on
        if forever then map:SetMaskTexture(x.generic) end
        s.fire("CVAR_UPDATE", "rotateMinimap", on and "1" or "0")
    end

    cluster.ZoneTextButton = make(nil, cluster, true)
    cluster.Tracking = make(nil, cluster)
    cluster.Tracking.Button = make(nil, cluster.Tracking, true)
    function cluster.Tracking.Button:IsMenuOpen() return x.trackingMenu == true end
    make("GameTimeFrame", cluster, true)
    x.mail = make(nil, cluster, true)
    x.header = { cluster.ZoneTextButton, cluster.Tracking, g.GameTimeFrame }
    function x.loadClock()
        local clock = make("TimeManagerClockButton", cluster, true)
        x.header[#x.header+1] = clock
        g.TimeManager_FireAlarm = function() clock.alarmFiring = true end
        g.TimeManager_TurnOffAlarm = function() clock.alarmFiring = false end
        s.fire("ADDON_LOADED", "Blizzard_TimeManager")
        return clock
    end

    local menu = make("AddonCompartmentFrame", cluster, true)
    x.header[#x.header+1] = menu
    menu.registeredAddons, x.updates = {}, 0
    function menu:UpdateDisplay() x.updates = x.updates+1 end
    function menu:RegisterAddon(entry)
        table.insert(self.registeredAddons, entry)
        self:UpdateDisplay()
    end
    function x.entries()
        local names = {}
        for i, entry in ipairs(menu.registeredAddons) do names[i] = entry.text end
        table.sort(names)
        return table.concat(names, ",")
    end

    function x.hybrid()
        local frame = make("HybridMinimap", map)
        frame.CircleMask = g.CreateFrame("MaskTexture", nil, frame)
        frame.CircleMask.SetTexture = function(self, asset, wrap) self.texture, self.wrap = asset, wrap end
        frame.CircleMask:SetTexture([[Interface\CharacterFrame\TempPortraitAlphaMask]], "CLAMPTOBLACKADDITIVE")
        frame.MapCanvas = g.CreateFrame("Frame", nil, frame)
        frame.MapCanvas.SetUseMaskTexture = function(self, on) self.masked = on end
        s.fire("ADDON_LOADED", "Blizzard_HybridMinimap")
        return frame
    end

    -- One shared library, as LibStub hands it to every addon.
    local shared = g.LibStub.GetLibrary
    g.LibStub.GetLibrary = function(self, name, silent)
        if name == "LibDBIcon-1.0" then assert(silent) return x.lib end
        return shared(self, name, silent)
    end
    function x.library()
        local lib = { objects = {}, listeners = {} }
        function lib.RegisterCallback(owner, event, fn) lib.listeners[owner] = { event, fn } end
        function lib.UnregisterCallback(owner) lib.listeners[owner] = nil end
        function lib:GetButtonList()
            local names = {}
            for name in pairs(self.objects) do names[#names+1] = name end
            return names
        end
        function lib:GetMinimapButton(name) return self.objects[name] end
        function lib:Hide(name) self.objects[name]:Hide() end
        function lib:Show(name) self.objects[name]:Show() end
        function lib:ShowOnEnter(name, on)
            self.objects[name].showOnMouseover = on and true or false
            self.objects[name]:SetAlpha(on and 0 or 1)
        end
        function lib:SetButtonToPosition(button, angle)
            x.positions[#x.positions+1] = { button, angle, g.GetMinimapShape and g.GetMinimapShape() or "ROUND" }
        end
        x.lib = lib
        return lib
    end
    function x.button(name, data, saved)
        local button = g.CreateFrame("Button", nil, map)
        x.clicks = x.clicks or {}
        button.dataObject = data or { icon = name .. "Icon",
            OnClick = function(_, key) x.clicks[#x.clicks+1] = name .. ":" .. key end }
        saved = saved or { minimapPos = 90 }
        x.saved = x.saved or {}
        x.saved[name] = saved
        button.db = setmetatable({}, { __index = saved, __newindex = function() error("saved settings of " .. name) end })
        if saved.hide then button:Hide() end
        x.lib.objects[name] = button
        for _, listener in pairs(x.lib.listeners) do listener[2](listener[1], button, name) end
        return button
    end

    function x.load()
        local E = s.load(true)
        local M = s.loadAddon("EkoMinimaps")
        s.fire("PLAYER_LOGIN")
        s.tick()
        return E, M
    end
    function x.enter(frame)
        x.over[frame] = true
        if frame.handlers.OnEnter then frame.handlers.OnEnter(frame) end
    end
    return x
end
