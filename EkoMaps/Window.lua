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
    drag = nil
end

local function controls(shown)
    if not shown then stop() end
    header:SetShown(shown)
    grip:SetShown(shown and not M.blocked.Scale)
end

local function writable()
    return not InCombatLockdown() and M.available(map) and read(map.IsProtected, map) == false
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
    if not left or M.blocked.Point then return end
    if close(left, x) and close(top, y) then return true end
    writing = true
    local ok = pcall(map.SetPoint, map, "TOPLEFT", UIParent, "TOPLEFT", x, -y)
    writing = nil
    left, top = anchor()
    if not ok or M.blocked.Point or not left or not close(left, x) or not close(top, y) then
        M.blocked.Point = true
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
    local w, h = read(map.GetWidth, map), read(map.GetHeight, map)
    local sw, sh = read(UIParent.GetWidth, UIParent), read(UIParent.GetHeight, UIParent)
    if not positive(w) or not positive(h) or not positive(sw) or not positive(sh) then return end
    -- Quest tabs extend past the frame. The grip and map tools sit below it.
    local log = map.QuestLog
    if M.secret(log) or log and not M.available(log) then return end
    if log and read(log.IsShown, log) then
        local extra = read(log.GetPanelExtraWidth, log)
        if not positive(extra) then return end
        w = w + extra + 8
    end
    return w, h+48, sw, sh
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
        if original and x then place(original.x/original.base, original.y/original.base) end
        original = nil
        if not view.visible then yielded = nil end
        return
    end
    if view.Scale == false then return end
    local w, h, sw, sh = bounds()
    if not w then return end
    local base = view.Scale and view.Scale.base or current
    local p = drag or position()
    local percent = drag and drag.percent or M.scale
    local scale = math.min(base*percent/100, sw/w, sh/h)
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
    if drag then drag.x, drag.y = x/sw, y/sh end
    return true
end

function Window.update()
    if writing then return end
    stop()
    controls(layout() == true)
end

local function mouse()
    if not M.editable() or not view.visible or not writable() or read(map.IsMaximized, map) ~= false then return end
    local ok, carried = pcall(GetCursorInfo)
    if not ok or M.secret(carried) or carried ~= nil then return end
    local x, y = read(GetCursorPosition)
    local scale = read(UIParent.GetEffectiveScale, UIParent)
    if M.number(x) and M.number(y) and positive(scale) then return x/scale, -y/scale end
end

local function move()
    if not drag then return end
    local x, y = mouse()
    if not x or not drag.handle:IsVisible() then Window.update() return end
    local d = drag
    local dx, dy = x-d.mx, y-d.my
    if d.handle == grip then
        -- Project the mouse delta onto the diagonal to preserve the map's
        -- aspect ratio. Only offer steps that fit from this top left.
        local delta = (dx*d.w + dy*d.h)/(d.w*d.w + d.h*d.h)
        local step = range.step
        local value = math.floor((d.scale+delta)*100/d.base/step+0.5)*step
        local limit = math.min((d.sw-d.left)/d.w, (d.sh-d.top)/d.h)
        local maximum = math.min(range.max, math.floor(limit*100/d.base/step+0.00001)*step)
        if maximum < range.min then return end
        if delta >= 0 and maximum*d.base/100 < d.scale-0.001 then
            d.percent = M.scale
        else
            d.percent = math.max(range.min, math.min(value, maximum))
        end
    else
        d.x, d.y = (d.left+dx)/d.sw, (d.top+dy)/d.sh
    end
    if not layout() or d.handle == grip and M.blocked.Scale then Window.update() end
end

local tick = E.Diagnostics.Guard(M, "window", "OnUpdate", move, stop)
local function start(handle)
    if drag or not handle:IsVisible() then return end
    local mx, my = mouse()
    if not mx or not layout() or not original then return end
    local w, h, sw, sh = bounds()
    local x, y = anchor()
    local scale = read(map.GetScale, map)
    if not w or not x or not positive(scale) then return end
    W.HideTooltip(handle)
    drag = { handle = handle, mx = mx, my = my, scale = scale, base = original.base,
        w = w, h = h, sw = sw, sh = sh, left = x*scale, top = y*scale, x = x*scale/sw, y = y*scale/sh }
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
    move()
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
    if not view.visible or InCombatLockdown() then return end
    if M.secret(from) or M.secret(parent) or M.secret(to) then
        yielded = true
        controls(false)
        return
    end
    if from ~= "TOPLEFT" or parent ~= "UIParent" or to ~= "TOPLEFT" then
        yielded = read(map.IsMaximized, map) == false
    end
    controls(layout() == true)
end

function Window.attach(world, setProperty)
    view, map, property = world, world.map, setProperty
    header = CreateFrame("Frame", nil, view.root)
    header:SetPoint("TOPLEFT", view.root, "TOPLEFT", 100, 0)
    header:SetPoint("BOTTOMRIGHT", view.root, "TOPRIGHT", -100, -24)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnMouseUp", reset)
    header:SetScript("OnEnter", function(self)
        if not drag then W.ShowTooltip(self, L.world .. "  ·  " .. E.L.account, L.sample) end
    end)
    grip = W.ResizeGrip(view.root)
    grip:SetPoint("TOPRIGHT", map, "BOTTOMRIGHT", 0, 0)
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
