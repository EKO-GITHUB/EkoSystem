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
    if not M.available(map) or read(map.IsProtected, map) ~= false or M.stopped(key) then return end
    local get, set = map["Get" .. key], map["Set" .. key]
    local current = read(get, map)
    if not positive(current) then return end
    if state and current ~= state.applied then
        view[key] = false
        return
    end
    local base = state and state.base or current
    local target = base * factor
    if math.abs(target-current) > 0.0001 then
        if not pcall(set, map, target) then M.block(key) return end
        local actual = read(get, map)
        if not positive(actual) or math.abs(actual-target) > 0.001 then
            -- Keep an earlier change on record to finish it after combat.
            if M.locked() then M.block(key) else view[key] = false end
            return
        end
        view[key] = { base = base, applied = actual }
    end
    if factor == 1 then view[key] = nil end
end

-- Even when mapFade is off, Blizzard's driver writes alpha back toward 1
-- every frame. Temporarily remove just this map while we own its opacity.
local function handOffFade(windowed)
    local map, driver = view.map, PlayerMovementFrameFader
    if not driver or not driver.RemoveFrame or not driver.AddDeferredFrame
        or not M.available(map) or read(map.IsProtected, map) ~= false or M.paused("Alpha") then return end
    local owns = windowed and (M.fade or M.opacity ~= 100) and not M.blocked.Alpha
        and view.Alpha ~= false
    if owns and not view.detached then
        view.detached = pcall(driver.RemoveFrame, map)
    elseif not owns and view.detached then
        if read(map.IsVisible, map) then
            -- Match WorldMapMixin:OnShow. OnHide removes the registration.
            pcall(driver.AddDeferredFrame, map, 0.5, 1, 0.5, function()
                return GetCVarBool("mapFade") and not map:IsMouseOver()
            end)
        end
        view.detached = nil
    end
end

function M.style()
    if not view then return end
    local map = view.map
    local windowed = view.visible and M.available(map) and read(map.IsMaximized, map) == false
    handOffFade(windowed)
    local alpha = M.opacity
    if M.fade and M.moving then alpha = math.min(45, alpha) end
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

local nearPin
function M.pick(button)
    if not M.editable() or not (M.pins or M.navigation) or M.secret(button)
        or button ~= "MiddleButton" or read(IsModifierKeyDown) ~= false then return end
    local p = M.cursor()
    if not p or not read(view.scroll.IsMouseMotionFocus, view.scroll) then return end
    local ok, carried = pcall(GetCursorInfo)
    if ok and not M.secret(carried) and carried == nil then
        local _, saved = nearPin(p, true)
        M.open(saved or p, saved ~= nil)
    end
end

local function pin(canvas, index, active, kind, level)
    local frame = view.pool[index]
    if not frame then
        frame = W.MapMarker(canvas)
        view.pool[index] = frame
    end
    frame:SetDestination(active, kind, view.travel and view.travel.continent, M.iconScale)
    if positive(level) then frame:SetFrameLevel(level + (active and 1 or 0)) end
    return frame
end

-- A harbor and its flight master can be only a few units apart on a
-- continent. Move the boat just clear of the wing until zoom separates them.
-- Leave the underlying map coordinates intact.
local function harborOffset(frame, width, height)
    if frame.kind ~= "boat" or not view.travel.continent then return 0, 0 end
    local gap = frame.radius*2 + 2
    local best, x, y = gap*gap*2, 0, 0
    local p = frame.position
    for _, q in ipairs(view.travel) do
        if q.kind == "flight" then
            local dx, dy = (p.x-q.x)*width, (p.y-q.y)*height
            local d = dx*dx + dy*dy
            if d < best and math.abs(dx) < gap and math.abs(dy) < gap then
                best = d
                if math.abs(dx) >= math.abs(dy) then
                    x, y = (dx < 0 and -gap or gap)-dx, 0
                else
                    x, y = 0, (dy < 0 and -gap or gap)-dy
                end
            end
        end
    end
    return x, y
end

