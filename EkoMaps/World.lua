local _, M = ...
local E, L = EkoSystem, M.L
local W, read = E.Widgets, M.read
local view
local function positive(v)
    return M.number(v) and v > 0
end

-- Own only a property we changed, and only while it still has the value
-- we read back. Yield to a native fade or another addon for this opening.
local function setProperty(key, factor)
    local map = view.map
    local state = view[key]
    if state == false or not state and factor == 1 then return end
    if not M.available(map) or read(map.IsProtected, map) ~= false or M.blocked[key] then return end
    local get, set = map["Get" .. key], map["Set" .. key]
    local current = read(get, map)
    if not positive(current) then return end
    if state and current ~= state.applied then
        view[key] = false
        return
    end
    local base = state and state.base or current
    local target = base * factor
    if key == "Scale" and factor > 1 then
        local w, h = read(map.GetWidth, map), read(map.GetHeight, map)
        if not positive(w) or not positive(h) then return end
        target = math.max(base, math.min(target, (UIParent:GetWidth()-32)/w, (UIParent:GetHeight()-80)/h))
    end
    if math.abs(target-current) > 0.0001 then
        if not pcall(set, map, target) then M.blocked[key] = true return end
        local actual = read(get, map)
        if not positive(actual) or math.abs(actual-target) > 0.001 then
            view[key] = false
            return
        end
        view[key] = { base = base, applied = actual }
    end
    if factor == 1 then view[key] = nil end
end

function M.style()
    if not view or InCombatLockdown() then return end
    local map = view.map
    local windowed = view.visible and M.available(map) and read(map.IsMaximized, map) == false
    local alpha = M.opacity
    if M.fade and M.moving then alpha = math.min(45, alpha) end
    setProperty("Scale", windowed and M.scale/100 or 1)
    setProperty("Alpha", windowed and alpha/100 or 1)
    if not view.visible then
        if view.Scale == false then view.Scale = nil end
        if view.Alpha == false then view.Alpha = nil end
    end
end

function M.cursor()
    if not view or not view.visible then return end
    local map, scroll, canvas = view.map, view.scroll, view.canvas
    if not M.available(map) or not M.available(scroll) or not M.available(canvas)
        or not read(scroll.IsMouseOver, scroll) or not read(canvas.IsMouseOver, canvas) then return end
    local id = read(map.GetMapID, map)
    return M.point(id, read(map.GetNormalizedCursorPosition, map))
end

function M.pick(button)
    if not M.editable() or not (M.pins or M.navigation) or M.secret(button)
        or button ~= "MiddleButton" or read(IsModifierKeyDown) ~= false then return end
    local p = M.cursor()
    if not p or not read(view.scroll.IsMouseMotionFocus, view.scroll) then return end
    local ok, carried = pcall(GetCursorInfo)
    if ok and not M.secret(carried) and carried == nil then M.open(p) end
end

local function pin(canvas, index, active)
    local frame = view.pool[index]
    if not frame then
        frame = CreateFrame("Frame", nil, canvas)
        frame:SetSize(22, 22)
        frame:EnableMouse(false)
        W.Fill(frame, W.ink)
        frame.glyph = W.Glyph(frame, 1, 1, 20, "EkoMaps")
        view.pool[index] = frame
    end
    W.SetGlyph(frame.glyph, active and "compass" or "EkoMaps", active and W.warning or W.accent)
    local levels = read(view.map.GetPinFrameLevelsManager, view.map)
    local level = M.table(levels) and read(levels.GetFrameLevelStart, levels, "PIN_FRAME_LEVEL_WAYPOINT_LOCATION")
    if positive(level) then frame:SetFrameLevel(level + (active and 1 or 0)) end
    return frame
end

-- Blizzard scrolls and clips the canvas itself. Anchor the center in canvas
-- units and cancel only its zoom so pins stay legible at every zoom level.
local function positionPins()
    if not view.visible or InCombatLockdown() then return end
    local canvas = view.canvas
    if not M.available(canvas) then return end
    local width, height, zoom = read(canvas.GetWidth, canvas), read(canvas.GetHeight, canvas), read(canvas.GetScale, canvas)
    for _, frame in ipairs(view.pool) do
        local p = frame.position
        if p and positive(width) and positive(height) and positive(zoom) then
            frame:ClearAllPoints()
            frame:SetScale(1/zoom)
            frame:SetPoint("CENTER", canvas, "TOPLEFT", width * p.x * zoom, -height * p.y * zoom)
            frame:Show()
        else
            frame:Hide()
        end
    end
end

local function refreshPins()
    local index = 0
    local function add(p, active)
        if p and p.id == view.id then
            index = index + 1
            pin(view.canvas, index, active).position = p
        end
    end
    if M.pins then
        for _, p in ipairs(M.places()) do add(p) end
    end
    add(M.destination, true)
    for i = index+1, #view.pool do view.pool[i].position = nil end
    positionPins()
end

local function nearPin(p)
    if not p then return end
    local canvas = view.canvas
    local width, height, zoom = read(canvas.GetWidth, canvas), read(canvas.GetHeight, canvas), read(canvas.GetScale, canvas)
    if not positive(width) or not positive(height) or not positive(zoom) then return end
    for i = #view.pool, 1, -1 do
        local q = view.pool[i].position
        if q and p.id == q.id and math.abs(q.x-p.x)*width*zoom <= 11 and math.abs(q.y-p.y)*height*zoom <= 11 then
            return q.name
        end
    end
