local _, E = ...
local W, L = E.Widgets, E.L
local button

-- Save the unit vector, so resizing the map never invalidates the chosen direction.
local function anchor()
    local x, y = E.db.mapX, E.db.mapY
    if type(x) ~= "number" or type(y) ~= "number" then x, y = -0.8, -0.6 end
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", x * Minimap:GetWidth()/2, y * Minimap:GetHeight()/2)
end

local function stop(self)
    self.dragging = nil
    self:SetScript("OnUpdate", nil)
    self:ClearHover()
end

local function drag(self)
    if InCombatLockdown() then stop(self) return end
    local cx, cy = Minimap:GetCenter()
    if not cx or not cy then return end
    local scale = Minimap:GetEffectiveScale()
    local x, y = GetCursorPosition()
    x, y = x/scale - cx, y/scale - cy
    local length = math.sqrt(x*x + y*y)
    if length < 1 then return end
    E.db.mapX, E.db.mapY = x/length, y/length
    anchor()
end

local function create()
    local track = CreateFrame("Frame", nil, Minimap)
    track:SetAllPoints()
    button = W.IconButton(track, W.logo, E.Toggle, L.title, L.mapHint)
    button:SetFrameStrata("MEDIUM")
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnDragStart", function(self)
        if InCombatLockdown() then return end
        self.dragging = true
        self:ClearHover()
        self:SetScript("OnUpdate", E.Diagnostics.Guard(E, "minimap", "OnUpdate", drag, function() stop(self) end))
    end)
    button:SetScript("OnDragStop", stop)
    button:SetScript("OnHide", stop)
    track:SetScript("OnSizeChanged", anchor)
    E.mapButton = button
end

function E.SetupMinimap()
    if not Minimap then return end
    if button then stop(button) else create() end
    anchor()
    button:SetShown(not E.db.mapHidden)
end

function E.ToggleMinimap(visible)
    if not button or InCombatLockdown() then return end
    if type(visible) ~= "boolean" then visible = E.db.mapHidden == true end
    if visible == (not E.db.mapHidden) then return end
    local old = E.db.mapHidden
    E.undo = function()
        E.db.mapHidden = old
        button:SetShown(not old)
    end
    E.db.mapHidden = not visible
    button:SetShown(not E.db.mapHidden)
    E.Redraw()
end
