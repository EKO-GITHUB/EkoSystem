local _, B = ...
local E = EkoSystem
local W = E.Widgets
local P = {}
B.Placement = P
local host, header, place, drag

local function number(value)
    return not (issecretvalue and issecretvalue(value)) and type(value) == "number" and value == value
end

function P.current()
    if drag and drag.preview then return drag.preview end
    local saved = E.Profiles.get(E.db, E.context, B.name, "account", "position")
    if type(saved) == "table" and number(saved.x) and number(saved.y) then return saved end
end

-- Use the host's coordinate system even when Blizzard has scaled its containers.
-- Save the title's screen fractions so a growing grid keeps the same top edge.
local function screen()
    local scale, parent = host:GetEffectiveScale(), UIParent:GetEffectiveScale()
    local w, h = UIParent:GetWidth(), UIParent:GetHeight()
    if number(scale) and number(parent) and number(w) and number(h) and scale > 0 and parent > 0 and w > 0 and h > 0 then
        return w*parent/scale, h*parent/scale, scale
    end
end

local function clamp(value, limit)
    return math.max(0, math.min(value, limit))
end

local function display(w, h, x, y)
    local width, height = host:GetWidth(), host:GetHeight()
    if not number(width) or not number(height) then return end
    x, y = clamp(x, w-width), clamp(y, h-height)
    place(host, "TOPLEFT", UIParent, x, -y)
    P.moved = true
    if drag then
        drag.preview = drag.preview or {}
        drag.preview.x, drag.preview.y = x/w, y/h
    end
end

function P.apply(position)
    local w, h = screen()
    if w then display(w, h, position.x*w, position.y*h) end
end

function P.stop()
    if not drag then return end
    header:SetScript("OnUpdate", nil)
    drag = nil
end

function P.reset()
    if InCombatLockdown() then W.Message(B.name, E.L.locked) return end
    if not B.active then return end
    P.stop()
    if P.current() then E.Edit(B, "account", "position", nil) end
end

local function move()
    if InCombatLockdown() or not B.active then P.stop() return end
    local w, h, scale = screen()
    local x, y = GetCursorPosition()
    if not w or not number(x) or not number(y) then return end
    display(w, h, x/scale + drag.dx, h - (y/scale + drag.dy))
end

local function start()
    if B.View.locked(E.L.locked) or InCombatLockdown() or GetCursorInfo() or not B.active then return end
    local left, top, scale = host:GetLeft(), host:GetTop(), host:GetEffectiveScale()
    local x, y = GetCursorPosition()
    if not number(left) or not number(top) or not number(scale) or scale <= 0 or not number(x) or not number(y) then return end
    W.HideTooltip(header)
    drag = { dx = left - x/scale, dy = top - y/scale }
    header:SetScript("OnUpdate", E.Diagnostics.Guard(B, "placement", "OnUpdate", move, P.stop))
end

local function finish()
    if not drag then return end
    move()
    local position = drag and drag.preview
    P.stop()
    if position then E.Edit(B, "account", "position", position) end
end

function P.attach(container, cover, anchor)
    host, place = container, anchor
    header = CreateFrame("Frame", nil, cover)
    header:SetPoint("TOPLEFT")
    header:SetPoint("BOTTOMRIGHT", cover.bank, "BOTTOMLEFT", -4, -4)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", start)
    header:SetScript("OnDragStop", finish)
    header:SetScript("OnMouseUp", function(_, button)
        if button ~= "RightButton" or B.View.locked(E.L.locked) then return end
        if not InCombatLockdown() and not GetCursorInfo() then P.reset() end
    end)
    header:SetScript("OnEnter", function()
        if not drag and not InCombatLockdown() then W.ShowTooltip(header, cover.title:GetText(), B.L.moveHint) end
    end)
    header:SetScript("OnLeave", W.HideTooltip)
    header:SetScript("OnHide", function() P.stop() W.HideTooltip(header) end)
    cover.header = header
end
