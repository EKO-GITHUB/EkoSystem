local setup = dofile("tests/maps/map.lua")

return function(newClient, eq)
    local s = newClient()
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local map, scroll, canvas = setup(s)
    local ui = g.UIParent
    local x, y, held = 0, 0, false
    g.GetCursorPosition = function() return x*ui:GetEffectiveScale(), y*ui:GetEffectiveScale() end
    g.IsMouseButtonDown = function(button) return button == "LeftButton" and held end
    local function near(actual, expected)
        eq(math.abs(actual-expected) < 0.001, true)
    end
    local function check(left, top, scale)
        near(map:GetScale(), scale)
        near(map:GetLeft()*scale, left)
        near(ui:GetHeight()-map:GetTop()*scale, top)
    end
    -- A scale write can be followed by size notifications on the next frame.
    local setScale = map.SetScale
    function map:SetScale(scale)
        setScale(self, scale)
        g.C_Timer.After(0, function()
            self.handlers.OnSizeChanged(self, self:GetWidth(), self:GetHeight())
            canvas.handlers.OnSizeChanged(canvas, canvas:GetWidth(), canvas:GetHeight())
        end)
    end
    map:SetSize(702, 534)
    s.fire("PLAYER_LOGIN")
    E.Edit(M, "account", "coords", true)
    map:Show()
    local grip = M.view.grip
    local function press()
        x, y = (map:GetRight()-12)*map:GetScale(), (map:GetBottom()-12)*map:GetScale()
        grip.handlers.OnEnter(grip)
        s.mouseDown(grip)
        eq(type(grip.handlers.OnUpdate), "function")
        eq(g.GameTooltip:IsShown(), false)
        held = true
    end
    local function frame(delta)
        s.tick()
        x, y = x+map:GetWidth()*delta, y-map:GetHeight()*delta
        if grip.handlers.OnUpdate then grip.handlers.OnUpdate(grip, 1/60) end
    end
    local function stopped()
        eq(grip.handlers.OnUpdate, nil)
        eq(next(grip.events), nil)
    end
    local undo = E.undo
    s.mouseDown(grip, "RightButton")
    stopped()
    press()
    held = false
    grip.handlers.OnMouseUp(grip, "LeftButton")
    stopped()
    eq(E.undo, undo)

    -- No OnDragStart or OnDragStop. A short move previews before the first
    -- slider step and the final pointer sample is taken outside the triangle.
    press()
    held = false
    frame(0)
    held = true
    frame(-0.01)
    check(20, 64, 0.99)
    grip.handlers.OnLeave(grip)
    s.mouseFocus = scroll
    frame(-0.09)
    s.fire("GLOBAL_MOUSE_UP", "RightButton")
    frame(0)
    check(20, 64, 0.9)
    eq(E.undo, undo)
    eq(M.scale, 100)
    x, y, held = x-28, y+21, false
    s.fire("GLOBAL_MOUSE_UP", "LeftButton")
    stopped()
    eq(M.scale, 85)
    check(20, 64, 0.85)
    undo = E.undo
    grip.handlers.OnMouseUp(grip, "LeftButton")
    grip.handlers.OnDragStop(grip)
    eq(E.undo, undo)
    E.Undo()
    check(20, 64, 1)

    -- A late native drag start must keep the original press. A lost release
    -- still ends the gesture once a held button has been observed.
    ui:SetScale(1.6)
    s.fire("UI_SCALE_CHANGED")
    press()
    frame(0.03)
    grip.handlers.OnDragStart(grip, "LeftButton")
    frame(0.08)
    frame(0)
    check(20, 64, 1.11)
    held = false
    frame(0)
    stopped()
    check(20, 64, 1.1)
    eq(M.scale, 110)
    E.Undo()
    press()
    frame(0.01)
    held = false
    grip.handlers.OnMouseUp(grip, "LeftButton")
    stopped()
    check(20, 64, 1)
    eq(E.undo, nil)

    -- A scale change invalidates the cursor units even before the UI event.
    press()
    frame(0.1)
    ui:SetScale(1)
    frame(0)
    stopped()
    check(20, 64, 1)
    eq(E.undo, nil)

    -- An actual drawer resize invalidates the drag's bounds.
    press()
    frame(-0.1)
    map:SetSize(1035, 534)
    stopped()
    check(20, 64, 1)
    eq(E.undo, nil)
    local log = g.CreateFrame("Frame", nil, map)
    function log:GetPanelExtraWidth() return 35 end
    map.QuestLog = log
    ui:SetSize(720, 540)
    s.fire("DISPLAY_SIZE_CHANGED")
    local fit = 720/(1035+35+8)
    check(0, 64, fit)
    E.Edit(M, "character", "scale", 120)
    undo = E.undo
    press()
    frame(0)
    held = false
    grip.handlers.OnMouseUp(grip, "LeftButton")
    eq(E.undo, undo)
    eq(M.scale, 120)
    -- Returning to the fitted size preserves the larger preference and Undo.
    press()
    frame(-fit*0.2)
    check(0, 64, fit*0.8)
    frame(fit*0.2)
    held = false
    s.fire("GLOBAL_MOUSE_UP", "LeftButton")
    stopped()
    check(0, 64, fit)
    eq(M.scale, 120)
    eq(E.undo, undo)
    press()
    frame(-fit*0.2)
    check(0, 64, fit*0.8)
    held = false
    grip.handlers.OnMouseUp(grip, "LeftButton")
    stopped()
    check(0, 64, fit*0.8)
    eq(M.scale, 80)
    eq(E.Profiles.get(E.db, E.context, M.name, "account", "scale"), nil)
    E.Undo()
    eq(M.scale, 120)
    check(0, 64, fit)
    eq(E.Profiles.get(E.db, E.context, M.name, "account", "windowPosition"), nil)
    ui:SetSize(1920, 1080)
    s.fire("DISPLAY_SIZE_CHANGED")
    check(20, 64, 1.2)

    -- Another addon's scale wins, including between mouse-down and motion.
    E.Edit(M, "character", "scale", nil)
    undo = E.undo
    press()
    map:SetScale(0.88)
    frame(-0.1)
    stopped()
    held = false
    s.fire("GLOBAL_MOUSE_UP", "LeftButton")
    map:Hide()
    near(map:GetScale(), 0.88)
    eq(E.undo, undo)
    map:Show()
    press()
    frame(0.1)
    map:SetScale(0.95)
    frame(0.1)
    stopped()
    near(map:GetScale(), 0.95)
    eq(E.undo, undo)
    eq(#E.Diagnostics.List(), 0)
end
