local setup = dofile("tests/maps/map.lua")

return function(newClient, eq)
    local s = newClient()
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local map = setup(s)
    s.fire("PLAYER_LOGIN")
    local secret = {}
    g.issecretvalue = function(value) return value == secret end
    local getPoint = map.GetPoint
    map.GetPoint = function(self)
        if s.hidden then return "TOPLEFT", g.UIParent, "TOPLEFT", 20, secret end
        return getPoint(self)
    end
    local setPoint = map.SetPoint
    function map:SetPoint(...)
        if s.deny then
            s.attempts = (s.attempts or 0)+1
            s.fire("ADDON_ACTION_FORBIDDEN", M.name, "WorldMapFrame:SetPoint()")
            return
        end
        setPoint(self, ...)
    end
    map:Show()
    map.restricted = true
    E.Edit(M, "account", "coords", true)
    local header, grip = M.view.dragArea, M.view.grip
    local undo = E.undo
    eq(header:IsVisible(), false)
    map.restricted, map.protected = false, true
    E.Refresh()
    eq(grip:IsVisible(), false)
    map.protected, s.hidden = false, true
    E.Refresh()
    eq(header:IsVisible(), false)
    s.hidden = false
    E.Refresh()
    eq(header:IsVisible(), true)
    s.cursor = "item"
    header.handlers.OnDragStart(header)
    eq(header.handlers.OnUpdate, nil)
    s.cursor = secret
    grip.handlers.OnDragStart(grip)
    eq(grip.handlers.OnUpdate, nil)
    s.cursor = nil
    local x = 200
    g.GetCursorPosition = function() return x, 200 end
    header.handlers.OnDragStart(header)
    x = 350
    header.handlers.OnUpdate(header)
    eq(map:GetLeft(), 220)
    x = secret
    header.handlers.OnDragStop(header)
    eq(header.handlers.OnUpdate, nil)
    eq(map:GetLeft(), 20)
    eq(E.undo, undo)
    x = 200
    g.InputUtil = { IsGamepadUIEnabled = function() return s.controller == true end }
    grip.handlers.OnDragStart(grip)
    x = 350
    grip.handlers.OnUpdate(grip)
    eq(map:GetScale() > 1, true)
    s.controller = true
    s.fire("INPUT_DEVICE_INTERFACE_TRANSITION")
    eq(grip.handlers.OnUpdate, nil)
    eq(grip:IsVisible(), false)
    eq(header:IsVisible(), false)
    eq(map:GetScale(), 1)
    eq(M.scale, 100)
    eq(E.undo, undo)
    s.controller = false
    s.fire("INPUT_DEVICE_INTERFACE_TRANSITION")
    eq(grip:IsVisible(), true)
    eq(M.view.info:IsVisible(), true)

    -- A different addon's explicit anchor survives refresh and close.
    header.handlers.OnDragStart(header)
    x = 500
    header.handlers.OnUpdate(header)
    map:SetPoint("TOPLEFT", g.UIParent, "TOPLEFT", 300, -200)
    eq(header.handlers.OnUpdate, nil)
    eq(header:IsVisible(), false)
    E.Refresh()
    map:Hide()
    eq(map.point[4], 300)
    eq(map.point[5], -200)
    map:Show()
    eq(header:IsVisible(), true)
    eq(#E.Diagnostics.List(), 0)
    s.fire("ADDON_ACTION_BLOCKED", "OtherAddon", "WorldMapFrame:SetPoint()")
    eq(M.blocked.Point, nil)
    s.deny = true
    header.handlers.OnDragStart(header)
    x = 700
    header.handlers.OnUpdate(header)
    header.handlers.OnDragStop(header)
    eq(M.blocked.Point, true)
    eq(E.undo, undo)
    eq(map:GetNumPoints(), 1)
    eq(map:GetLeft(), 300)
    eq(header.handlers.OnUpdate, nil)
    E.Refresh()
    map:Hide()
    map:Show()
    eq(header:IsVisible(), false)
    eq(grip:IsVisible(), false)
    eq(s.attempts, 1)
    eq(M.view.info:IsVisible(), true)

    -- A thrown scale write stops resizing without saving the preview.
    s = newClient()
    map = setup(s)
    E, M = s.load(true), s.loadAddon("EkoMaps")
    s.fire("PLAYER_LOGIN")
    map:Show()
    E.Edit(M, "account", "coords", true)
    undo = E.undo
    map.SetScale = function() error("scale unavailable") end
    grip = M.view.grip
    grip.handlers.OnDragStart(grip)
    s.env.GetCursorPosition = function() return 600, 150 end
    grip.handlers.OnUpdate(grip)
    grip.handlers.OnDragStop(grip)
    eq(grip.handlers.OnUpdate, nil)
    eq(grip:IsVisible(), false)
    eq(M.blocked.Scale, true)
    eq(E.undo, undo)
    eq(M.scale, 100)
    eq(M.view.dragArea:IsVisible(), true)
    eq(#E.Diagnostics.List(), 0)
end
