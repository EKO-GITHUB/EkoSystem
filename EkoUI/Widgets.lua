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
W.merchant = [[Interface\AddOns\EkoSystem\EkoUI\Media\EkoMerchant.tga]]
W.compass = [[Interface\AddOns\EkoSystem\EkoUI\Media\Minimap.tga]]
local sheet = [[Interface\AddOns\EkoSystem\EkoUI\Media\Modules.tga]]

function W.Message(source, message)
    print("|cff" .. silver .. source .. "|r  " .. message)
end

function W.Tint(stripe, label, tone)
    stripe:SetColorTexture(unpack(tone))
    label:SetTextColor(unpack(tone))
end

function W.SetIcon(region, asset)
    if type(asset) == "table" then
        local cell = asset.cell - 1
        local x, y = cell % 3, math.floor(cell / 3)
        region:SetTexture(sheet)
        region:SetTexCoord(x/3, (x+1)/3, y/3, (y+1)/3)
    else
        region:SetTexture(asset)
    end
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

local textStyles = setmetatable({}, { __mode = "k" })

local function setFace(region, path, height)
    if not path then return false end
    local ok, success = pcall(region.SetFont, region, path, height, "")
    return ok and success
end

local function applyFont(region, style, face, size)
    local height = size and math.max(12, size + style.offset) or style.defaultSize
    local valid = not face or setFace(region, face, height)
    if not face or not valid then setFace(region, style.path, height) end
    region:SetShadowOffset(0, 0)
    return valid
end

local function readable(s, font)
    local path, size = s:GetFont()
    local offset = font == W.font.title and 4 or font == W.font.small and -1 or 0
    local style = { path = path, offset = offset, defaultSize = math.max(size or 0, 15 + offset) }
    textStyles[s] = style
    local db = E.db or {}
    applyFont(s, style, db.typeface, db.fontSize)
end

function W.PreviewFont(region, face, size)
    return applyFont(region, textStyles[region], face, size)
end

function W.ApplyFont(face, size)
    if not E.db or InCombatLockdown() then return end
    local db = E.db
    local function commit(path, height)
        db.typeface, db.fontSize = path, height
        for region, style in pairs(textStyles) do applyFont(region, style, path, height) end
    end
    local oldFace, oldSize = db.typeface, db.fontSize
    E.undo = function() commit(oldFace, oldSize) end
    commit(face, size)
    E.Redraw()
end

-- GetFonts returns style names. Resolve each to its font asset so a face appears
-- once even if Blizzard registered many different sizes and heading styles.
function W.FontList()
    local list, seen = {}, {}
    local function add(path, name)
        if type(path) ~= "string" or path == "" then return end
        local key = path:lower():gsub("/", "\\")
        if seen[key] then return end
        seen[key] = true
        local basename = path:match("([^/\\]+)$") or path
        list[#list+1] = { path = path, name = name or basename:gsub("%.%w+$", "") }
    end
    if LibStub and LibStub.GetLibrary then
        local media = LibStub:GetLibrary("LibSharedMedia-3.0", true)
        if media and media.HashTable then
            for name, path in pairs(media:HashTable("font") or {}) do add(path, name) end
        end
    end
    add(STANDARD_TEXT_FONT)
    add(UNIT_NAME_FONT)
    add(DAMAGE_TEXT_FONT)
    for _, name in ipairs(GetFonts and GetFonts() or {}) do
        local ok, info = pcall(GetFontInfo, name)
        local font = (ok and info and info.fontObject) or _G[name]
        if font and font.GetFont then
            local success, path = pcall(font.GetFont, font)
            if success then add(path) end
        end
    end
    table.sort(list, function(a, b)
        if a.name == b.name then return a.path < b.path end
        return a.name:lower() < b.name:lower()
    end)
    table.insert(list, 1, { name = E.L.default })
    return list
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
    button.marker:SetShown(active == true and not button.thumb)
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

function W.Switch(parent, x, y, change)
    local b = W.Button(parent, x, y, 124, 32, "", function(self) change(not self.value) end)
    b.thumb = W.Block(b, 0, 0, 24, 24, W.white)
    b:SetScript("OnDragStart", function() end)
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStop", function(self)
        if self:IsEnabled() then
            local cx = self:GetCenter()
            if cx then change(GetCursorPosition()/self:GetEffectiveScale() >= cx) end
        end
    end)
    b.SetValue = function(self, value, enabled)
        self.value = not not value
        self:SetState(self.value, enabled)
        self.marker:Hide()
        self.thumb:ClearAllPoints()
        self.thumb:SetPoint("TOPLEFT", self.value and 96 or 4, -4)
        self.thumb:SetColorTexture(unpack(self.value and W.ink or W.muted))
        self.label:ClearAllPoints()
        self.label:SetPoint("TOPLEFT", self.value and 4 or 32, 0)
        self.label:SetSize(88, 32)
        self.label:SetText(self.value and E.L.yes or E.L.no)
    end
    return b
