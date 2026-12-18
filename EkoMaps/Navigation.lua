local _, M = ...
local E, L = EkoSystem, M.L
local W = E.Widgets

-- Compass bearings are relative to map north, independent of character
-- facing. Convert each axis separately because maps are rarely square.
local compass = {}
for direction in L.compass:gmatch("%S+") do compass[#compass+1] = direction end

function M.bearing(target)
    local p = M.position(target.id)
    if not p then return M.mapName(target.id) .. "   ·   " .. M.pair(target) end
    local width, height = M.read(C_Map and C_Map.GetMapWorldSize, target.id)
    if not M.number(width) or not M.number(height) or width == 0 or height == 0 then
        return L.player .. " " .. M.pair(p) .. "   /   " .. M.pair(target)
    end
    local east, north = width * (target.x-p.x), height * (p.y-target.y)
    local distance = math.sqrt(east*east + north*north)
    if distance < 1 then return L.arrived end
    local sector = math.floor(math.atan2(east, north) * 4/math.pi + 0.5) % 8
    return L.distance:format(compass[sector+1], math.floor(distance+0.5))
end

local function anchor(bar)
    local position = E.Profiles.get(E.db, E.context, M.name, "account", "position")
    local x, y = 0.5, 0.94
    if M.table(position) and M.number(position.x) and M.number(position.y) then
        x, y = position.x, position.y
    end
    bar:ClearAllPoints()
    bar:SetPoint("TOP", UIParent, "BOTTOMLEFT", UIParent:GetWidth()*x, UIParent:GetHeight()*y)
end

local function display(bar, name, detail)
    if not bar:Layout(name, detail) then return bar:Hide() end
    bar:SetProgress(nil)
    anchor(bar)
    bar:Show()
end

function M.updateRoute()
    local p = M.destination
    if p and not InCombatLockdown() and not (M.sample and M.sample:IsShown()) then
        M.route = M.route or W.ProgressBar()
        display(M.route, p.name, M.bearing(p))
    elseif M.route then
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
        local bar = W.ProgressBar()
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
        display(M.sample, L.sample, L.distance:format(compass[1], 120))
    end
    M.updateRoute()
end

-- This is a private destination. No calls to C_SuperTrack, tracking CVars,
-- or native waypoint setters, including on clients where those are disabled.
function M.navigate(p)
    if not M.editable() or not M.navigation then return end
    if p and not M.point(p.id, p.x, p.y) then return end
    M.destination = p
    if M.panel then M.panel:Hide() end
    M.refresh()
end

local function command(input)
    if not E.context or M.failed or M.secret(input) then return end
    if InCombatLockdown() then return W.Message(M.name, E.L.locked) end
    input = (input or ""):match("^%s*(.-)%s*$")
    if input == "" then return M.open() end
    if not M.navigation then return W.Message(M.name, L.navigation .. "   /   " .. E.L.no) end
    if input:lower() == "clear" then return M.navigate(nil) end
    local x, y = input:match("^(%S+)%s+(%S+)$")
    local p = M.parse(M.shownMap(), x, y)
    if not p then return W.Message(M.name, L.usage) end
    p.name = M.mapName(p.id) .. "   ·   " .. M.pair(p)
    M.navigate(p)
end

SLASH_EKOMAPS1 = "/ekomap"
SlashCmdList.EKOMAPS = E.Diagnostics.Guard(M, "navigation", "Slash", command)
M.commands = { { "/ekomap", L.usage } }