-- Leave travel icons in place. If an entrance or a book would cover an
-- earlier marker, find the shortest clear shift along either axis at the current zoom.
local function clearOffset(frame, index, width, height)
    local p, gap = frame.position, frame.radius*2 + 2
    local best, x, y = math.huge, 0, 0
    local function try(sx, sy)
        local shift = 0
        repeat
            local before = shift
            for i = 1, index-1 do
                local other = view.pool[i]
                local q = other.position
                local dx = (q.x-p.x)*width + other.shiftX
                local dy = (q.y-p.y)*height + other.shiftY
                if math.abs(dx-sx*shift) < gap-1 and math.abs(dy-sy*shift) < gap-1 then
                    shift = dx*sx + dy*sy + gap
                    if shift >= best then return end
                end
            end
        until shift == before
        local px, py = p.x*width+sx*shift, p.y*height+sy*shift
        if px >= frame.radius and px <= width-frame.radius and py >= frame.radius and py <= height-frame.radius then
            best, x, y = shift, sx*shift, sy*shift
        end
    end
    try(1, 0)
    if best > 0 then
        try(-1, 0)
        try(0, 1)
        try(0, -1)
    end
    return x, y
end

-- Cities can hold more services than fit side by side. Look for a free spot
-- within two marker widths and otherwise leave the marker in place. The grid
-- limits each lookup to nearby markers, so a zoom step stays inexpensive.
-- Its cells follow the icon size. All symbols on one map share that size.
local around = { {0, 0}, {1, 0}, {-1, 0}, {0, 1}, {0, -1}, {1, 1}, {-1, 1}, {1, -1}, {-1, -1},
    {2, 0}, {-2, 0}, {0, 2}, {0, -2} }
local nothing = {}
local function cell(grid, pitch, x, y)
    return grid[math.floor(x/pitch)*8192 + math.floor(y/pitch)] or nothing
end

local function occupy(grid, pitch, x, y)
    local key = math.floor(x/pitch)*8192 + math.floor(y/pitch)
    grid[key] = grid[key] or {}
    table.insert(grid[key], { x, y })
end

local function serviceOffset(frame, grid, width, height)
    local p, radius = frame.position, frame.radius
    local size, pitch = radius*2, radius*2+2
    local x, y = p.x*width, p.y*height
    for _, step in ipairs(around) do
        local sx, sy = step[1]*pitch, step[2]*pitch
        local px, py = x+sx, y+sy
        local free = px >= radius and px <= width-radius and py >= radius and py <= height-radius
        for i = -1, 1 do
            for j = -1, 1 do
                for _, q in ipairs(free and cell(grid, pitch, px+i*pitch, py+j*pitch) or nothing) do
                    if math.abs(q[1]-px) < size and math.abs(q[2]-py) < size then free = false break end
                end
            end
        end
        if free then return sx, sy end
    end
    return 0, 0
end

-- Blizzard scrolls and clips the canvas itself. Anchor the center in canvas
-- units and cancel only its zoom so pins stay legible at every zoom level.
local function positionPins()
    if not view.visible then return end
    local canvas = view.canvas
    if not M.available(canvas) then return end
    local width, height, zoom = read(canvas.GetWidth, canvas), read(canvas.GetHeight, canvas), read(canvas.GetScale, canvas)
    local grid = {}
    for i, frame in ipairs(view.pool) do
        local p = frame.position
        if p and positive(width) and positive(height) and positive(zoom) then
            frame:ClearAllPoints()
            frame:SetScale(1/zoom)
            if p.service then
                frame.shiftX, frame.shiftY = serviceOffset(frame, grid, width*zoom, height*zoom)
            elseif frame.kind == "book" or frame.kind == "dungeon" then
                frame.shiftX, frame.shiftY = clearOffset(frame, i, width*zoom, height*zoom)
            else
                frame.shiftX, frame.shiftY = harborOffset(frame, width*zoom, height*zoom)
            end
            if frame.kind then
                occupy(grid, frame.radius*2+2, width*p.x*zoom + frame.shiftX, height*p.y*zoom + frame.shiftY)
            end
            frame:SetPoint("CENTER", canvas, "TOPLEFT", width*p.x*zoom + frame.shiftX, -height*p.y*zoom - frame.shiftY)
            frame:Show()
        else
            frame:Hide()
        end
    end
end

local function pinLevel(name)
    local levels = read(view.map.GetPinFrameLevelsManager, view.map)
    return M.table(levels) and read(levels.GetFrameLevelStart, levels, name)
end

