local _, E = ...
local W = {}
E.Widgets = W
W.ink = { 0.045, 0.071, 0.10, 0.98 }
W.surface = { 0.085, 0.12, 0.16, 1 }
W.raised = { 0.13, 0.19, 0.24, 1 }
W.accent = { 0.35, 0.90, 0.77, 1 }
W.muted = { 0.67, 0.75, 0.82, 1 }
W.white = { 0.94, 0.97, 1, 1 }
W.warning = { 1, 0.76, 0.42, 1 }
W.roles = { HEALER = W.accent, TANK = { 0.49, 0.75, 1, 1 }, DAMAGER = { 1, 0.62, 0.44, 1 } }

function W.Fill(parent, color)
    local t = parent:CreateTexture(nil, "BACKGROUND")
    t:SetAllPoints()
    t:SetColorTexture(unpack(color))
    return t
end

function W.Block(parent, x, y, width, height, color)
    local t = parent:CreateTexture(nil, "ARTWORK")
    t:SetPoint("TOPLEFT", x, -y)
    t:SetSize(width, height)
    t:SetColorTexture(unpack(color))
    return t
end

function W.Label(parent, x, y, width, height, font, color, justify)
    local s = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    s:SetPoint("TOPLEFT", x, -y)
    s:SetSize(width, height)
    s:SetJustifyH(justify or "LEFT")
    s:SetTextColor(unpack(color or W.white))
    return s
end

local function paint(button)
    local active, enabled = button.selected, button:IsEnabled()
    local bg = active and (button.tint or W.accent) or (button.hover and W.raised or W.surface)
    button.bg:SetColorTexture(unpack(bg))
    button.label:SetTextColor(unpack(active and W.ink or W.white))
    button:SetAlpha(enabled and 1 or 0.48)
end

function W.Button(parent, x, y, width, height, text, click)
    local b = CreateFrame("Button", nil, parent)
    b:SetPoint("TOPLEFT", x, -y)
    b:SetSize(width, height)
    b.bg = W.Fill(b, W.surface)
    b.label = W.Label(b, 3, 0, width - 6, height, "GameFontHighlight", nil, "CENTER")
    b.label:SetText(text)
    b:SetScript("OnClick", click)
    b:SetScript("OnEnter", function(self) self.hover = true paint(self) end)
    b:SetScript("OnLeave", function(self) self.hover = nil paint(self) end)
    b.SetState = function(self, active, enabled, tint)
        self.selected, self.tint = active, tint
        self:SetEnabled(enabled ~= false)
        paint(self)
    end
    return b
end

function W.Panel(name, width, height, title)
    local panel = CreateFrame("Frame", name, UIParent)
    panel:Hide()
    panel:SetSize(width, height)
    panel:SetPoint("CENTER")
    panel:SetFrameStrata("DIALOG")
    panel:SetMovable(true)
    panel:SetClampedToScreen(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    panel:SetScript("OnShow", function(self)
        self:SetScale(math.min(1, (UIParent:GetWidth()-20)/width, (UIParent:GetHeight()-20)/height))
    end)
    W.Fill(panel, W.ink)
    W.Block(panel, 0, 0, width, 2, W.accent)
    for i, size in ipairs({ 20, 13, 20 }) do
        W.Block(panel, 18, 12 + i * 7, size, 4, W.accent)
    end
    W.Label(panel, 50, 12, width - 164, 32, "GameFontNormalLarge"):SetText(title)
    W.Button(panel, width - 110, 14, 94, 28, E.L.close, function() panel:Hide() end)
    table.insert(UISpecialFrames, name)
    return panel
end
