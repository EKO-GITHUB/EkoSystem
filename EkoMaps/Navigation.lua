local _, M = ...
local E, L = EkoSystem, M.L
local W = E.Widgets

-- Compute a clockwise map bearing in yards, retaining a cardinal fallback
-- for clients or situations without an accessible player heading.
local compass = {}
for direction in L.compass:gmatch("%S+") do compass[#compass+1] = direction end

-- Yards east and north to a target on another map of the same world. Keep both
-- projections until either map changes, so a tick only reads the position.
local function across(target)
    local zone = M.zone()
    local p = M.position(zone)
    if not p then return end
    local link = M.link
    if not link or link.target ~= target or link.zone ~= zone then
        link = { target = target, zone = zone }
        M.link = link
        local here, there = M.worldRect(zone), M.worldRect(target.id)
        if here and there and here.world == there.world then
            link.here = here
            link.north, link.west = M.worldPoint(there, target)
        end
    end
    if not link.here then return end
    local north, west = M.worldPoint(link.here, p)
    return west-link.west, link.north-north
end

local function bearing(target, label)
    local p = M.position(target.id)
    local east, north
    if p then
        local width, height = M.read(C_Map and C_Map.GetMapWorldSize, target.id)
        if not M.number(width) or not M.number(height) or width == 0 or height == 0 then
            local player = L.player .. " " .. M.pair(p)
            return label == M.pair(target) and player or player .. "   /   " .. M.pair(target)
        end
        east, north = width * (target.x-p.x), height * (p.y-target.y)
    else
        east, north = across(target)
        if not east then
            local map = M.mapName(target.id)
            return label == M.pair(target) and map or map .. "   ·   " .. M.pair(target)
        end
    end
    local distance = math.sqrt(east*east + north*north)
    if distance < 1 then return L.arrived end
    local heading = math.atan2(east, north)
    local sector = math.floor(heading * 4/math.pi + 0.5) % 8
    local yards = math.floor(distance+0.5)
    return L.distance:format(compass[sector+1], yards), heading, L.range:format(yards), not p
end

local function anchor(bar)
    local position = E.Profiles.get(E.db, E.context, M.name, "account", "position")
    bar:ClearAllPoints()
    if M.table(position) and M.number(position.x) and M.number(position.y) then
        bar:SetPoint("TOP", UIParent, "BOTTOMLEFT", UIParent:GetWidth()*position.x, UIParent:GetHeight()*position.y)
    else
        bar:SetPoint("BOTTOM", UIParent, "CENTER", 0, 80)
    end
end

local function display(bar, name, detail, angle)
    if not bar:Layout(name, detail, angle) then return bar:Hide() end
    anchor(bar)
    bar:Show()
end

-- WoW facing increases counterclockwise from north. Only sample facing
-- between position updates, including when turning in place.
local function turn(bar, force)
    local facing
    if bar.bearing and not M.stopped("Facing", bar) and type(GetPlayerFacing) == "function" then
        local ok, value = pcall(GetPlayerFacing)
        if ok then
            facing = value
        else
            M.block("Facing", bar)
            bar:SetScript("OnUpdate", nil)
        end
    end
    local angle = M.number(facing) and bar.bearing + facing or nil
    if force or bar.arrow:IsShown() ~= (angle ~= nil) then
        display(bar, bar.name, angle and bar.range or bar.fallback, angle)
    elseif angle then
        bar:Turn(angle)
    end
end

local rotate = E.Diagnostics.Guard(M, "navigation", "OnUpdate", function(bar)
    turn(bar)
end)

function M.updateRoute()
    local p = M.destination
    if p and M.drawable() and not (M.sample and M.sample:IsShown()) then
        M.route = M.route or W.Waypoint()
        local bar = M.route
        local outside
        bar.fallback, bar.bearing, bar.range, outside = bearing(p, M.destinationLabel)
        bar.name = M.destinationLabel
        if outside then
            -- Tell which zone the arrow points to, unless the name already does.
            local map = M.mapName(p.id)
            bar.name = p.name:find(map, 1, true) and p.name or p.name .. " · " .. map
        end
        turn(bar, true)
        bar:SetScript("OnUpdate", bar.bearing and not M.stopped("Facing", bar) and GetPlayerFacing and rotate or nil)
    elseif M.route then
        M.route:SetScript("OnUpdate", nil)
        M.route:Hide()
    end
end

function M.endSample()
    if not M.sample then return end
    M.sample:StopMovingOrSizing()
    M.sample:Hide()
end

function M.placeRoute()
    if not M.editable() or not M.navigation then return end
    if not M.sample then
        local bar = W.Waypoint()
        M.sample = bar
        bar:EnableMouse(true)
        bar:SetMovable(true)
        bar:SetFrameStrata("DIALOG")
        bar:RegisterForDrag("LeftButton")
        bar:SetScript("OnDragStart", function()
            if M.editable() then bar:StartMoving() end
        end)
        bar:SetScript("OnDragStop", function()
            if not M.editable() or not bar:IsVisible() then return end
            M.endSample()
            local x, y = bar:GetLeft(), bar:GetTop()
            if M.number(x) and M.number(y) then
                E.Edit(M, "account", "position", {
                    x = (x + bar:GetWidth()/2)/UIParent:GetWidth(), y = y/UIParent:GetHeight(),
                })
            end
        end)
        bar:SetScript("OnMouseUp", function(_, key)
            if M.editable() and key == "RightButton" and bar:IsVisible() then
                M.endSample()
                E.Edit(M, "account", "position", nil)
            end
        end)
    end
    if M.sample:IsShown() then
        M.endSample()
    else
        M.sample:SetFrameLevel(M.panel:GetFrameLevel()+16)
        display(M.sample, L.sample, L.range:format(120), math.pi/6)
    end
    M.updateRoute()
end

-- Name, map and coordinates, without repeating a map that ends the name.
function M.placeText(p)
    local map, pair = M.mapName(p.id), M.pair(p)
    local where = map .. "   ·   " .. pair
    if p.name == where then return where end
    return p.name .. "   ·   " .. (p.name:sub(-#map) == map and pair or where)
end

-- This is a private destination. No calls to C_SuperTrack, tracking CVars,
-- or native waypoint setters, including on clients where those are disabled.
function M.navigate(p, keepEditor)
    if not M.editable() or not M.navigation then return end
    if p and not M.point(p.id, p.x, p.y) then return end
    M.destination, M.destinationLabel = p, nil
    if p then
        local pair = M.pair(p)
        M.destinationLabel = p.name == M.mapName(p.id) .. "   ·   " .. pair and pair or p.name
    end
    if M.panel and not keepEditor then M.panel:Hide() end
    M.refresh()
end
