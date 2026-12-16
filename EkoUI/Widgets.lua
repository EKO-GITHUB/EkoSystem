local _, E = ...
local W = {}
E.Widgets = W
-- Shared visual contract. Keep these tokens in sync with docs/DESIGN_LANGUAGE.md.
local function rgb(hex)
    return { tonumber(hex:sub(1,2), 16)/255, tonumber(hex:sub(3,4), 16)/255,
        tonumber(hex:sub(5,6), 16)/255, 1 }
end
local silver = "CFDEEF"
W.ink = rgb("081427")
W.surface = rgb("142746")
W.raised = rgb("284367")
W.accent = rgb(silver)
W.muted = rgb("C1D2E8")
W.white = rgb("F3F7FF")
W.warning = rgb("FFD18A")
W.roles = { HEALER = rgb("C8BFFF"), TANK = rgb("9CCAFF"), DAMAGER = rgb("FFB0BA") }
W.font = { title = "GameFontNormalLarge", body = "GameFontHighlight", small = "GameFontHighlightSmall" }
W.logo = [[Interface\AddOns\EkoSystem\EkoUI\Media\EkoSystem.tga]]

function W.Message(source, message)
    print("|cff" .. silver .. source .. "|r  " .. message)
end

function W.Tint(stripe, label, tone)
    stripe:SetColorTexture(unpack(tone))
    label:SetTextColor(unpack(tone))
end

function W.SetIcon(region, asset)
    region:SetTexture(asset)
end

function W.Icon(parent, x, y, size, asset)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", x, -y)
    icon:SetSize(size, size)
    W.SetIcon(icon, asset)
    return icon
end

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

local function readable(s, font)
    local path, size = s:GetFont()
    local minimum = font == W.font.title and 19 or font == W.font.small and 14 or 15
    if path then s:SetFont(path, math.max(size, minimum), "") end
    s:SetShadowOffset(0, 0)
end

function W.Label(parent, x, y, width, height, font, color, justify)
    local s = parent:CreateFontString(nil, "OVERLAY", font or W.font.body)
    readable(s, font)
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
    button.marker:SetShown(active == true)
    button:SetAlpha(enabled and 1 or 0.72)
end

function W.Button(parent, x, y, width, height, text, click, icon)
    local b = CreateFrame("Button", nil, parent)
    b:SetPoint("TOPLEFT", x, -y)
    b:SetSize(width, height)
    b.bg = W.Fill(b, W.surface)
    if icon then b.icon = W.Icon(b, 6, (height-20)/2, 20, icon) end
    local inset = icon and 30 or 4
    b.label = W.Label(b, inset, 0, width - inset - 4, height, W.font.body, nil, "CENTER")
    b.label:SetText(text)
    b.marker = W.Block(b, 0, 0, 3, height, W.ink)
    b.marker:Hide()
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

function W.ShowTooltip(owner, title, hint)
    if not GameTooltip or not title then return end
    GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
    GameTooltip:SetText(title, W.white[1], W.white[2], W.white[3])
    if hint then GameTooltip:AddLine(hint, W.muted[1], W.muted[2], W.muted[3], true) end
    GameTooltip:Show()
end

function W.HideTooltip(owner)
    if GameTooltip and GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
end

function W.IconButton(parent, asset, click, title, hint)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(24, 24)
    b.rim = W.Fill(b, W.accent)
    b.icon = W.Icon(b, 1, 1, 22, asset)
    b:SetScript("OnClick", click)
    b:SetScript("OnEnter", function(self)
        self.rim:SetColorTexture(unpack(W.white))
        W.ShowTooltip(self, title, hint)
    end)
    b.ClearHover = function(self)
        self.rim:SetColorTexture(unpack(W.accent))
        W.HideTooltip(self)
    end
    b:SetScript("OnLeave", b.ClearHover)
    return b
end

function W.Close(parent, x, y, click, hint)
    local b = W.Button(parent, x, y, 32, 32, "", click)
    for _, sign in ipairs({ -1, 1 }) do
        local line = b:CreateLine(nil, "OVERLAY")
        line:SetColorTexture(unpack(W.white))
        line:SetThickness(2)
        line:SetStartPoint("CENTER", b, -6, sign*6)
        line:SetEndPoint("CENTER", b, 6, -sign*6)
    end
    b:SetScript("OnEnter", function(self)
        self.hover = true
        paint(self)
        W.ShowTooltip(self, hint or E.L.close)
    end)
    b:SetScript("OnLeave", function(self) self.hover = nil paint(self) W.HideTooltip(self) end)
    b:SetScript("OnHide", W.HideTooltip)
    return b
end

function W.Panel(name, width, height, title, icon)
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
    panel.icon = W.Icon(panel, 16, 12, 32, icon or W.logo)
    W.Label(panel, 56, 12, width - 176, 32, W.font.title):SetText(title)
    panel.close = W.Close(panel, width - 48, 12, function() panel:Hide() end)
    table.insert(UISpecialFrames, name)
    return panel
end
