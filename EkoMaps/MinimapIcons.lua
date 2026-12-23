local _, M = ...
local E, read = EkoSystem, M.read
local W = E.Widgets

-- The world map's symbols on the minimap, for the player's current map.
-- Every frame here is ours, unprotected and mouse-transparent, so it keeps
-- working in combat and never takes a click, ping or wheel step.
local layer, list, zone, mapWidth, mapHeight, last
local shown, spare = {}, {}
local moving, elapsed = false, 0

-- Half of a 12-unit glyph and its contour, and the room the player arrow needs.
local radius, arrow = 7, 12

local function positive(v)
    return M.number(v) and v > 0
end

local function release(point)
    local frame = shown[point]
    if not frame then return end
    shown[point] = nil
    W.HideTooltip(frame)
    frame:Hide()
    spare[#spare+1] = frame
end

local function clear()
    last = nil
    for point in pairs(shown) do release(point) end
end

local function rotates()
    return read(GetCVarBool, "rotateMinimap")
end

-- How far north has turned clockwise on the minimap. Blizzard's hybrid
-- minimap stays north-up whatever the setting says. Return nothing when the
-- client does not tell, so the icons hide instead of pointing the wrong way.
local function heading()
    local turned = rotates()
    if turned == false then return 0 end
    local ignored = turned == true and read(C_Minimap and C_Minimap.IsRotateMinimapIgnored)
    if ignored == true then return 0 end
    local facing = turned == true and ignored == false and read(GetPlayerFacing)
    if M.number(facing) then return facing end
end

local function acquire(point)
    local frame = table.remove(spare) or W.MapMarker(layer)
    frame:SetDestination(nil, point.kind, true)
    frame:SetFrameLevel(layer:GetFrameLevel() + (point.service and 0 or 1))
    shown[point] = frame
    return frame
end

local function place()
    local width, height = read(Minimap.GetWidth, Minimap), read(Minimap.GetHeight, Minimap)
    local yards = read(C_Minimap and C_Minimap.GetViewRadius)
    local angle, here = heading(), list and M.position(zone)
    if not here or not angle or not positive(yards) or not positive(width) or not positive(height)
        or math.min(width, height) <= radius*2 then return clear() end
    local square = read(GetMinimapShape) == "SQUARE"
    local now = { here.x, here.y, angle, yards, width, height, square }
    local same = last ~= nil
    for i = 1, #now do same = same and last[i] == now[i] end
    if same then return end
    last = now

    -- Blizzard fits the view radius to half the minimap's width.
    local scale = width/2/yards
    local perX, perY = mapWidth*scale, mapHeight*scale
    local edgeX, edgeY = width/2-radius, height/2-radius
    local reach = square and edgeX*edgeX + edgeY*edgeY or math.min(edgeX, edgeY)^2
    local sin, cos = math.sin(angle), math.cos(angle)
    for _, point in ipairs(list) do
        -- Turning keeps the distance. Drop the rest of the map before
        -- rotating anything or touching a frame.
        local east, north = (point.x-here.x)*perX, (here.y-point.y)*perY
        local distance = east*east + north*north
        local x, y = 0, 0
        local inside = distance <= reach
        if inside then
            x, y = east*cos + north*sin, north*cos - east*sin
            inside = not square or math.abs(x) <= edgeX and math.abs(y) <= edgeY
        end
        if inside then
            local frame = shown[point] or acquire(point)
            frame.x, frame.y = x, y
            frame:SetPoint("CENTER", layer, "CENTER", x, y)
            -- The game draws the player arrow inside the minimap, below any
            -- child frame. Let it show through the place the player stands on.
            frame:SetAlpha(distance < arrow*arrow and 0.35 or 1)
            frame:Show()
        else
            release(point)
        end
    end
end

local run, tick

-- Moving, a taxi and a rotating minimap change the view without an event for
-- each step. Standing still on a fixed minimap costs nothing.
local function schedule()
    local live = moving or read(UnitOnTaxi, "player") == true
        or list and #list > 0 and rotates() == true and read(C_Minimap and C_Minimap.IsRotateMinimapIgnored) ~= true
    layer:SetScript("OnUpdate", live and tick or nil)
end

local function rebuild()
    clear()
    zone = M.zone()
    list = zone and M.travelPoints(zone)
    mapWidth, mapHeight = read(C_Map and C_Map.GetMapWorldSize, zone)
    if not positive(mapWidth) or not positive(mapHeight) then list = nil end
    M.watchBooks("minimap", list, M.refreshIcons)
end

local function update()
    if M.zone() ~= zone then rebuild() end
    place()
    schedule()
end

local function stop()
    clear()
    list, zone, moving = nil, nil, false
    M.watchBooks("minimap")
    if not layer then return end
    layer:UnregisterAllEvents()
    layer:SetScript("OnUpdate", nil)
    layer:Hide()
end

-- One guard covers every entry, so a failure removes only these icons.
run = E.Diagnostics.Guard(M, "minimapIcons", nil, function(fn, _, ...) fn(...) end, stop)

tick = function(_, dt)
    if M.failed then return stop() end
    elapsed = elapsed + dt
    -- An empty map only needs to notice the next one.
    if elapsed < (list and #list > 0 and 0.03 or 0.5) then return end
    elapsed = 0
    run(update, "OnUpdate")
end

-- While the minimap is hovered, Minimap_OnUpdate gives GameTooltip away and
-- asks for the game's own blips on every frame. Follow it: extend a native
-- tooltip or open ours. It stops by itself over any button on the minimap.
local function hover()
    if not next(shown) or not layer:IsVisible() then return end
    local centerX, centerY = read(Minimap.GetCenter, Minimap)
    local scale = read(Minimap.GetEffectiveScale, Minimap)
    local x, y = read(GetCursorPosition)
    if not M.number(centerX) or not M.number(centerY) or not positive(scale) or not M.number(x) or not M.number(y) then return end
    x, y = x/scale-centerX, y/scale-centerY
    local owner
    local lines = {}
    for _, point in ipairs(list) do
        local frame = shown[point]
        if frame and math.abs(frame.x-x) <= radius and math.abs(frame.y-y) <= radius then
            owner = owner or frame
            if point.item then M.bookName(point, list) end
            for line in (point.name .. (point.status and "\n" .. point.status or "")):gmatch("[^\n]+") do
                lines[#lines+1] = line
            end
        end
    end
    if not owner then return end
    local native = read(GameTooltip.IsShown, GameTooltip)
    if native == true then
        W.AddTooltipLines(lines)
    elseif native == false then
        W.ShowTooltip(owner, lines[1])
        W.AddTooltipLines(lines, 2)
    end
end

local function changed(event, name)
    if event == "CVAR_UPDATE" and (M.secret(name) or name ~= "rotateMinimap") then return end
    if event == "PLAYER_STARTED_MOVING" or event == "PLAYER_STOPPED_MOVING" then
        moving = event == "PLAYER_STARTED_MOVING"
    end
    update()
end

local function create()
    layer = CreateFrame("Frame", nil, Minimap)
    layer:SetAllPoints()
    layer:EnableMouse(false)
    layer:SetScript("OnEvent", function(_, event, name) run(changed, event, event, name) end)
    local function resized(event)
        return function() if list then run(place, event) end end
    end
    layer:SetScript("OnShow", resized("OnShow"))
    layer:SetScript("OnSizeChanged", resized("OnSizeChanged"))
    -- Post-hooks cannot be removed. This one is inert without icons.
    if hooksecurefunc and type(Minimap_OnUpdate) == "function" then
        hooksecurefunc("Minimap_OnUpdate", function()
            if list and not M.failed then run(hover, "Hover") end
        end)
    end
end

local function start()
    if not layer then create() end
    for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_MAP_CHANGED", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS",
        "ZONE_CHANGED_NEW_AREA", "PLAYER_STARTED_MOVING", "PLAYER_STOPPED_MOVING", "PLAYER_CONTROL_GAINED",
        "PLAYER_CONTROL_LOST", "PLAYER_MOUNT_DISPLAY_CHANGED", "MINIMAP_UPDATE_ZOOM", "CVAR_UPDATE" }) do
        E.Listen(layer, event)
    end
    layer:Show()
    moving = read(IsPlayerMoving) == true
    rebuild()
    place()
    schedule()
end

-- Settings, flight points, area markers and books refresh the whole list.
function M.refreshIcons()
    if not M.travel or not M.minimapIcons or M.failed or not M.available(Minimap) then return stop() end
    run(start, "Refresh")
end