local function refreshPins()
    M.watchBooks("world", view.travel, M.refreshTravel, M.updateMapText)
    local index = 0
    local function add(p, level, active, kind)
        if p and p.id == view.id then
            index = index + 1
            pin(view.canvas, index, active, kind, level).position = p
        end
    end
    if view.travel and #view.travel > 0 then
        -- Flight points sit below quest objectives. Reset pooled waypoint
        -- frames to the canvas child level if that layer is unavailable.
        local level = pinLevel("PIN_FRAME_LEVEL_FLIGHT_POINT")
        if not positive(level) then
            local base = read(view.canvas.GetFrameLevel, view.canvas)
            level = M.number(base) and base+1
        end
        if level then
            -- Services stay beneath every other marker.
            for _, p in ipairs(view.travel) do add(p, p.service and level-1 or level, nil, p.kind) end
        end
    end
    local waypoint = (M.pins or M.destination) and pinLevel("PIN_FRAME_LEVEL_WAYPOINT_LOCATION")
    if M.pins then
        for _, p in ipairs(M.places()) do add(p, waypoint) end
    end
    add(M.destination, waypoint, true)
    for i = index+1, #view.pool do view.pool[i].position = nil end
    positionPins()
end

nearPin = function(p, savedOnly)
    if not p then return end
    local canvas = view.canvas
    local width, height, zoom = read(canvas.GetWidth, canvas), read(canvas.GetHeight, canvas), read(canvas.GetScale, canvas)
    if not positive(width) or not positive(height) or not positive(zoom) then return end
    -- Personal pins take precedence. At a busy harbor, prefer the nearest
    -- travel marker so the player can read both destinations before zooming.
    local nearest, distance
    for i = #view.pool, 1, -1 do
        local frame = view.pool[i]
        local q = frame.position
        if q and savedOnly and frame.kind then break end
        if q and frame:IsShown() and (not savedOnly or q ~= M.destination) and p.id == q.id then
            local dx = math.abs((q.x-p.x)*width*zoom + frame.shiftX)
            local dy = math.abs((q.y-p.y)*height*zoom + frame.shiftY)
            if dx <= frame.radius and dy <= frame.radius then
                if not frame.kind then
                    -- Match the drawn marker. The point keeps its plain name.
                    local icon = W.GlyphText(frame.active and "compass" or "EkoMaps", frame.active and W.warning)
                    return icon .. " · " .. q.name, q
                end
                -- A travel marker wins over any service it still touches.
                local d = dx*dx + dy*dy + (q.service and 1000 or 0)
                if not distance or d < distance or d == distance and q.linkPOI then nearest, distance = q, d end
            end
        end
    end
    if nearest then return nearest.name, nearest, nearest.kind end
end

-- Map links sit above the canvas. Only take over a native pin click for
-- the live link that supplied this exact crossing, never a nearby POI.
local function crossingHandler(p)
    local map = view.map
    if not p or M.secret(p.kind) or p.kind ~= "crossing" or not M.id(p.targetMap) or p.targetMap == p.id
        or M.blocked.MapID or not view.visible
        or not M.travel or not M.travel.crossing or not M.editable()
        or not M.available(map) or read(map.IsProtected, map) ~= false then return end
    if view.canvasClick and read(view.scroll.IsMouseMotionFocus, view.scroll) then return "canvasClick" end
    if not p.linkPOI or not view.pinClick then return end
    local foci = read(GetMouseFoci)
    local pin = M.table(foci) and foci[1]
    if M.available(pin) and read(pin.IsProtected, pin) == false
        and not M.secret(pin.pinTemplate) and pin.pinTemplate == "MapLinkPinTemplate"
        and read(pin.GetMap, pin) == map and read(pin.GetLinkedUIMapID, pin) == p.targetMap
        and M.table(pin.poiInfo) and M.id(pin.poiInfo.areaPoiID) and pin.poiInfo.areaPoiID == p.linkPOI then
        return "pinClick"
    end
end

local function openCrossing(map, button, handler, x, y)
    if M.secret(button) or button ~= "LeftButton" or read(IsModifierKeyDown) ~= false
        or not M.editable() or not view.visible or not M.available(map) or map ~= view.map
        or not read(map.IsVisible, map) or read(map.GetMapID, map) ~= view.id
        or not M.available(view.scroll) or not M.available(view.canvas) then return end
    local cursor
    if handler == "pinClick" then cursor = M.cursor()
    else cursor = M.point(view.id, x, y) end
    local _, p = nearPin(cursor)
    if crossingHandler(p) ~= handler then return end
    local ok, carried = pcall(GetCursorInfo)
    if not ok or M.secret(carried) or carried ~= nil or not M.zoneMap(view.id) or not M.zoneMap(p.targetMap) then return end
    if not pcall(map.SetMapID, map, p.targetMap) then M.block("MapID") return end
    -- A client can silently decline a switch. Leave the click unclaimed.
    return read(map.GetMapID, map) == p.targetMap