end

local function updateText()
    local p = M.cursor()
    local coords
    if M.coords then
        coords = L.player .. " " .. M.pair(M.position(view.id)) .. "    " .. L.cursor .. " " .. M.pair(p)
    end
    local region = nearPin(p) or (M.explore and M.region(p))
    local value = coords and region and (coords .. "\n" .. region) or coords or region
    local info = view.info
    if value ~= info.value then
        info.value = value
        info:SetShown(not not value)
        if value then
            local w = read(view.scroll.GetWidth, view.scroll)
            if not positive(w) or w <= 96 then info:Hide() return end
            local width = math.min(w-80, 550)
            info.label:SetSize(width-16, 0)
            info.label:SetText(value)
            info:SetSize(math.min(width, info.label:GetUnboundedStringWidth()+18), info.label:GetStringHeight()+10)
            info.label:SetSize(info:GetWidth()-16, 0)
        end
    end
end

local elapsed = 0
local tick = E.Diagnostics.Guard(M, "world", "OnUpdate", function(_, dt)
    elapsed = elapsed + dt
    if elapsed < 0.1 or InCombatLockdown() then return end
    elapsed = 0
    updateText()
end)

local function layout()
    local map = view.map
    local button = view.button
    button:ClearAllPoints()
    local bottom = read(map.GetBottom, map)
    if positive(bottom) and bottom > 44 and not read(map.IsMaximized, map) then
        button:SetSize(148, 28)
        button.label:Show()
        button:SetPoint("TOPLEFT", map, "BOTTOMLEFT", 0, -4)
    else
        -- The title's left margin is clear of the navbar and native actions.
        button:SetSize(36, 28)
        button.label:Hide()
        button:SetPoint("TOPLEFT", map, "TOPLEFT", read(map.IsMaximized, map) and 8 or 92, 0)
    end
    view.info.value = nil
    view.info:Hide()
end

local function attach(map, scroll, canvas)
    view = { map = map, scroll = scroll, canvas = canvas, pool = {} }
    M.view = view
    local root = CreateFrame("Frame", nil, map)
    root:Hide()
    root:SetAllPoints()
    root:SetFrameStrata("HIGH")
    root:SetFrameLevel(map:GetFrameLevel()+20)
    root:EnableMouse(false)
    view.root = root
    local button = W.Action(root, 0, 0, 148, 28, "EkoMaps", M.name, function() M.open() end)
    button:HookScript("OnEnter", function(self)
        W.ShowTooltip(self, M.name, (M.pins or M.navigation) and L.hint or L.world)
    end)
    button:HookScript("OnHide", W.HideTooltip)
    button:HookScript("OnLeave", W.HideTooltip)
    view.button = button
    local info = CreateFrame("Frame", nil, root)
    info:SetPoint("BOTTOM", scroll, "BOTTOM", 0, 48)
    info:EnableMouse(false)
    W.Fill(info, W.ink)
    info.label = W.Label(info, 8, 5, 1, 0, W.font.small, W.white, "CENTER")
    info.label:SetWordWrap(true)
    view.info = info

    -- Post-hooks cannot be removed. They are installed once and inert when
    -- their feature is off. Never register native canvas click handlers.
    local function refresh()
        if M.world and not InCombatLockdown() then
            M.worldChanged()
            M.refreshGuide()
        end
    end
    local refreshMap = E.Diagnostics.Guard(M, "world", "Refresh", refresh)
    for _, event in ipairs({ "OnShow", "OnHide", "OnSizeChanged" }) do map:HookScript(event, refreshMap) end
    canvas:HookScript("OnSizeChanged", refreshMap)
    if hooksecurefunc then
        if map.OnMapChanged then hooksecurefunc(map, "OnMapChanged", refreshMap) end
        if map.OnCanvasScaleChanged then
            local zoom = E.Diagnostics.Guard(M, "world", "Zoom", positionPins)
            hooksecurefunc(map, "OnCanvasScaleChanged", function()
                if view.visible then zoom() end
            end)
        end
    end
end

function M.worldChanged()
    local map = WorldMapFrame
    local visible = M.world and not InCombatLockdown() and M.available(map) and read(map.IsVisible, map)
    if M.world and not view and not InCombatLockdown() and M.available(map) then
        local scroll, canvas = map.ScrollContainer, read(map.GetCanvas, map)
        if M.available(scroll) and M.available(canvas) then attach(map, scroll, canvas) end
    end
    if not view then return end
    view.visible = visible and view.map == map and M.available(view.scroll) and M.available(view.canvas)
    M.style()
    view.root:SetShown(not not view.visible)
    view.root:SetScript("OnUpdate", nil)
    if M.terrain and view.visible then M.ShowTerrain(map) else M.ClearTerrain() end
    if not view.visible then
        for _, frame in ipairs(view.pool) do frame:Hide() end
        return
    end
    view.id = read(map.GetMapID, map)
    layout()
    refreshPins()
    if M.coords or M.explore or view.pool[1] and view.pool[1].position then
        updateText()
        view.root:SetScript("OnUpdate", tick)
    end
end
