local _, E = ...
local W, L = E.Widgets, E.L
local button

-- Addons that reshape the minimap publish GetMinimapShape. Its names list the
-- rounded parts: one corner, a side with two, or three around a corner.
local function outline()
    local ok, shape = pcall(GetMinimapShape)
    if not ok or issecretvalue and issecretvalue(shape) or type(shape) ~= "string" then return "ROUND" end
    return shape
end

local function rounded(x, y)
    local shape = outline()
    if shape == "SQUARE" then return false end
    local kind, place = shape:match("^(%u+)%-(%u+)$")
    local row, column = y > 0 and "TOP" or "BOTTOM", x < 0 and "LEFT" or "RIGHT"
    if kind == "CORNER" then return place == row .. column end
    if kind == "SIDE" then return place == row or place == column end
    if kind == "TRICORNER" then return place:find(row, 1, true) ~= nil or place:find(column, 1, true) ~= nil end
    return true
end

-- Save the unit vector, so resizing or reshaping the map never invalidates the chosen direction.
local function anchor()
    local x, y = E.db.mapX, E.db.mapY
    if type(x) ~= "number" or type(y) ~= "number" then x, y = -0.8, -0.6 end
    if not rounded(x, y) then
        local reach = math.max(math.abs(x), math.abs(y))
        if reach > 0 then x, y = x/reach, y/reach end
    end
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
    -- A new shape needs a new mask. Read the shape on the next frame, since
    -- an addon can publish it after the mask. Late addons finish loading by
    -- the end of the loading screen. Modules that draw on the minimap read
    -- the shape as they apply, so refresh them when it really changed.
    local pending
    local seen, events = outline(), CreateFrame("Frame")
    local follow = E.Diagnostics.Guard(E, "minimap", "After", function()
        pending = nil
        anchor()
        local shape = outline()
        if shape == seen then return end
        seen = shape
        E.Refresh()
    end)
    local function changed()
        if pending then return end
        pending = true
        C_Timer.After(0, follow)
    end
    if Minimap.SetMaskTexture then hooksecurefunc(Minimap, "SetMaskTexture", changed) end
    events:SetScript("OnEvent", changed)
    E.Listen(events, "PLAYER_ENTERING_WORLD")
    E.Listen(events, "LOADING_SCREEN_DISABLED")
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
