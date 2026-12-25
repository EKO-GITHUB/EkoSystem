local _, M = ...
local E, L, read = EkoSystem, M.L, M.read
local W, P = E.Widgets, E.Profiles
local range = { min = 75, max = 130, step = 5, suffix = "%" }
local Window = { range = range }
M.Window = Window

local view, map, property, header, grip
local original, drag, writing, yielded

local function positive(n)
    return M.number(n) and n > 0
end

local function close(a, b)
    return math.abs(a-b) < 0.001
end

local function stop()
    if not drag then return end
    drag.handle:SetScript("OnUpdate", nil)
    if drag.listening then grip:UnregisterEvent("GLOBAL_MOUSE_UP") end
    drag = nil
end

local function controls(shown)
    if not shown then stop() end
    header:SetShown(shown)
    grip:SetShown(shown and not M.blocked.Scale)
end

local function writable()
    return M.available(map) and read(map.IsProtected, map) == false
        and read(map.IsAnchoringRestricted, map) == false and read(map.GetParent, map) == UIParent
end

-- Both clients give the window one TOPLEFT anchor. Replace just that point
-- so a denied SetPoint can never strand a native panel without an anchor.
local function anchor()
    if read(map.GetNumPoints, map) ~= 1 then return end
    local ok, from, parent, to, x, y = pcall(map.GetPoint, map, 1)
    if not ok or M.secret(from) or M.secret(parent) or M.secret(to) or M.secret(x) or M.secret(y) then return end
    if from == "TOPLEFT" and parent == UIParent and to == "TOPLEFT"
        and type(x) == "number" and type(y) == "number" and M.number(math.abs(x)) and M.number(math.abs(y)) then
        return x, -y
    end
end

local function place(x, y)
    local left, top = anchor()
    if not left then return end
    if close(left, x) and close(top, y) then return true end
    if M.stopped("Point") then return end
    writing = true
    local ok = pcall(map.SetPoint, map, "TOPLEFT", UIParent, "TOPLEFT", x, -y)
    writing = nil
    left, top = anchor()
    if not ok or M.stopped("Point") or not left or not close(left, x) or not close(top, y) then
        M.block("Point")
        return
    end
    return true
end

local function position()
    local p = P.get(E.db, E.context, M.name, "account", "windowPosition")
    if M.table(p) and M.number(p.x) and M.number(p.y) and p.x <= 1 and p.y <= 1 then return p end
end

local function scaleScope()
    return P.get(E.db, E.context, M.name, "character", "scale") ~= nil and "character" or "account"
end

local function bounds()
    local width, height = read(map.GetWidth, map), read(map.GetHeight, map)
    local sw, sh = read(UIParent.GetWidth, UIParent), read(UIParent.GetHeight, UIParent)
    if not positive(width) or not positive(height) or not positive(sw) or not positive(sh) then return end
    -- Quest tabs extend past the frame. The grip and map tools sit below it.
    local w = width
    local log = map.QuestLog
    if M.secret(log) or log and not M.available(log) then return end
    if log and read(log.IsShown, log) then
        local extra = read(log.GetPanelExtraWidth, log)
        if not positive(extra) then return end
        w = w + extra + 8
    end
    return w, height+48, sw, sh, width, height
end

local function clamp(value, limit)
    return math.max(0, math.min(value, limit))
end

-- Keep offsets in UIParent units through scaling. SetPoint takes offsets in
-- the map's own units, including any pre-existing native scale.
local function layout()
    if not writable() then return end
    local current = read(map.GetScale, map)
    if not positive(current) then return end
    local x, y = anchor()
    local gamepad = InputUtil and InputUtil.IsGamepadUIEnabled and read(InputUtil.IsGamepadUIEnabled) ~= false
    if not x or yielded or gamepad or not view.visible or read(map.IsMaximized, map) ~= false or M.blocked.Point then
        writing = true
        property("Scale", 1)
        writing = nil
        if not view.visible then yielded = nil end
        -- Keep the native position if combat refuses it, and finish afterwards.
        local placed = original and x and place(original.x/original.base, original.y/original.base)
        if placed or not M.paused("Point") then original = nil end
        return
    end
    if view.Scale == false then return end
    local w, h, sw, sh, mapWidth = bounds()
    if not w then return end
    if drag then
        if not close(w, drag.w) or not close(h, drag.h) or not close(mapWidth, drag.mapWidth)
            or not close(sw, drag.sw) or not close(sh, drag.sh) then return end
        -- At native size there is no applied property to check for takeover.
        if not view.Scale and not close(current, drag.base) then view.Scale = false return end
    end
    local base = view.Scale and view.Scale.base or current
    local p = drag or position()
    local percent = drag and drag.percent or M.scale
    -- On small screens even 75% of the native map can exceed the viewport.
    -- Use the fitted window as 100% so dragging inward still works.
    local fit = math.min(sw/w, sh/h)
    local scale = math.min(math.min(base, fit)*percent/100, fit)
    writing = true
    property("Scale", scale/base)
    writing = nil
    if view.Scale == false then return end
    scale = read(map.GetScale, map)
    if not positive(scale) then return end
    original = original or { x = x*current, y = y*current, base = base }
    x = clamp(p and p.x*sw or original.x, sw-w*scale)
    y = clamp(p and p.y*sh or original.y, sh-h*scale)
    if not place(x/scale, y/scale) then return end
    if drag and drag.handle == header then drag.x, drag.y = x/sw, y/sh end
    return true