end

local function canvasClick(map, button, x, y)
    local ok, handled = E.Diagnostics.Call(M.name, "crossing", "Canvas", openCrossing, map, button, "canvasClick", x, y)
    return ok and handled
end

local function pinClick(map, action, button)
    local actions = MapCanvasMixin and MapCanvasMixin.MouseAction
    if not actions or M.secret(action) or action ~= actions.Click then return end
    local ok, handled = E.Diagnostics.Call(M.name, "crossing", "Pin", openCrossing, map, button, "pinClick")
    return ok and handled
end

-- Run after Blizzard's waypoint and group handlers. Use the same callback
-- and priority to unregister, even after navigating through several zones.
-- Combat leaves the registration as it is. The handlers ignore every click.
local function crossingClicks()
    local map = view.map
    if M.locked() or not M.available(map) or read(map.IsProtected, map) ~= false then return end
    local active = view.visible and M.travel and M.travel.crossing and not M.blocked.MapID
        and not M.secret(map.SetMapID) and type(map.SetMapID) == "function"
    local function listen(key, handler, add, remove, enabled)
        if enabled and not view[key] and add and remove then
            view[key] = pcall(add, map, handler, -1)
        elseif not enabled and view[key] and pcall(remove, map, handler, -1) then
            view[key] = nil
        end
    end
    listen("canvasClick", canvasClick, map.AddCanvasClickHandler, map.RemoveCanvasClickHandler, active)
    listen("pinClick", pinClick, map.AddGlobalPinMouseActionHandler, map.RemoveGlobalPinMouseActionHandler,
        active and MapCanvasMixin and MapCanvasMixin.MouseAction and MapCanvasMixin.MouseAction.Click)
end

local function updateText(force)
    local p = M.cursor()
    local coords
    if M.coords then
        local here, there = M.pair(M.position(view.id)), M.pair(p)
        if view.headerCoords then
            view.numbers.here:SetText(here)
            view.numbers.there:SetText(there)
        else
            coords = L.player .. " " .. here .. "    " .. L.cursor .. " " .. there
        end
    end
    local terrain = view.terrain and view.terrain.highlight and view.terrain
    local region, marker, kind = nearPin(p)
    local status, symbol
    if kind == "book" then
        if marker.item then region = M.bookName(marker, view.travel) end
        status, symbol = marker.status, marker.symbol
    end
    region = region or ((M.explore or terrain) and M.region(p, terrain))
    local value = coords and region and (coords .. "\n" .. region) or coords or region
    local info = view.info
    if force or value ~= info.value or info.status ~= status then
        info.value, info.status = value, status
        info:SetShown(not not value)
        if info.line and not status then info.line:Hide() end
        if value then
            local w = read(view.scroll.GetWidth, view.scroll)
            if not positive(w) or w <= 96 or status and w <= 116 then info:Hide() return end
            local width = math.min(w-80, 550)
            info.label:SetSize(width-16, 0)
            info.label:SetText(value)
            local body = math.min(width-16, info.label:GetUnboundedStringWidth()+2)
            local extra = 0
            if status then
                if not info.line then
                    info.line = W.StatusLine(info)
                    info.line:SetPoint("BOTTOM", 0, 5)
                end
                info.line:Display(status, symbol, width-16)
                body = math.max(body, info.line:GetWidth())
                extra = info.line:GetHeight()+4
            end
            info.label:SetSize(body, 0)
            info:SetSize(body+16, info.label:GetStringHeight()+10+extra)
        end
    end
end

local elapsed = 0
local tick = E.Diagnostics.Guard(M, "world", "OnUpdate", function(_, dt)
    elapsed = elapsed + dt
    if elapsed < 0.1 then return end
    elapsed = 0
    updateText()
end)

function M.updateMapText()
    local active = view.visible and (M.coords or M.explore or view.terrain and view.terrain.highlight
        or view.pool[1] and view.pool[1].position)
    view.root:SetScript("OnUpdate", active and tick or nil)
    if active then
        updateText()
    else
        view.info.value = nil
        view.info:Hide()
    end
end