end

function W.Search(parent, x, y, width, changed)
    local box = CreateFrame("EditBox", nil, parent)
    box:SetPoint("TOPLEFT", x, -y)
    box:SetSize(width, 38)
    box:SetAutoFocus(false)
    box:SetFontObject(GameFontHighlight)
    readable(box, W.font.body)
    box:SetTextColor(unpack(W.white))
    box:SetTextInsets(12, 42, 0, 0)
    box:SetMaxLetters(120)
    W.Fill(box, W.surface)
    local hint = W.Label(box, 12, 0, width-54, 38, nil, W.muted)
    hint:SetText(E.L.search)
    local function clear() box:SetText("") box:ClearFocus() end
    box.clear = W.Close(box, width-35, 3, clear, E.L.clear)
    box.clear:Hide()
    box:SetScript("OnEscapePressed", clear)
    box:SetScript("OnTextChanged", function(self)
        local text = self:GetText()
        hint:SetShown(text == "")
        self.clear:SetShown(text ~= "")
        changed(text)
    end)
    return box
end

function W.Nav(parent, y, label, asset, status, click)
    local b = W.Button(parent, 16, y, 200, 54, label, click)
    b.icon = W.Icon(b, 10, 11, 32, asset)
    b.label:ClearAllPoints()
    b.label:SetPoint("TOPLEFT", 52, status and -4 or 0)
    b.label:SetSize(144, status and 24 or 54)
    b.label:SetJustifyH("LEFT")
    if status then
        b.icon:SetDesaturated(true)
        b.icon:SetAlpha(0.65)
        W.Label(b, 52, 26, 144, 24, W.font.small, W.muted):SetText(status)
        b:SetState(false, false)
    end
    return b
end

function W.Panel(name, width, height, title, icon, maxScale)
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
    local function fit(self)
        self:SetScale(math.min(maxScale or 1, (UIParent:GetWidth()-32)/width, (UIParent:GetHeight()-32)/height))
    end
    panel:SetScript("OnShow", function(self)
        fit(self)
        E.Listen(self, "UI_SCALE_CHANGED")
        E.Listen(self, "DISPLAY_SIZE_CHANGED")
    end)
    panel:SetScript("OnEvent", fit)
    panel:SetScript("OnHide", function(self)
        self:UnregisterAllEvents()
        if self.onClose then self.onClose() end
    end)
    W.Fill(panel, W.ink)
    W.Block(panel, 0, 0, width, 2, W.accent)
    panel.icon = W.Icon(panel, 16, 12, 32, icon or W.logo)
    W.Label(panel, 56, 12, width - 176, 32, W.font.title):SetText(title)
    panel.close = W.Close(panel, width - 48, 12, function() panel:Hide() end)
    table.insert(UISpecialFrames, name)
    return panel
end