end

function Window.update(resized)
    if writing then return end
    -- SetScale can also deliver map and canvas size callbacks next frame.
    -- Keep the gesture only while the original bounds and ownership hold.
    if resized and drag and layout() then return end
    stop()
    -- A saved size and position still apply in combat. Changing them waits.
    controls(layout() == true and not M.locked())
end

local function mouse()
    if not M.editable() or not view.visible or not writable() or read(map.IsMaximized, map) ~= false then return end
    local ok, carried = pcall(GetCursorInfo)
    if not ok or M.secret(carried) or carried ~= nil then return end
    local x, y = read(GetCursorPosition)
    local scale = read(UIParent.GetEffectiveScale, UIParent)
    if M.number(x) and M.number(y) and positive(scale) then return x/scale, -y/scale, scale end
end

local function resize(d, dx, dy, finishing)
    -- Follow the map diagonal. The extra clearance limits growth but
    -- isn't part of the distance from the fixed corner to the grip.
    local w, h = d.mapWidth, d.mapHeight
    local delta = (dx*w + dy*h)/(w*w + h*h)
    local value = math.max(range.min, math.min((d.scale+delta)*100/d.normal, d.maximum))
    if not finishing then return value end

    local step = range.step
    local nearest = math.floor(value/step+0.5)*step
    local maximum = math.floor(d.maximum/step+0.00001)*step
    local snapped = math.min(nearest, maximum)
    -- A click or a return to the visible size keeps a larger saved
    -- preference intact when the window was fitted to the screen.
    if snapped < range.min or close(value*d.normal/100, d.scale) or close(snapped*d.normal/100, d.scale) then
        return M.scale
    end
    return snapped
end

local function move(finishing)
    if not drag then return end
    local d = drag
    local x, y, uiScale = mouse()
    if not x or uiScale ~= d.uiScale or not d.handle:IsVisible() then Window.update() return end
    local dx, dy = x-d.mx, y-d.my
    if d.handle == grip then
        d.percent = resize(d, dx, dy, finishing)
    else
        d.x, d.y = (d.left+dx)/d.sw, (d.top+dy)/d.sh
    end
    if not layout() or d.handle == grip and M.blocked.Scale then Window.update() end
end

local tick
local function start(handle)
    if drag or not handle:IsVisible() then return end
    local mx, my, uiScale = mouse()
    if not mx or not layout() or not original then return end
    local w, h, sw, sh, mapWidth, mapHeight = bounds()
    local x, y = anchor()
    local scale = read(map.GetScale, map)
    if not w or not x or not positive(scale) then return end
    W.HideTooltip(handle)
    local base = view.Scale and view.Scale.base or scale
    drag = { handle = handle, mx = mx, my = my, scale = scale, base = base, uiScale = uiScale,
        mapWidth = mapWidth, mapHeight = mapHeight, w = w, h = h, sw = sw, sh = sh,
        left = x*scale, top = y*scale, x = x*scale/sw, y = y*scale/sh }
    if handle == grip then
        drag.normal = math.min(base, sw/w, sh/h)
        local limit = math.min((sw-drag.left)/w, (sh-drag.top)/h)
        drag.maximum = math.min(range.max, limit*100/drag.normal)
        drag.listening = E.Listen(grip, "GLOBAL_MOUSE_UP")
    end
    handle:SetScript("OnUpdate", tick)
end