function M.refreshTravel()
    if not M.travel or not M.drawable() or not view or not view.visible then return end
    if not M.available(view.map) or not M.available(view.canvas) or not M.available(view.scroll) then return end
    view.travel = M.travelPoints(view.id)
    refreshPins()
    M.updateMapText()
end

-- A tool that waits for the end of combat stays in place and says why.
function M.describeTool(button, text)
    button:SetMotionScriptsWhileDisabled(true)
    function button:Describe()
        local title, hint = text()
        if not self:IsEnabled() then hint = E.L.locked end
        W.ShowTooltip(self, title, hint)
    end
    button:HookScript("OnEnter", button.Describe)
    button:HookScript("OnLeave", W.HideTooltip)
    button:HookScript("OnHide", W.HideTooltip)
end

local function pauseTools()
    local ready = not M.locked()
    for _, button in ipairs({ view.button, view.gear, view.travelButton }) do
        if button:IsEnabled() ~= ready then
            button:SetState(button.selected, ready)
            if GameTooltip and GameTooltip:IsOwned(button) then button:Describe() end
        end
    end
end

local function layout()
    local map, button, info = view.map, view.button, view.info
    local width = read(map.GetWidth, map)
    local full = read(map.IsMaximized, map)
    button:ClearAllPoints()
    button.glyph:ClearAllPoints()
    view.gear:Hide()
    view.title:Hide()
    view.numbers:Hide()
    view.headerCoords = false
    if view.styled and positive(width) and width >= 340 then
        -- The native 67-unit spacer reserves 24 units for the title and
        -- 33 for navigation. Keep both of Blizzard's right-hand buttons.
        button.label:Hide()
        local w, h = full and 28 or 40, full and 24 or 28
        view.eye:ClearAllPoints()
        view.eye:SetSize(w, h)
        view.eye:SetPoint("TOPLEFT", map, "TOPLEFT", full and 6 or 12, full and 0 or -3)
        view.eye:Show()
        button:SetSize(w, h)
        button:SetPoint("TOPLEFT", map, "TOPLEFT", full and 38 or 12, full and 0 or -35)
        button.glyph:SetSize(20, 20)
        button.glyph:SetPoint("CENTER")
        view.gear:SetPoint("TOPRIGHT", map, "TOPRIGHT", -view.skin.gearInset, 0)
        view.gear:Show()
        local start = full and 74 or 96
        view.travelButton:Show()
        view.travelButton:Refresh()
        local remaining = width-start-132
        if M.coords then
            local numbers = view.numbers
            numbers:Measure()
            if remaining >= numbers:GetWidth()+120 then
                remaining = remaining-numbers:GetWidth()-8
                numbers:Show()
                view.headerCoords = true
            end
        end
        if view.skin.title then
            local title = view.title
            title:ClearAllPoints()
            title:SetPoint("TOPLEFT", map, "TOPLEFT", start, 0)
            title:SetSize(remaining, 24)
            title:SetText(L.world)
            title:Show()
        end
    else
        -- Unsupported or protected layouts keep the native title intact.
        view.travelButton:Hide()
        view.eye:Hide()
        local bottom = read(map.GetBottom, map)
        local outside = positive(bottom) and bottom > 44 and not full
        button:SetSize(outside and 148 or 36, 28)
        button.label:SetShown(outside)
        button.glyph:SetSize(20, 20)
        button.glyph:SetPoint("TOPLEFT", 10, -4)
        if outside then
            button:SetPoint("TOPLEFT", map, "BOTTOMLEFT", 0, -4)
        else
            button:SetPoint("TOPLEFT", map, "TOPLEFT", full and 8 or 92, 0)
        end
    end
    pauseTools()
    info.value = nil
    info:Hide()
end

