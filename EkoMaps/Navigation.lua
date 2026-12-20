local _, M = ...
local E, L = EkoSystem, M.L
local W = E.Widgets

-- Compute a clockwise map bearing in yards, retaining a cardinal fallback
-- for clients or situations without an accessible player heading.
local compass = {}
for direction in L.compass:gmatch("%S+") do compass[#compass+1] = direction end

local function bearing(target, label)
    local p = M.position(target.id)
    if not p then
        local map = M.mapName(target.id)
        return label == M.pair(target) and map or map .. "   ·   " .. M.pair(target)
    end
    local width, height = M.read(C_Map and C_Map.GetMapWorldSize, target.id)
    if not M.number(width) or not M.number(height) or width == 0 or height == 0 then
        local player = L.player .. " " .. M.pair(p)
        return label == M.pair(target) and player or player .. "   /   " .. M.pair(target)
    end
    local east, north = width * (target.x-p.x), height * (p.y-target.y)
    local distance = math.sqrt(east*east + north*north)
    if distance < 1 then return L.arrived end
    local heading = math.atan2(east, north)
    local sector = math.floor(heading * 4/math.pi + 0.5) % 8
    local yards = math.floor(distance+0.5)
    return L.distance:format(compass[sector+1], yards), heading, L.range:format(yards)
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
    if bar.bearing and not bar.blocked and type(GetPlayerFacing) == "function" then
        local ok, value = pcall(GetPlayerFacing)
        if ok then
            facing = value
        else
            bar.blocked = true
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
    if not InCombatLockdown() then turn(bar) end
end)

function M.updateRoute()
    local p = M.destination
    if p and not InCombatLockdown() and not (M.sample and M.sample:IsShown()) then
        M.route = M.route or W.Waypoint()
        local bar = M.route
        bar.name = M.destinationLabel
        bar.fallback, bar.bearing, bar.range = bearing(p, bar.name)
        turn(bar, true)
        bar:SetScript("OnUpdate", bar.bearing and not bar.blocked and GetPlayerFacing and rotate or nil)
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