local function saveSize(d)
    local scope = scaleScope()
    local p = position()
    local left, top = p and p.x*d.sw or original.x, p and p.y*d.sh or original.y
    if close(left, d.left) and close(top, d.top) then
        E.Edit(M, scope, "scale", d.percent)
        return
    end
    -- A smaller screen or an open drawer may have clamped the saved point.
    -- Pin the visible corner through release and undo both fields together.
    local undoSize = P.set(E.db, E.context, M.name, scope, "scale", d.percent)
    if not undoSize then return end
    local undoPosition = P.set(E.db, E.context, M.name, "account", "windowPosition", { x = d.x, y = d.y })
    E.undo = function() undoSize() undoPosition() end
    E.Refresh()
end

local function finish(handle)
    if not drag or handle ~= drag.handle then return end
    move(true)
    local d = drag
    stop()
    if not d or not M.editable() then return end
    if handle == header then
        if not close(d.x*d.sw, d.left) or not close(d.y*d.sh, d.top) then
            E.Edit(M, "account", "windowPosition", { x = d.x, y = d.y })
        end
    elseif d.percent and d.percent ~= M.scale then
        saveSize(d)
    end
end

tick = E.Diagnostics.Guard(M, "window", "OnUpdate", function(self)
    if not drag or drag.handle ~= self then return end
    if self == grip then
        -- Recover a missed release only after observing the held button.
        -- A mouse-down callback can precede the first positive sample.
        local down = read(IsMouseButtonDown, "LeftButton")
        if down then drag.held = true
        elseif down == false and drag.held then finish(self) return end
    end
    move()
end, stop)

local function release(self, button)
    if not M.secret(button) and button == "LeftButton" then finish(self) end
end

local function reset(self, button)
    if not drag and self:IsVisible() and not M.secret(button) and button == "RightButton" and mouse() and position() then
        E.Edit(M, "account", "windowPosition", nil)
    end
end

-- FramePositionDelegate reapplies the left panel anchor even when a different
-- panel opened. Only follow its native string target. Yield to foreign moves.
local function reanchor(_, from, parent, to)
    if writing or not M.world then return end
    original = nil
    if not view.visible then return end
    if M.secret(from) or M.secret(parent) or M.secret(to) then
        yielded = true
        controls(false)
        return
    end
    if from ~= "TOPLEFT" or parent ~= "UIParent" or to ~= "TOPLEFT" then
        yielded = read(map.IsMaximized, map) == false
    end
    Window.update(true)
end

function Window.attach(world, setProperty)
    view, map, property = world, world.map, setProperty
    header = CreateFrame("Frame", nil, view.root)
    header:SetPoint("TOPLEFT", view.root, "TOPLEFT", 100, 0)
    header:SetPoint("BOTTOMRIGHT", view.root, "TOPRIGHT", -130, -24)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnMouseUp", reset)
    header:SetScript("OnEnter", function(self)
        if not drag then W.ShowTooltip(self, L.world .. "  ·  " .. E.L.account, L.sample) end
    end)
    grip = W.ResizeGrip(view.root)
    grip:SetPoint("TOPRIGHT", map, "BOTTOMRIGHT", 0, 0)
    grip:HookScript("OnMouseDown", E.Diagnostics.Guard(M, "window", "OnMouseDown", function(self, button)
        if not M.secret(button) and button == "LeftButton" then start(self) end
    end, stop))
    grip:HookScript("OnMouseUp", E.Diagnostics.Guard(M, "window", "OnMouseUp", release, stop))
    grip:SetScript("OnEvent", E.Diagnostics.Guard(M, "window", "GLOBAL_MOUSE_UP", function(self, _, button)
        release(self, button)
    end, stop))
    grip:HookScript("OnEnter", function(self)
        if not drag then W.ShowTooltip(self, L.scale .. "  ·  " .. E.L[scaleScope()], L.windowHint) end
    end)
    for _, handle in ipairs({ header, grip }) do
        handle:HookScript("OnDragStart", E.Diagnostics.Guard(M, "window", "OnDragStart", start, stop))
        handle:HookScript("OnDragStop", E.Diagnostics.Guard(M, "window", "OnDragStop", finish, stop))
        handle:HookScript("OnLeave", W.HideTooltip)
        handle:HookScript("OnHide", function(self)
            if drag and drag.handle == self then stop() end
            W.HideTooltip(self)
        end)
    end
    view.dragArea, view.grip = header, grip
    if hooksecurefunc then hooksecurefunc(map, "SetPoint", E.Diagnostics.Guard(M, "window", "SetPoint", reanchor)) end
end