local function attach(map, scroll, canvas)
    view = { map = map, scroll = scroll, canvas = canvas, pool = {}, inspect = false }
    M.view = view
    local root = CreateFrame("Frame", nil, map)
    root:Hide()
    root:SetAllPoints()
    root:SetFrameStrata("HIGH")
    root:SetFrameLevel(map:GetFrameLevel()+20)
    root:EnableMouse(false)
    view.root = root
    M.Window.attach(view, setProperty)
    local button = W.Action(root, 0, 0, 148, 28, "EkoMaps", M.name, function() M.open() end)
    M.describeTool(button, function() return M.name, (M.pins or M.navigation) and L.hint or L.world end)
    view.button = button
    local eye = W.Action(root, 0, 0, 40, 28, "eye", nil, function()
        if not M.drawable() or not view.visible or not view.missing or view.missing == 0 then return end
        view.inspect = not view.inspect
        M.updateTerrain()
    end)
    if eye.SetMotionScriptsWhileDisabled then eye:SetMotionScriptsWhileDisabled(true) end
    eye.glyph:ClearAllPoints()
    eye.glyph:SetPoint("CENTER")
    view.eye = eye
    view.describeEye = function(self)
        if not view.visible or not self:IsVisible() then return end
        local hint = L.highlightHint
        if not view.missing then hint = L.highlightUnavailable
        elseif view.missing == 0 then hint = L.fullyExplored
        elseif next(view.terrain.optional) then
            hint = view.inspect and L.optionalCount:format(view.missing) or L.optionalHint
        elseif view.inspect then hint = L.unexploredCount:format(view.missing) end
        local rows, unknown = M.terrainChecklist(view)
        if unknown then
            local check = L.checkAchievement:format(unknown)
            hint = view.missing == 0 and check or hint .. "\n" .. check
        end
        view.checklist = view.checklist or W.ChecklistTooltip(self)
        view.checklist:Display(L.highlight, hint, rows)
    end
    eye:HookScript("OnEnter", view.describeEye)
    view.title = W.Label(root, 0, 0, 1, 24, W.font.title)
    view.title:SetWordWrap(false)
    view.numbers = W.MapCoordinates(root, L.player, L.cursor)
    view.numbers:SetPoint("TOPRIGHT", map, "TOPRIGHT", -130, 0)
    local gear = W.Action(root, 0, 0, 24, 24, "general", nil, M.settings, "ghost")
    gear:ClearAllPoints()
    M.describeTool(gear, function() return E.L.title end)
    view.gear = gear
    view.travelButton = M.travelMenu(root, gear)
    local info = CreateFrame("Frame", nil, root)
    info:SetPoint("BOTTOM", scroll, "BOTTOM", 0, 48)
    info:EnableMouse(false)
    W.Fill(info, W.ink)
    info.label = W.Label(info, 8, 5, 1, 0, W.font.small, W.white, "CENTER")
    info.label:SetWordWrap(true)
    view.info = info
    W.OnFontChanged(info.label, function()
        if view.visible and info:IsVisible() then updateText(true) end
    end)

    -- Post-hooks cannot be removed. They are installed once and inert when
    -- their feature is off. Crossing click handlers are removable.
    local function refresh(resized)
        if M.world then
            M.worldChanged(resized == true)
            M.refreshGuide()
        end
    end
    local refreshMap = E.Diagnostics.Guard(M, "world", "Refresh", refresh)
    map:HookScript("OnShow", function()
        -- OnMapChanged may precede the native fader registration on show.
        view.detached = nil
        refreshMap()
    end)
    map:HookScript("OnHide", refreshMap)
    local function resize() refreshMap(true) end
    map:HookScript("OnSizeChanged", resize)
    canvas:HookScript("OnSizeChanged", resize)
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

-- Remove only what EkoMaps drew. The native frames are restored separately.
function M.clearMap()
    if not view then return end
    view.root:Hide()
    view.travel = nil
    M.watchBooks("world")
    for _, frame in ipairs(view.pool) do
        frame.position = nil
        frame:Hide()
    end
    M.ClearTerrain()
end

-- The same path draws the map before, during and after combat. In combat each
-- native change still checks its own frame, and crossing clicks wait.
function M.worldChanged(resized)
    local map = WorldMapFrame
    local visible = M.world and M.available(map) and read(map.IsVisible, map)
    if M.world and not view and M.available(map) then
        local scroll, canvas = map.ScrollContainer, read(map.GetCanvas, map)
        if M.available(scroll) and M.available(canvas) then attach(map, scroll, canvas) end
    end
    if not view then return end
    view.visible = visible and view.map == map and M.available(view.scroll) and M.available(view.canvas)
    crossingClicks()
    if not view.visible then view.travelButton.menu:Hide() end
    M.Window.update(resized)
    M.style()
    view.styled = M.mapStyle(view)
    view.root:SetShown(not not view.visible)
    if view.visible then
        layout()
        local id = read(map.GetMapID, map)
        if not resized or view.id ~= id then view.travel = M.travelPoints(id) end
        view.id = id
        refreshPins()
    else
        M.clearMap()
    end
    M.updateTerrain(resized)
end
