local _, B = ...
local E, Grid = EkoSystem, B.BankLayout
local W, known, check = E.Widgets, Grid.known, Grid.check
local Window = {}
B.BankWindow = Window

local function number(value)
    return not (issecretvalue and issecretvalue(value)) and type(value) == "number" and value == value
end

local function position()
    local saved = E.Profiles.get(E.db, E.context, B.name, "account", "bankPosition")
    if type(saved) == "table" and number(saved.x) and number(saved.y) then return saved end
end

-- A snapshot has no native bank frame. Use the same available space and
-- footer allowance so paging, slot scale and line breaks stay consistent.
local function pageBounds(forever, w, h, right)
    local bags = forever and B.bankSettings.bags
    local below = forever and 0 or 40
    return { minWidth = forever and (bags and 480 or 428) or 512,
        maxWidth = math.floor(w-right), maxHeight = math.floor(h-below),
        right = right, below = below, bags = bags, tab = not forever,
        bottom = forever and (bags and 120 or 44) or 78 }
end

function Window.savedBounds(forever)
    local bounds = pageBounds(forever, UIParent:GetWidth(), UIParent:GetHeight(), 56)
    bounds.maxWidth = math.max(bounds.minWidth, bounds.maxWidth)
    bounds.saved = true
    return bounds
end

-- BankPanel is left-anchored within BankFrame. Both use the same units.
-- Leave space for the actual side tabs even when a compact page is empty.
function Window.bounds(grid)
    local frame, panel = grid.frame, grid.host
    local scale = known(frame:GetEffectiveScale())
    assert(scale > 0)
    local ratio = known(UIParent:GetEffectiveScale()) / scale
    local w, h = known(UIParent:GetWidth())*ratio, known(UIParent:GetHeight())*ratio
    assert(w > 0 and h > 0)
    local forever = known(frame.BagText) ~= nil
    local right = 56
    local tabs = forever and 60 or 25
    local pool = known(frame.bankPageTabPool) or known(panel.bankTabPool)
    if pool then
        for tab in pool:EnumerateActive() do
            check(tab)
            right = math.max(right, known(tab:GetWidth()) + 8)
            tabs = tabs + known(tab:GetHeight()) + (forever and 2 or 17)
        end
        if not forever and known(check(panel.PurchaseTab, panel):IsShown()) then tabs = tabs + 49 end
    end
    local bounds = pageBounds(forever, w, h, right)
    assert(bounds.minWidth <= bounds.maxWidth and h >= tabs)
    bounds.screenWidth, bounds.screenHeight, bounds.scale = w, h, scale
    bounds.tabs, bounds.tab = tabs, known(panel.Header) ~= nil
    return bounds
end

local function clamp(offset, limit)
    return math.max(0, math.min(offset, limit))
end

-- The panel manager can push the bank from the left to the center.
-- Replace only that corner and leave WoW's user placement flag alone.
function Window.place(grid)
    local frame, state = check(grid.frame), grid.active
    local size = state.layout
    local count = known(frame:GetNumPoints())
    if count == 0 then Window.stop(grid) return end
    local current = Grid.point(frame)
    local corner = current[1]
    if count ~= 1 or (corner ~= "TOPLEFT" and corner ~= "TOP") or current[2] ~= UIParent or current[3] ~= corner then
        state.anchor = nil
        Window.stop(grid)
        return
    end
    local anchor = state.anchor
    if not anchor or not Grid.matches(current, anchor.target) then
        anchor = { original = current }
    end
    local w, h = size.screenWidth, size.screenHeight
    local origin = corner == "TOP" and (w-size.width)/2 or 0
    local drag, saved = grid.drag, position()
    local x, y = origin+anchor.original[4], -anchor.original[5]
    if drag then
        local cx, cy = GetCursorPosition()
        if number(cx) and number(cy) then
            x, y = cx/size.scale + drag.dx, h - cy/size.scale - drag.dy
        else
            Window.stop(grid)
            drag = nil
        end
    end
    if not drag and saved then x, y = saved.x*w, saved.y*h end
    x = clamp(x, w-size.width-size.right)
    y = clamp(y, h-math.max(size.height+size.below, size.tabs))
    local target = { corner, UIParent, corner, x-origin, -y }
    if not Grid.matches(current, target) then
        frame:SetPoint(unpack(target))
        assert(Grid.matches(Grid.point(frame), target))
    end
    anchor.target = target
    state.anchor = anchor
    assert(not grid.blocked)
    if drag then drag.preview = { x = x/w, y = y/h } end
end

function Window.restore(grid, state)
    local frame, anchor = check(grid.frame), state.anchor
    if known(frame:GetNumPoints()) == 1 and Grid.matches(Grid.point(frame), anchor.target)
        and not Grid.matches(anchor.original, anchor.target) then
        frame:SetPoint(unpack(anchor.original))
        assert(Grid.matches(Grid.point(frame), anchor.original))
    end
    state.anchor = nil
end

function Window.stop(grid)
    if not grid.drag then return end
    grid.drag.header:SetScript("OnUpdate", nil)
    grid.drag = nil
end

local function ready(grid)
    if InCombatLockdown() or not B.active or grid.blocked or not grid.active or grid.active.releasing
        or not grid.active.anchor or not GetCursorInfo then return false end
    local ok, cursor = pcall(GetCursorInfo)
    return ok and not (issecretvalue and issecretvalue(cursor)) and cursor == nil
end

local function start(grid, header)
    if not ready(grid) then return end
    local frame = check(grid.frame)
    local left, top, scale = known(frame:GetLeft()), known(frame:GetTop()), known(frame:GetEffectiveScale())
    local x, y = GetCursorPosition()
    if not number(left) or not number(top) or not number(x) or not number(y) or scale <= 0 then return end
    W.HideTooltip(header)
    grid.drag = { header = header, dx = left-x/scale, dy = top-y/scale }
    header:SetScript("OnUpdate", function()
        if not ready(grid) then Window.stop(grid) end
        grid.reposition()
    end)
end

function Window.header(frame, grid, title, gear)
    local header = CreateFrame("Frame", nil, frame)
    header:SetPoint("TOPLEFT")
    header:SetPoint("BOTTOMRIGHT", gear, "BOTTOMLEFT", -4, -4)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() pcall(start, grid, header) end)
    header:SetScript("OnDragStop", function()
        if not grid.drag or not ready(grid) then Window.stop(grid) return end
        grid.reposition()
        local saved = grid.drag and grid.drag.preview
        Window.stop(grid)
        if saved then E.Edit(B, "account", "bankPosition", saved) end
    end)
    header:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" and ready(grid) and position() then
            Window.stop(grid)
            E.Edit(B, "account", "bankPosition", nil)
        end
    end)
    header:SetScript("OnEnter", function()
        if not grid.drag and ready(grid) then W.ShowTooltip(header, title:GetText(), B.L.bankMoveHint) end
    end)
    header:SetScript("OnLeave", W.HideTooltip)
    header:SetScript("OnHide", function() Window.stop(grid) W.HideTooltip(header) end)
    return header
end
