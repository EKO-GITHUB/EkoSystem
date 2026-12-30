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
W.success = rgb("79E5A5")
W.yellow = rgb("FFE465")
W.pending = W.yellow
W.missing = rgb("FF7979")
W.roles = { HEALER = rgb("C8BFFF"), TANK = rgb("9CCAFF"), DAMAGER = rgb("FFB0BA") }
W.font = { title = "GameFontNormalLarge", body = "GameFontHighlight", small = "GameFontHighlightSmall",
    multilingual = "SystemFont_Med1" }
W.logo = [[Interface\AddOns\EkoSystem\EkoUI\Media\EkoSystem.tga]]
W.merchant = [[Interface\AddOns\EkoSystem\EkoUI\Media\EkoMerchants.tga]]
W.sheet = [[Interface\AddOns\EkoSystem\EkoUI\Media\Settings.tga]]
W.socialGlyph = [[Interface\AddOns\EkoSystem\EkoUI\Media\SocialGlyph.tga]]
W.minimapGlyph = [[Interface\AddOns\EkoSystem\EkoUI\Media\MinimapGlyph.tga]]
W.travelSheet = [[Interface\AddOns\EkoSystem\EkoUI\Media\Travel.tga]]
W.serviceSheet = [[Interface\AddOns\EkoSystem\EkoUI\Media\Services.tga]]
local travelCells = { flight = 0, portal = 1, boat = 2, crossing = 3, book = 4, dungeon = 5 }
-- Row order matches art/Services.svg.
local serviceCells = {
    innkeeper = 0, mailbox = 1, auctioneer = 2, stable = 3,
    battlemaster = 4, spirithealer = 5, meetingstone = 6, classtrainer = 7,
    professiontrainer = 8, weaponmaster = 9, reagents = 10, food = 11,
    ammo = 12, tradegoods = 13, supplies = 14, station = 15,
}
-- Row order matches art/Settings.svg. Each symbol is a white alpha mask.
local glyphs = {
    general = 0, EkoBags = 1, EkoMerchants = 2, EkoFrames = 3,
    EkoPlates = 4, EkoBars = 5, EkoAuras = 6, EkoCooldowns = 7,
    EkoChat = 8, EkoTools = 9, search = 10, reset = 11,
    undo = 12, account = 13, character = 14, layout = 15,
    order = 16, eye = 17, review = 18, bolt = 19,
    font = 20, compass = 21, info = 22, down = 23,
    check = 24, next = 25, prev = 26, warning = 27,
    bank = 28, sliders = 29, EkoMaps = 30, up = 31,
    -- Map services drawn with an existing symbol.
    banker = 28, repair = 9,
}
W.panel = rgb("10203A")
W.override = rgb("92CBFF")

-- A treatment always supplies both halves of a readable pair. A ghost control
-- borrows the dark surface beneath it until the pointer enters.
W.theme = {
    primary = { background = W.accent, foreground = W.ink },
    secondary = { background = W.surface, foreground = W.white },
    ghost = { foreground = W.muted },
    destructive = { background = W.surface, foreground = W.warning },
    tab = { background = W.panel, foreground = W.muted },
    item = { background = W.panel, foreground = W.white },
    field = { background = W.ink, foreground = W.white },
    known = { background = rgb("0F4026"), foreground = W.white },
    hover = { background = W.raised, foreground = W.white },
    pressed = { background = W.ink, foreground = W.accent },
    disabledAlpha = 0.72,
}

function W.Message(source, message)
    print("|cff" .. silver .. source .. "|r  " .. message)
end

function W.Tint(stripe, label, tone)
    stripe:SetColorTexture(unpack(tone))
    label:SetTextColor(unpack(tone))
end

-- Retain native metrics and inline color codes. Restore only if our local
-- tint still owns the field, including after a client or addon repaint.
function W.TintText(region, tone)
    local function color()
        local ok, r, g, b, a = pcall(region.GetTextColor, region)
        if not ok or issecretvalue and (issecretvalue(r) or issecretvalue(g)
            or issecretvalue(b) or issecretvalue(a)) then return end
        if type(r) == "number" and type(g) == "number" and type(b) == "number" and type(a) == "number" then
            return { r, g, b, a }
        end
    end
    local before = color()
    if not before or not pcall(region.SetTextColor, region, unpack(tone)) then return end
    return function()
        local now = color()
        if not now then return false end
        for i = 1, 4 do
            if math.abs(now[i]-tone[i]) > 1/255 then return true end
        end
        return pcall(region.SetTextColor, region, unpack(before))
    end
end

function W.SetIcon(region, asset)
    region:SetTexture(asset)
end

-- Blizzard's plain white texture leaves every corner of a map visible.
W.solid = [[Interface\Buttons\WHITE8X8]]
function W.SetMask(region, asset, wrap)
    region:SetTexture(asset, wrap, wrap)
end

-- Find the sheet, column and row of a symbol, then the size of its grid.
local function glyphCell(name)
    if name == "EkoSocial" then return W.socialGlyph, 0, 0, 1, 1 end
    if name == "EkoMinimaps" then return W.minimapGlyph, 0, 0, 1, 1 end
    local travel, service = travelCells[name], serviceCells[name]
    local columns, rows = (travel or service) and 4 or 8, travel and 2 or 4
    local cell = travel or service or glyphs[name] or glyphs.general
    return travel and W.travelSheet or service and W.serviceSheet or W.sheet,
        cell % columns, math.floor(cell / columns), columns, rows
end

function W.SetGlyph(region, name, tint)
    local sheet, x, y, columns, rows = glyphCell(name)
    region:SetTexture(sheet)
    region:SetTexCoord(x/columns, (x+1)/columns, y/rows, (y+1)/rows)
    region:SetVertexColor(unpack(tint or W.accent))
end

-- The same symbol as inline text, for display only. Never save it or pass
-- it on as a name. Cells are 64 pixels wide and colors run from 0 to 255.
function W.GlyphText(name, tint)
    local sheet, x, y, columns, rows = glyphCell(name)
    local color = tint or W.accent
    local function byte(i) return math.floor(color[i]*255 + 0.5) end
    return ("|T%s:16:16:0:0:%d:%d:%d:%d:%d:%d:%d:%d:%d|t"):format(sheet, columns*64, rows*64,
        x*64, (x+1)*64, y*64, (y+1)*64, byte(1), byte(2), byte(3))
end

-- Color part of a line with one of the client's own color tables, for display
-- only. The text stays plain if the color is missing, restricted or malformed.
local function channel(value)
    if (issecretvalue and issecretvalue(value)) or type(value) ~= "number" then return end
    if value >= 0 and value <= 1 then return math.floor(value*255 + 0.5) end
end

function W.ColorText(text, color)
    if (issecretvalue and issecretvalue(color)) or type(color) ~= "table"
        or (issecrettable and issecrettable(color)) then return text end
    local r, g, b = channel(color.r), channel(color.g), channel(color.b)
    return r and g and b and ("|cff%02x%02x%02x%s|r"):format(r, g, b, text) or text
end

function W.Glyph(parent, x, y, size, name, tint)
    local region = parent:CreateTexture(nil, "OVERLAY")
    region:SetPoint("TOPLEFT", x, -y)
    region:SetSize(size, size)
    W.SetGlyph(region, name, tint)
    return region
end

function W.Icon(parent, x, y, size, asset)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", x, -y)
    icon:SetSize(size, size)
    W.SetIcon(icon, asset)
    return icon
end

-- Draw directly below Blizzard's explored artwork. Use the same cropped UVs
-- as the native map for partial tiles, whose source files are powers of two.
local function edgeUV(size)
    local extent = 16
    while extent < size do extent = extent * 2 end
    return size / extent
end

function W.MapTile(parent)
    local t = parent:CreateTexture(nil, "BACKGROUND", nil, -1)
    t:Hide()
    t:SetDesaturated(true)
    t:SetAlpha(0.55)
    return t
end

-- Keep neighboring discoveries distinct within each highlight color.
local function shades(base, dark)
    local tones = { base }
    for _, mix in ipairs({ 0.6, 0.3, 0.15, 0.45 }) do
        local tone = {}
        for i = 1, 3 do tone[i] = base[i] + mix*(dark[i]-base[i]) end
        tones[#tones+1] = tone
    end
    return tones
end
local blues, ambers = shades(W.override, W.raised), shades(W.warning, W.ink)

local function highlightColor(shade, optional)
    local palette = optional and ambers or blues
    return palette[shade] or palette[1]
end

function W.SetMapTile(tile, fileID, x, y, width, height, shade, optional, natural)
    tile:Hide()
    tile:ClearAllPoints()
    if not fileID then
        tile:SetTexture(nil)
        return
    end
    -- Always reset the pooled tile when returning to the quiet gray preview.
    if shade then tile:SetVertexColor(unpack(highlightColor(shade, optional))) else tile:SetVertexColor(1, 1, 1, 1) end
    tile:SetDesaturated(not natural)
    tile:SetAlpha((shade or natural) and 1 or 0.55)
    tile:SetSize(width, height)
    tile:SetPoint("TOPLEFT", x, -y)
    tile:SetTexCoord(0, edgeUV(width), 0, edgeUV(height))
    if not tile:SetTexture(fileID, nil, nil, "TRILINEAR") then return false end
    tile:Show()
    return true
end

function W.MapCell(parent, foreground)
    local t = parent:CreateTexture(nil, foreground and "OVERLAY" or "BACKGROUND")
    t:Hide()
    return t
end

-- With an image in place of a shade, draw its gray copy inside the cell. The
-- cell has to lie within the first tile, which starts at image[1], image[2].
function W.SetMapCell(cell, rect, shade, optional, image)
    cell:Hide()
    cell:ClearAllPoints()
    cell:SetTexture(nil)
    if not rect then return end
    cell:SetDesaturated(image ~= nil)
    if image then
        local width, height = math.min(256, image[3]), math.min(256, image[4])
        local u, v = edgeUV(width)/width, edgeUV(height)/height
        local x, y = rect.x-image[1], rect.y-image[2]
        cell:SetTexCoord(x*u, (x+rect.w)*u, y*v, (y+rect.h)*v)
        if not cell:SetTexture(image[5], nil, nil, "TRILINEAR") then return false end
    else
        local color = highlightColor(shade, optional)
        cell:SetTexCoord(0, 1, 0, 1)
        cell:SetColorTexture(color[1], color[2], color[3], 0.65)
    end
    cell:SetAlpha(1)
    cell:SetPoint("TOPLEFT", rect.x, -rect.y)
    cell:SetSize(rect.w, rect.h)
    cell:Show()
    return true
end

-- Achievement objectives may still be missing over revealed artwork.
function W.MapDot(parent, foreground)
    local function disc(level, color)
        local t = parent:CreateTexture(nil, foreground and "OVERLAY" or "BACKGROUND", nil, level)
        t:Hide()
        if not t:SetTexture(W.sheet) then return end
        t:SetTexCoord(412/512, 420/512, 143/256, 151/256)
        t:SetVertexColor(unpack(color))
        return t
    end
    local rim, center = disc(1, W.ink), disc(2, W.white)
    if not rim or not center then return end
    center:SetPoint("CENTER", rim)
    return function(x, y, scale)
        rim:Hide()
        center:Hide()
        rim:ClearAllPoints()
        if not x then return end
        rim:SetPoint("CENTER", parent, "TOPLEFT", x, -y)
        rim:SetSize(9*scale, 9*scale)
        center:SetSize(5*scale, 5*scale)
        rim:Show()
        center:Show()
    end
end

function W.Fill(parent, color)
    local t = parent:CreateTexture(nil, "BACKGROUND")
    t:SetAllPoints()
    t:SetColorTexture(unpack(color))
    return t
end

-- Stage a mouse-transparent surface below native BACKGROUND labels. The host
-- controls visibility and size, including when Blizzard recycles an item row.
function W.Underlay(parent, color, level, insetX, insetY)
    local t = parent:CreateTexture(nil, "BACKGROUND", nil, level)
    t:Hide()
    t:SetPoint("TOPLEFT", insetX or 0, -(insetY or 0))
    t:SetPoint("BOTTOMRIGHT", -(insetX or 0), insetY or 0)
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

-- A download arrow, using the sheet's downward chevron for the arrowhead.
function W.UpdateIcon(parent, x, y)
    local icon = CreateFrame("Frame", nil, parent)
    icon:SetSize(24, 24)
    icon:SetPoint("TOPLEFT", x, -y)
    W.Glyph(icon, 0, 0, 24, "down", W.override)
    W.Block(icon, 11, 3, 2, 12, W.override)
    W.Block(icon, 4, 20, 16, 2, W.override)
    return icon
end

-- The same silhouette marks junk on slots and on the larger drop target.
local function junkBin(parent, tint)
    local icon = CreateFrame("Frame", nil, parent)
    icon:EnableMouse(false)
    icon:SetSize(13, 13)
    icon.handle = W.Block(icon, 5, 1, 3, 1, tint)
    icon.lid = W.Block(icon, 2, 2, 9, 2, tint)
    icon.body = W.Block(icon, 3, 5, 7, 7, tint)
    icon.left = W.Block(icon, 5, 6, 1, 5, W.ink)
    icon.right = W.Block(icon, 7, 6, 1, 5, W.ink)
    return icon
end

-- Leave the native coin, quest art and stack count clear.
function W.JunkBadge(button)
    local badge = junkBin(button, W.white)
    badge:SetPoint("TOPRIGHT", -1, -1)
    W.Fill(badge, W.ink)
    return badge
end

-- Two quiet layers behind the native item and its drag, search and highlight regions.
function W.Slot(button)
    local rim = W.Fill(button, W.raised)
    local tile = button:CreateTexture(nil, "BACKGROUND", nil, 1)
    tile:SetPoint("TOPLEFT", 1, -1)
    tile:SetPoint("BOTTOMRIGHT", -1, 1)
    tile:SetColorTexture(unpack(W.surface))
    return function(shown)
        rim:SetShown(shown)
        tile:SetShown(shown)
    end
end

local function hidePet(slot)
    if not slot.pet then return end
    slot.pet = nil
    if BattlePetTooltip then BattlePetTooltip:Hide() end
end

-- Let the game describe a saved item. A link keeps enchants, gems and rolled
-- stats. An ID shows the base item. A caged pet has its own native tooltip.
local function showItem(slot, item)
    local tip = GameTooltip
    if not tip then return false end
    local function native(method, value)
        if not tip[method] then return false end
        tip:SetOwner(slot, "ANCHOR_RIGHT")
        return pcall(tip[method], tip, value) and tip:IsShown()
    end
    local link = item.link
    if type(link) == "string" and link ~= "" then
        if link:find("battlepet:", 1, true) then
            if BattlePetToolTip_ShowLink then
                -- The pet tooltip borrows the anchor of the empty item tooltip.
                tip:Hide()
                tip:SetOwner(slot, "ANCHOR_RIGHT")
                local ok, shown = pcall(BattlePetToolTip_ShowLink, link)
                slot.pet = ok and shown == true
                if slot.pet then return true end
            end
        elseif native("SetHyperlink", link) then
            return true
        end
    end
    return item.id ~= nil and native("SetItemByID", item.id)
end

-- Display only. Mirror ItemButton's stack text, quality rim and search
-- overlay on a plain frame with no item mixin, click or drag handlers.
function W.ReadOnlySlot(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(37, 37)
    W.Slot(f)
    f.icon = W.Icon(f, 0, 0, 37)
    f.border = f:CreateTexture(nil, "OVERLAY")
    f.border:SetAllPoints()
    f.border:SetTexture([[Interface\Common\WhiteIconFrame]])
    f.count = f:CreateFontString(nil, "ARTWORK", "NumberFontNormal")
    f.count:SetPoint("BOTTOMRIGHT", -5, 2)
    f.searchOverlay = f:CreateTexture(nil, "OVERLAY", nil, 4)
    f.searchOverlay:SetAllPoints()
    f.searchOverlay:SetColorTexture(0, 0, 0, 0.8)
    local function owned(self)
        return self.pet or GameTooltip and GameTooltip:IsShown() and GameTooltip:IsOwned(self)
    end
    local function describe(self)
        hidePet(self)
        if self.item and self:IsVisible() and not showItem(self, self.item) then
            W.ShowTooltip(self, self.item.name, self.hint)
        end
    end
    local function dismiss(self)
        self:UnregisterAllEvents()
        hidePet(self)
        W.HideTooltip(self)
    end
    function f:SetItem(item, hint)
        self.item, self.hint = item, hint
        W.SetIcon(self.icon, item and item.icon)
        local color = item and BAG_ITEM_QUALITY_COLORS and BAG_ITEM_QUALITY_COLORS[item.quality]
        if color then self.border:SetVertexColor(color.r, color.g, color.b) end
        self.border:SetShown(color ~= nil)
        self.count:SetText(item and item.count > 1 and tostring(item.count) or "")
        self.searchOverlay:Hide()
        if owned(self) then
            if item then describe(self) else dismiss(self) end
        end
    end
    f:SetItem(nil)
    f:EnableMouse(true)
    -- The game checks the compare key only when it fills an item tooltip.
    f:SetScript("OnEvent", function(self)
        if not self.pet and owned(self) then describe(self) end
    end)
    f:SetScript("OnEnter", function(self)
        describe(self)
        if owned(self) then E.Listen(self, "MODIFIER_STATE_CHANGED") end
    end)
    f:SetScript("OnLeave", dismiss)
    f:SetScript("OnHide", dismiss)
    return f
end

local textStyles = setmetatable({}, { __mode = "k" })

local function setFace(region, path, height)
    if not path then return false end
    local ok, success = pcall(region.SetFont, region, path, height, "")
    return ok and success
end

local function applyFont(region, style, face, size)
    local height = size and math.max(12, size + style.offset) or style.defaultSize
    if style.maxSize then height = math.min(height, style.maxSize) end
    -- SetFont would replace the native family's per-alphabet faces with a single file.
    if style.multilingual then
        if region.SetFontHeight then region:SetFontHeight(height) end
        region:SetShadowOffset(0, 0)
        return true
    end
    local valid = not face or setFace(region, face, height)
    if not face or not valid then setFace(region, style.path, height) end
    if style.fitWidth and region.GetUnboundedStringWidth then
        local width = region:GetUnboundedStringWidth()
        if not (issecretvalue and issecretvalue(width)) and width > style.fitWidth then
            setFace(region, valid and face or style.path, math.max(style.minSize or 8, math.floor(height * style.fitWidth / width)))
        end
    end
    region:SetShadowOffset(0, 0)
    return valid
end

local function readable(s, font)
    local path, size = s:GetFont()
    local offset = font == W.font.title and 4 or font == W.font.small and -1 or 0
    local style = { path = path, offset = offset, defaultSize = math.max(size or 0, 15 + offset) }
    if font == W.font.multilingual then style.multilingual = true end
    textStyles[s] = style
    local db = E.db or {}
    applyFont(s, style, db.typeface, db.fontSize)
end

function W.PreviewFont(region, face, size)
    return applyFont(region, textStyles[region], face, size)
end

function W.OnFontChanged(label, layout)
    textStyles[label].layout = layout
end

function W.RefreshFonts()
    -- A layout may measure several labels. Update their fonts first.
    local layouts = {}
    for region, style in pairs(textStyles) do
        applyFont(region, style, E.db.typeface, E.db.fontSize)
        if style.layout then layouts[style.layout] = true end
    end
    for layout in pairs(layouts) do layout() end
end

function W.ApplyFont(face, size)
    if not E.db or InCombatLockdown() then return end
    local db = E.db
    local function commit(path, height)
        db.typeface, db.fontSize = path, height
        W.RefreshFonts()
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

-- Keep short navigation labels on one line, including after a font change.
function W.SetFittedText(label, text, width)
    local style = textStyles[label]
    width = width or label:GetWidth()
    if style.fitWidth == width and label:GetText() == text then return end
    label:SetWordWrap(false)
    label:SetText(text)
    style.fitWidth = width
    W.PreviewFont(label, E.db.typeface, E.db.fontSize)
end

-- Map markers have an ink contour for contrast on both parchment and dark
-- terrain. Leave the land inside and around each symbol visible.
function W.MapMarker(canvas)
    local f = CreateFrame("Frame", nil, canvas)
    f:SetSize(26, 26)
    f.radius = 12
    f:EnableMouse(false)
    local edge = {}
    for _, offset in ipairs({ {0, 1}, {2, 1}, {1, 0}, {1, 2} }) do
        edge[#edge+1] = W.Glyph(f, offset[1], offset[2], 24, "EkoMaps", W.ink)
    end
    f.glyph = W.Glyph(f, 1, 1, 24, "EkoMaps")
    function f:SetDestination(active, kind, continent, scale)
        -- Resize the glyph and keep the ink contour one unit wide. A
        -- pooled marker can change size without changing its symbol. The
        -- optional scale applies to symbols, never to a pin or the waypoint.
        local radius = kind and (continent and 6 or 8)*(scale or 1) or 12
        if self.radius ~= radius then
            self.radius = radius
            local size = radius*2
            self:SetSize(size+2, size+2)
            self.glyph:SetSize(size, size)
            for _, t in ipairs(edge) do t:SetSize(size, size) end
        end
        if self.active == active and self.kind == kind then return end
        self.active, self.kind = active, kind
        local symbol = active and "compass" or kind or "EkoMaps"
        for _, t in ipairs(edge) do W.SetGlyph(t, symbol, W.ink) end
        W.SetGlyph(self.glyph, symbol, active and W.warning or W.accent)
    end
    return f
end

-- Keep the two numbers in fixed-width columns as the pointer moves. Narrow
-- windows can put both columns on the canvas instead of squeezing the title.
function W.MapCoordinates(parent, player, cursor)
    local f = CreateFrame("Frame", nil, parent)
    f:EnableMouse(false)
    f:Hide()
    W.Fill(f, W.ink)
    f.divider = W.Block(f, 0, 5, 1, 14, W.raised)
    local function label(text, color)
        local l = W.Label(f, 0, 0, 1, 24, W.font.small, color)
        l:SetWordWrap(false)
        l:SetText(text)
        return l
    end
    f.player, f.cursor = label(player, W.muted), label(cursor, W.muted)
    f.here, f.there = label("", W.white), label("", W.white)
    function f:Measure()
        local x = 8
        local function place(l, number)
            if number then l:SetText("100.0, 100.0") end
            local width = math.ceil(l:GetUnboundedStringWidth())+2
            l:ClearAllPoints()
            l:SetPoint("TOPLEFT", x, 0)
            l:SetSize(width, 24)
            x = x + width + 6
        end
        place(self.player)
        place(self.here, true)
        self.divider:ClearAllPoints()
        self.divider:SetPoint("TOPLEFT", x+2, -5)
        x = x+12
        place(self.cursor)
        place(self.there, true)
        self:SetSize(x+2, 24)
    end
    return f
end

-- A small compass needle above a single caption. Rotate the three strokes
-- around their common center without moving the frame or reflowing text.
function W.Waypoint()
    local bar = CreateFrame("Frame", nil, UIParent)
    bar:Hide()
    bar:EnableMouse(false)
    bar:SetClampedToScreen(true)
    local arrow = CreateFrame("Frame", nil, bar)
    bar.arrow = arrow
    arrow:EnableMouse(false)
    arrow:SetSize(36, 34)
    arrow:SetPoint("TOP")
    W.Fill(arrow, W.ink)
    local function stroke(width, color)
        local line = arrow:CreateLine(nil, "ARTWORK")
        line:SetColorTexture(unpack(color))
        line:SetThickness(width)
        return line
    end
    local shaft = stroke(5, W.accent)
    local left, right = stroke(4, W.white), stroke(4, W.white)
    function bar:Turn(angle)
        if self.angle == angle then return end
        self.angle = angle
        local x, y = math.sin(angle), math.cos(angle)
        shaft:SetStartPoint("CENTER", arrow, -12*x, -12*y)
        shaft:SetEndPoint("CENTER", arrow, 11*x, 11*y)
        left:SetStartPoint("CENTER", arrow, -10*y, 10*x)
        left:SetEndPoint("CENTER", arrow, 12*x+y, 12*y-x)
        right:SetStartPoint("CENTER", arrow, 10*y, -10*x)
        right:SetEndPoint("CENTER", arrow, 12*x-y, 12*y+x)
    end

    local strip = CreateFrame("Frame", nil, bar)
    strip:SetPoint("BOTTOM")
    strip:EnableMouse(false)
    W.Fill(strip, W.ink)
    bar.title = W.Label(strip, 8, 4, 1, 0)
    bar.detail = W.Label(strip, 8, 4, 1, 0, W.font.small, W.accent, "RIGHT")
    bar.title:SetWordWrap(true)
    bar.title:SetNonSpaceWrap(true)
    bar.detail:SetWordWrap(true)
    bar.detail:ClearAllPoints()
    bar.detail:SetPoint("TOPRIGHT", -8, -4)
    function bar:Layout(name, detail, angle)
        local title, value = self.title, self.detail
        title:SetText(name)
        value:SetText(detail)
        local a, b = title:GetUnboundedStringWidth(), value:GetUnboundedStringWidth()
        if issecretvalue and (issecretvalue(a) or issecretvalue(b)) then return false end
        local limit = math.min(232, UIParent:GetWidth()-56)
        if limit < 80 then return false end
        local w = math.min(math.ceil(b)+2, limit*0.6)
        local width = math.min(math.ceil(a)+2, limit-w)
        title:SetSize(width, 0)
        value:SetSize(w, 0)
        local h, k = title:GetStringHeight(), value:GetStringHeight()
        if issecretvalue and (issecretvalue(h) or issecretvalue(k)) then return false end
        local height = math.max(h, k)+8
        strip:SetSize(width+w+24, height)
        arrow:SetShown(angle ~= nil)
        if angle then self:Turn(angle) end
        self:SetSize(width+w+24, height + (angle and 34 or 0))
        return true
    end
    return bar
end

-- A quiet, mouse-transparent gameplay display. Wrap both lines at the
-- current font size instead of truncating a destination or a translated time.
function W.ProgressBar()
    local bar = CreateFrame("Frame", nil, UIParent)
    bar:Hide()
    bar:EnableMouse(false)
    bar:SetClampedToScreen(true)
    W.Fill(bar, W.ink)
    bar.title = W.Label(bar, 12, 8, 1, 0)
    bar.detail = W.Label(bar, 12, 8, 1, 0, W.font.small, W.muted)
    bar.value = W.Label(bar, 12, 8, 1, 0, W.font.small, W.accent, "RIGHT")
    bar.track = W.Block(bar, 12, 0, 1, 6, W.raised)
    bar.fill = W.Block(bar, 12, 0, 1, 6, W.accent)
    bar.title:SetWordWrap(true)
    bar.detail:SetWordWrap(true)
    bar.value:SetWordWrap(false)
    function bar:Layout(title, detail, value)
        local width = math.max(1, math.min(400, UIParent:GetWidth()-56))
        self.title:SetText(title)
        self.title:SetSize(width, 0)
        -- Reserve a single right-aligned value and let the detail wrap.
        -- Keep the full detail width if the value cannot fit safely.
        local reserve = 0
        self.value:SetText(value or "")
        if value then
            local w = self.value:GetUnboundedStringWidth()
            if not (issecretvalue and issecretvalue(w)) and type(w) == "number" and w > 0 and w + 12 <= width/2 then
                reserve = math.ceil(w) + 12
                self.value:SetSize(reserve-12, 0)
            end
        end
        self.value:SetShown(reserve > 0)
        self.detail:SetText(detail)
        self.detail:SetSize(width-reserve, 0)
        local titleHeight, detailHeight = self.title:GetStringHeight(), self.detail:GetStringHeight()
        if issecretvalue and (issecretvalue(titleHeight) or issecretvalue(detailHeight)) then return false end
        local y = 12 + titleHeight
        self.detail:ClearAllPoints()
        self.detail:SetPoint("TOPLEFT", 12, -y)
        self.value:ClearAllPoints()
        self.value:SetPoint("TOPRIGHT", -12, -y)
        y = y + detailHeight + 8
        self:SetSize(width+24, y+14)
        self.track:ClearAllPoints()
        self.track:SetPoint("TOPLEFT", 12, -y)
        self.track:SetSize(width, 6)
        self.fill:ClearAllPoints()
        self.fill:SetPoint("TOPLEFT", 12, -y)
        return true
    end
    function bar:SetProgress(fraction)
        self.track:SetShown(fraction ~= nil)
        self.fill:SetShown(fraction ~= nil and fraction > 0)
        if fraction and fraction > 0 then
            self.fill:SetSize(math.max(1, self.track:GetWidth()*math.min(1, fraction)), 6)
        end
    end
    return bar
end

-- A short, urgent warning over gameplay. Pulse once a second and stay
-- readable at the dimmest point. The owner decides when it applies.
function W.Alert()
    local f = CreateFrame("Frame", nil, UIParent)
    f:Hide()
    f:SetFrameStrata("HIGH")
    f:EnableMouse(false)
    f:SetClampedToScreen(true)
    W.Fill(f, W.ink)
    f.glyph = W.Glyph(f, 12, 8, 32, "warning", W.warning)
    f.label = W.Label(f, 52, 8, 1, 0, W.font.title, W.warning)
    f.label:SetWordWrap(true)
    function f:Display(text)
        local label = self.label
        label:SetText(text)
        local width = label:GetUnboundedStringWidth()
        if issecretvalue and issecretvalue(width) then return false end
        width = math.max(1, math.min(math.ceil(width)+2, 400, UIParent:GetWidth()-96))
        label:SetSize(width, 0)
        local height = label:GetStringHeight()
        if issecretvalue and issecretvalue(height) then return false end
        local content = math.max(32, height)
        label:ClearAllPoints()
        label:SetPoint("TOPLEFT", 52, -8-(content-height)/2)
        self.glyph:ClearAllPoints()
        self.glyph:SetPoint("TOPLEFT", 12, -8-(content-32)/2)
        self:SetSize(width+64, content+16)
        return true
    end
    W.OnFontChanged(f.label, function()
        if f:IsShown() then f:Display(f.label:GetText()) end
    end)
    local phase, elapsed
    f:SetScript("OnShow", function(self)
        phase, elapsed = 0, 0
        self:SetAlpha(1)
    end)
    f:SetScript("OnUpdate", function(self, dt)
        elapsed = elapsed + dt
        if elapsed < 1/30 then return end
        phase, elapsed = (phase+elapsed)%1, 0
        self:SetAlpha(0.7 + 0.3*math.cos(2*math.pi*phase))
    end)
    return f
end

-- A passing reason over the panel that refused an action. It ends on its own
-- or with the panel. At 17 units, two lines of every translation fit the
-- narrowest bag window and the fixed height.
function W.Notice(parent, x, y)
    local f = CreateFrame("Frame", nil, parent)
    f:Hide()
    f:EnableMouse(false)
    f:SetPoint("TOPLEFT", x, -y)
    f:SetPoint("BOTTOMRIGHT", parent, "TOPRIGHT", -x, -y-44)
    W.Fill(f, W.ink)
    f.glyph = W.Glyph(f, 0, 0, 18, "warning", W.warning)
    f.glyph:ClearAllPoints()
    f.glyph:SetPoint("LEFT", 8, 0)
    f.label = W.Label(f, 32, 0, 0, 0, W.font.small, W.warning)
    f.label:SetPoint("BOTTOMRIGHT", -4, 0)
    f.label:SetWordWrap(true)
    f.label:SetNonSpaceWrap(true)
    textStyles[f.label].maxSize = 17
    W.PreviewFont(f.label, E.db.typeface, E.db.fontSize)
    local latest
    function f:Display(text)
        local token = {}
        latest = token
        self.label:SetText(text)
        self:Show()
        C_Timer.After(4, function()
            if latest == token then self:Hide() end
        end)
    end
    f:SetScript("OnHide", f.Hide)
    return f
end

function W.InventoryHeading(parent)
    local f = CreateFrame("Frame", nil, parent)
    f.icon = W.Icon(f, 2, 2, 24)
    f.label = W.Label(f, 0, 0, 1, 28, nil, W.accent)
    function f:SetBag(width, title, icon, reserve)
        if self.bagWidth == width and self.bagTitle == title and self.bagIcon == icon and self.reserve == reserve then return end
        self.bagWidth, self.bagTitle, self.bagIcon = width, title, icon
        self.reserve = reserve
        self:SetSize(width, 28)
        W.SetIcon(self.icon, icon)
        self.icon:SetShown(icon ~= nil)
        local inset = icon and 34 or 0
        self.label:ClearAllPoints()
        self.label:SetPoint("TOPLEFT", inset, 0)
        self.label:SetSize(width-inset-(reserve or 0), 28)
        self.label:SetText(title)
    end
    return f
end

-- Match the item footprint without creating an item or a drop target.
function W.CountSlot(parent)
    local f = CreateFrame("Frame", nil, parent)
    W.Slot(f)
    -- Fit the smallest tile (80%) inside its rim at every grid scale.
    local width = 28
    f.number = W.Label(f, 0, 0, width, 20, W.font.small, W.white, "CENTER")
    f.number:ClearAllPoints()
    f.number:SetPoint("CENTER", 0, 0)
    f.number:SetWordWrap(false)
    local style = textStyles[f.number]
    style.maxSize, style.fitWidth = 15, width
    function f:SetCount(count, description)
        if self.description == description then return end
        self.description = description
        self.number:SetText("+" .. count)
        W.PreviewFont(self.number, E.db.typeface, E.db.fontSize)
        if GameTooltip and GameTooltip:IsOwned(self) then W.ShowTooltip(self, description) end
    end
    f:EnableMouse(true)
    f:SetScript("OnEnter", function(self) W.ShowTooltip(self, self.description) end)
    f:SetScript("OnLeave", W.HideTooltip)
    f:SetScript("OnHide", W.HideTooltip)
    return f
end

-- Anchor the chevron to the localized label so it follows font and scale changes.
function W.Breadcrumb(parent, x, y, width)
    local f = CreateFrame("Frame", nil, parent)
    f:SetPoint("TOPLEFT", x, -y)
    f:SetSize(width, 22)
    f.from = W.Label(f, 0, 0, 0, 22, W.font.small, W.override)
    f.chevron = W.Glyph(f, 0, 0, 14, "next", W.override)
    f.chevron:ClearAllPoints()
    f.chevron:SetPoint("LEFT", f.from, "RIGHT", 3, 0)
    f.to = W.Label(f, 0, 0, 0, 22, W.font.small, W.override)
    f.to:ClearAllPoints()
    f.to:SetPoint("LEFT", f.chevron, "RIGHT", 3, 0)
    f.to:SetPoint("RIGHT", f, "RIGHT")
    return f
end

-- Connect a child setting to the row above. Anchor to its icon or label, since
-- the label moves up when the breadcrumb shows.
function W.ChildMark(row, target)
    local mark = W.Block(row, 0, 0, 12, 2, W.muted)
    mark:ClearAllPoints()
    mark:SetPoint("RIGHT", target, "LEFT", -6, 0)
    mark.stem = W.Block(row, 0, 0, 2, 12, W.muted)
    mark.stem:ClearAllPoints()
    mark.stem:SetPoint("BOTTOMLEFT", mark, "BOTTOMLEFT", 0, 0)
    return mark
end

function W.Separator(parent, x, y, width)
    return W.Block(parent, x, y, width, 1, W.raised)
end

-- Neighbouring rows share one surface and an inset divider.
function W.GroupRow(parent, x, y, width, height, divided)
    local row = CreateFrame("Frame", nil, parent)
    row:SetPoint("TOPLEFT", x, -y)
    row:SetSize(width, height)
    W.Fill(row, W.panel)
    if divided then W.Separator(row, 16, 0, width-32) end
    return row
end

function W.Section(parent, x, y, width, symbol, text)
    local f = CreateFrame("Frame", nil, parent)
    f:SetPoint("TOPLEFT", x, -y)
    f:SetSize(width, 36)
    f.icon = W.Glyph(f, 2, 8, 20, symbol)
    f.label = W.Label(f, 30, 0, width-36, 36, W.font.body, W.accent)
    f.label:SetText(text)
    return f
end

-- Switch between groups of related options that share one heading. The
-- compact form shows symbols and names each group on hover.
function W.GroupTabs(parent, x, y, width, height, groups, change, compact)
    local f = CreateFrame("Frame", nil, parent)
    f:SetPoint("TOPLEFT", x, -y)
    f:SetSize(width, height)
    f.buttons = {}
    local step = (width+4)/#groups
    for i, group in ipairs(groups) do
        local b = W.Action(f, (i-1)*step, 0, step-4, height, group.groupSymbol, not compact and "" or nil,
            function() change(i) end, "tab")
        if compact then
            b:HookScript("OnEnter", function(self) W.ShowTooltip(self, group.groupLabel) end)
            b:HookScript("OnLeave", W.HideTooltip)
            b:HookScript("OnHide", W.HideTooltip)
        else
            W.SetFittedText(b.label, group.groupLabel)
        end
        f.buttons[i] = b
    end
    function f:Select(group)
        for i, b in ipairs(self.buttons) do b:SetState(groups[i] == group) end
    end
    return f
end

local function enabledButton(button)
    local enabled = button:IsEnabled()
    return not (issecretvalue and issecretvalue(enabled)) and enabled
end

local function paint(button)
    local active, enabled, variant = button.selected, enabledButton(button), button.variant
    if not enabled then button.hover, button.pressed = nil, nil end
    local hover, pressed = button.hover, button.pressed
    local bright = active or (variant == "primary" and enabled)
    local normal = button.style
    if variant == "primary" and not enabled then normal = W.theme.secondary end
    local pair = pressed and W.theme.pressed or hover and W.theme.hover or normal
    local bg, fg = pair.background, pair.foreground
    if button.thumb then
        bg, fg = nil, active and W.white or W.muted
        local track = active and (hover and W.white or W.accent) or W.raised
        button.track:SetColorTexture(unpack(track))
        button.thumb:SetColorTexture(unpack(active and W.ink or hover and W.white or W.accent))
        button.track:SetAlpha(pressed and 0.7 or hover and 1 or 0.9)
    elseif bright then
        if button.nav then
            bg, fg = pressed and W.ink or hover and W.raised or W.surface, W.white
        else
            bg = button.tint or (pressed and W.muted or hover and W.white or W.theme.primary.background)
            fg = W.theme.primary.foreground
        end
    elseif variant == "destructive" then
        fg = normal.foreground
    end
    button.bg:SetShown(bg ~= nil)
    if bg then button.bg:SetColorTexture(unpack(bg)) end
    if button.label then button.label:SetTextColor(unpack(fg)) end
    if button.rim then button.rim:SetColorTexture(unpack(hover and W.white or W.raised)) end
    if button.bin then
        local bin, color, slots = button.bin, bright and fg or W.accent, bright and bg or W.ink
        bin.handle:SetColorTexture(unpack(color))
        bin.lid:SetColorTexture(unpack(color))
        bin.body:SetColorTexture(unpack(color))
        bin.left:SetColorTexture(unpack(slots))
        bin.right:SetColorTexture(unpack(slots))
    end
    if button.glyph then button.glyph:SetVertexColor(unpack(not bright and button.color or fg)) end
    button.marker:SetShown(bright and not button.thumb)
    button:SetAlpha(enabled and 1 or W.theme.disabledAlpha)
end

local function setVariant(self, variant)
    local style = W.theme[variant]
    assert(type(style) == "table" and style.foreground, "Unknown button variant")
    self.variant, self.style = variant, style
    paint(self)
    return self
end

local function clearPointer(self)
    if not self.hover and not self.pressed then return end
    self.hover, self.pressed = nil, nil
    paint(self)
end

local function press(self, key)
    if (issecretvalue and issecretvalue(key)) or key ~= "LeftButton" or not enabledButton(self) then return end
    self.pressed = true
    paint(self)
end

local function release(self)
    if not self.pressed then return end
    self.pressed = nil
    paint(self)
end

-- Keep an unexpected click failure local to that control. A fresh click
-- can invoke it again. Gameplay actions enforce their own stop conditions.
local function clickHandler(click)
    if not click then return end
    return function(self, ...)
        if not enabledButton(self) or not self:IsVisible() then return end
        E.Diagnostics.Call("EkoSystem", "controls", "OnClick", click, self, ...)
    end
end

local function buttonBehavior(b, height, click, marker)
    b.marker = marker or W.Block(b, 0, 0, 3, height, W.ink)
    b.marker:Hide()
    b.variant, b.style, b.SetVariant = "secondary", W.theme.secondary, setVariant
    b:SetScript("OnClick", clickHandler(click))
    b:SetScript("OnEnter", function(self) self.hover = true paint(self) end)
    b:SetScript("OnLeave", clearPointer)
    b:SetScript("OnHide", clearPointer)
    b:SetScript("OnMouseDown", press)
    b:SetScript("OnMouseUp", release)
    b.SetState = function(self, active, enabled, tint)
        self.selected, self.tint = active, tint
        self:SetEnabled(enabled ~= false)
        paint(self)
    end
    return b
end

local function buttonBase(parent, width, height, ...)
    local b = CreateFrame("Button", nil, parent)
    b:SetPoint(...)
    b:SetSize(width, height)
    b.bg = W.Fill(b, W.theme.secondary.background)
    return b
end

function W.Button(parent, x, y, width, height, text, click, icon, font)
    local b = buttonBase(parent, width, height, "TOPLEFT", x, -y)
    if icon then b.icon = W.Icon(b, 6, (height-20)/2, 20, icon) end
    local inset = icon and 30 or 4
    b.label = W.Label(b, inset, 0, width - inset - 4, height, font or W.font.body, W.theme.secondary.foreground, "CENTER")
    b.label:SetText(text)
    return buttonBehavior(b, height, click)
end

-- Bag actions share a footprint. Only rule targets opt in to receiving a drag.
function W.BagAction(parent, y, size, symbol, title, hint, click, tint)
    local b = CreateFrame("Button", nil, parent)
    b:SetPoint("TOPLEFT", 0, -y)
    b:SetSize(size, size)
    b.rim = W.Fill(b, W.raised)
    b.bg = W.Block(b, 1, 1, size-2, size-2, W.surface)
    if symbol == "junk" then
        b.bin = junkBin(b, W.accent)
        b.bin:SetScale(2)
        b.bin:SetPoint("CENTER")
        b.icon = b.bin
    else
        local inset = (size-24)/2
        b.color = tint or (symbol == "reset" and W.override or W.accent)
        b.glyph = W.Glyph(b, inset, inset, 24, symbol, b.color)
        b.icon = b.glyph
    end
    b:RegisterForClicks("LeftButtonUp")
    buttonBehavior(b, size, function(self, button, down)
        if issecretvalue and (issecretvalue(button) or issecretvalue(down)) then return end
        if button == "LeftButton" and not down then click(self) end
    end)
    function b:SetTooltip(newTitle, newHint)
        title, hint = newTitle, newHint
        if GameTooltip and GameTooltip:IsShown() and GameTooltip:IsOwned(self) then
            if title then W.ShowTooltip(self, title, hint) else W.HideTooltip(self) end
        end
    end
    b:HookScript("OnEnter", function(self) W.ShowTooltip(self, title, hint) end)
    b:HookScript("OnLeave", W.HideTooltip)
    b:HookScript("OnHide", W.HideTooltip)
    return b
end

function W.DropTarget(parent, y, size, symbol, title, hint, receive)
    local b = W.BagAction(parent, y, size, symbol, title, hint, receive)
    b:SetScript("OnReceiveDrag", receive)
    return b
end

function W.Action(parent, x, y, width, height, symbol, label, action, variant, tint)
    local b = W.Button(parent, x, y, width, height, label or "", action)
    b.color = tint
    local size = math.min(20, width)
    local inset = label and 10 or (width-size)/2
    b.glyph = W.Glyph(b, inset, (height-size)/2, size, symbol, tint)
    if label then
        b.label:ClearAllPoints()
        b.label:SetPoint("TOPLEFT", 30, 0)
        b.label:SetSize(width-34, height)
    end
    -- Older callers passed a resting surface in this position.
    if type(variant) == "table" then
        b.style = { background = variant, foreground = W.white }
        paint(b)
        return b
    end
    return b:SetVariant(variant or "secondary")
end

function W.ShowTooltip(owner, title, hint)
    if not GameTooltip or not title then return end
    GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
    GameTooltip:SetText(title, W.white[1], W.white[2], W.white[3])
    if hint then GameTooltip:AddLine(hint, W.muted[1], W.muted[2], W.muted[3], true) end
    GameTooltip:Show()
end

-- Continue the visible tooltip, whether ours or the game's own.
function W.AddTooltipLines(lines, first)
    for i = first or 1, #lines do
        GameTooltip:AddLine(lines[i], W.white[1], W.white[2], W.white[3], true)
    end
    GameTooltip:Show()
end

function W.HideTooltip(owner)
    if GameTooltip and GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
end

function W.WarningIcon(parent, x, y, title, hint)
    local icon = CreateFrame("Frame", nil, parent)
    icon:SetSize(24, 24)
    icon:SetPoint("TOPLEFT", x, -y)
    icon.glyph = W.Glyph(icon, 0, 0, 24, "warning", W.yellow)
    icon:EnableMouse(true)
    icon:SetScript("OnEnter", function(self) W.ShowTooltip(self, title, hint) end)
    icon:SetScript("OnLeave", W.HideTooltip)
    icon:SetScript("OnHide", W.HideTooltip)
    return icon
end

-- Keep checkmarks fully opaque while dimming only the completed names.
-- An owned tooltip also avoids consuming the game's tooltip or mouse input.
function W.ChecklistTooltip(owner)
    local f = CreateFrame("Frame", nil, UIParent)
    f:Hide()
    f:EnableMouse(false)
    f:SetFrameStrata("TOOLTIP")
    f:SetClampedToScreen(true)
    f:SetPoint("TOPLEFT", owner, "TOPRIGHT", 6, 0)
    W.Fill(f, W.ink)
    f.title = W.Label(f, 12, 10, 1, 0, W.font.body, W.accent)
    f.hint = W.Label(f, 12, 0, 1, 0, W.font.small, W.muted)
    f.hint:SetWordWrap(true)
    f.rule = W.Separator(f, 12, 0, 1)
    f.rows = {}
    local function hide() f:Hide() end
    owner:HookScript("OnHide", hide)
    owner:HookScript("OnLeave", hide)

    function f:Display(title, hint, items)
        self.title:SetText(title)
        self.hint:SetText(hint)
        local columns = #items > 16 and 2 or 1
        local rows = math.ceil(#items/columns)
        local width, pitch = 0, 20
        for i, item in ipairs(items) do
            local row = self.rows[i]
            if not row then
                row = { label = W.Label(self, 0, 0, 1, 0, W.font.small),
                    check = W.Glyph(self, 0, 0, 16, "check", W.success) }
                row.label:SetWordWrap(false)
                self.rows[i] = row
            end
            row.label:SetText(item.name)
            row.label:SetAlpha(item.done and 0.6 or 1)
            row.label:Show()
            row.check:SetShown(item.done)
            width = math.max(width, math.ceil(row.label:GetUnboundedStringWidth())+24)
            row.label:SetSize(width-20, 0)
            pitch = math.max(pitch, math.ceil(row.label:GetStringHeight())+4)
        end
        for i = #items+1, #self.rows do
            self.rows[i].label:Hide()
            self.rows[i].check:Hide()
        end
        local body = math.max(276, math.ceil(self.title:GetUnboundedStringWidth())+2,
            columns*width+(columns-1)*12)
        self.title:SetSize(body, 0)
        local y = self.title:GetStringHeight()+14
        self.hint:ClearAllPoints()
        self.hint:SetPoint("TOPLEFT", 12, -y)
        self.hint:SetSize(body, 0)
        y = y+self.hint:GetStringHeight()+8
        self.rule:SetShown(#items > 0)
        self.rule:ClearAllPoints()
        self.rule:SetPoint("TOPLEFT", 12, -y)
        self.rule:SetSize(body, 1)
        if #items > 0 then y = y+6 end
        for i = 1, #items do
            local row = self.rows[i]
            local left = 12 + math.floor((i-1)/rows)*(width+12)
            local top = y + ((i-1)%rows)*pitch
            row.label:ClearAllPoints()
            row.label:SetPoint("TOPLEFT", left+20, -top)
            row.label:SetSize(width-20, pitch)
            row.check:ClearAllPoints()
            row.check:SetPoint("TOPLEFT", left, -top-(pitch-16)/2)
        end
        self:SetSize(body+24, y+rows*pitch+8)
        self:SetScale(math.min(1, (UIParent:GetWidth()-32)/self:GetWidth(), (UIParent:GetHeight()-32)/self:GetHeight()))
        self:Show()
    end
    return f
end

-- Saved characters can predate class tracking or belong to an unavailable class.
function W.CharacterName(name, class)
    if (issecretvalue and issecretvalue(class)) or type(class) ~= "string"
        or not C_ClassColor or not C_ClassColor.GetClassColor or not C_ColorUtil or not C_ColorUtil.WrapTextInColor then
        return name
    end
    local ok, color = pcall(C_ClassColor.GetClassColor, class)
    if not ok or (issecretvalue and issecretvalue(color)) or not color then return name end
    return C_ColorUtil.WrapTextInColor(name, color)
end

-- Put the total first so it remains visible on accounts with many characters.
function W.ShowMoneyTooltip(owner, title, total, rows)
    local tip = GameTooltip
    if not tip or not tip.AddDoubleLine or not GetMoneyString then return end
    local function line(label, copper, color)
        tip:AddDoubleLine(label, GetMoneyString(copper, true, false, true),
            color[1], color[2], color[3], W.white[1], W.white[2], W.white[3])
    end
    tip:SetOwner(owner, "ANCHOR_TOP")
    tip:ClearLines()
    line(title, total, W.white)
    for i, row in ipairs(rows) do
        local label = W.CharacterName(row.name, row.class)
        if type(row.realm) == "string" then label = label .. " – " .. row.realm end
        line(label, row.copper, i == 1 and W.accent or W.muted)
    end
    tip:Show()
    return true
end

function W.IconButton(parent, asset, click, title, hint)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(24, 24)
    -- Expand only the artwork so hovering never changes the mouse or drag target.
    b.rim = b:CreateTexture(nil, "BACKGROUND")
    b.rim:SetPoint("CENTER")
    b.rim:SetSize(24, 24)
    b.rim:SetColorTexture(unpack(W.accent))
    b.icon = W.Icon(b, 1, 1, 22, asset)
    b:SetScript("OnClick", clickHandler(click))
    b:SetScript("OnEnter", function(self)
        if self.dragging then return end
        self.rim:SetSize(28, 28)
        self.rim:SetColorTexture(unpack(W.white))
        W.ShowTooltip(self, title, hint)
    end)
    b.ClearHover = function(self)
        self.rim:SetSize(24, 24)
        self.rim:SetColorTexture(unpack(W.accent))
        W.HideTooltip(self)
    end
    b:SetScript("OnLeave", b.ClearHover)
    return b
end

-- The triangular ridges stay inside the same hit area on hover and press.
function W.ResizeGrip(parent)
    local grip = W.Button(parent, 0, 0, 24, 24, "")
    grip:ClearAllPoints()
    grip:RegisterForDrag("LeftButton")
    for length = 4, 16, 6 do
        local line = grip:CreateLine(nil, "OVERLAY")
        line:SetColorTexture(unpack(W.accent))
        line:SetThickness(2)
        line:SetStartPoint("BOTTOMRIGHT", grip, -4-length, 4)
        line:SetEndPoint("BOTTOMRIGHT", grip, -4, 4+length)
    end
    grip:HookScript("OnDragStop", clearPointer)
    return grip
end

local function closeMark(b, color)
    for _, sign in ipairs({ -1, 1 }) do
        local line = b:CreateLine(nil, "OVERLAY")
        line:SetColorTexture(unpack(color or W.white))
        line:SetThickness(2)
        line:SetStartPoint("CENTER", b, -6, sign*6)
        line:SetEndPoint("CENTER", b, 6, -sign*6)
    end
end

-- Center a symbol and its full localized label as one unit. The marks
-- use textures and lines so a font change cannot replace them with boxes.
function W.StatusLine(parent)
    local row = CreateFrame("Frame", nil, parent)
    row:EnableMouse(false)
    row.label = W.Label(row, 0, 0, 1, 0, W.font.small, W.white)
    row.label:SetWordWrap(true)
    row.label:SetNonSpaceWrap(true)
    local function mark()
        local icon = CreateFrame("Frame", nil, row)
        icon:EnableMouse(false)
        icon:SetSize(16, 16)
        icon:SetPoint("LEFT")
        return icon
    end
    row.check, row.exclamation, row.cross = mark(), mark(), mark()
    W.Glyph(row.check, 0, 0, 16, "check", W.success)
    W.Block(row.exclamation, 6.5, 1, 3, 9, W.pending)
    W.Block(row.exclamation, 6.5, 12, 3, 3, W.pending)
    closeMark(row.cross, W.missing)
    function row:Display(text, symbol, limit)
        self.check:SetShown(symbol == "check")
        self.exclamation:SetShown(symbol == "exclamation")
        self.cross:SetShown(symbol == "cross")
        local inset = symbol and 20 or 0
        local label = self.label
        label:SetText(text)
        local width = math.min(limit - inset, math.ceil(label:GetUnboundedStringWidth()) + 2)
        label:SetSize(width, 0)
        local height = math.max(16, math.ceil(label:GetStringHeight()))
        label:SetSize(width, height)
        label:SetPoint("TOPLEFT", inset, 0)
        self:SetSize(width + inset, height)
        self:Show()
    end
    return row
end

function W.Close(parent, x, y, click, hint)
    local b = W.Button(parent, x, y, 32, 32, "", click):SetVariant("ghost")
    closeMark(b)
    b:HookScript("OnEnter", function(self) W.ShowTooltip(self, hint or E.L.close) end)
    b:HookScript("OnLeave", W.HideTooltip)
    b:HookScript("OnHide", W.HideTooltip)
    return b
end

local function windowMark(face, expand)
    -- Four compact corners point outwards to expand, inwards to restore.
    for _, x in ipairs({ -1, 1 }) do
        for _, y in ipairs({ -1, 1 }) do
            local d = expand and 6 or 2
            local function stroke(w, h, dx, dy)
                local t = W.Block(face, 0, 0, w, h, W.accent)
                t:ClearAllPoints()
                t:SetPoint("CENTER", face, "CENTER", dx*x, dy*y)
            end
            stroke(6, 2, 4, d)
            stroke(2, 6, d, 4)
        end
    end
end

-- A visual child only. Blizzard retains the hit target, scripts, enabled
-- state and tooltip. The caller owns the reversible native art snapshot.
function W.ButtonSkin(button, symbol, variant)
    local face = CreateFrame("Frame", nil, button)
    face:Hide()
    face:EnableMouse(false)
    if variant == "help" then
        -- MainHelpPlateButton has 20-unit hit insets on every side.
        face:SetSize(24, 24)
        face:SetPoint("CENTER")
    elseif variant == "menuArrow" then
        -- Blizzard shows a 32-unit square over the 27-unit arrow on hover.
        face:SetSize(32, 32)
        face:SetPoint("CENTER")
    else
        face:SetAllPoints()
    end
    local bg = W.Fill(face, W.surface)
    local label, rule
    local crumb = variant == "crumb"
    local section = variant == "section"
    local thumb = variant == "thumb"
    local rest = variant and { background = W.ink }
    if variant == "menuArrow" or variant == "overflow" then rest = W.theme.tab end
    -- Home and overflow overlap the next button by 15 and 18 units. Put
    -- that separator on the upper button so it cannot be clipped in half.
    if (crumb and not symbol) or variant == "overflow" then
        face.separator = W.Glyph(face, 0, 0, 16, "next")
        face.separator:ClearAllPoints()
        face.separator:SetPoint("RIGHT")
    end
    if section then
        rest = W.theme.secondary
        label = W.Label(face, 8, 0, 1, 22, W.font.body, W.accent)
        label:SetWordWrap(false)
        face.label = label
        local function stroke(w, h)
            local line = W.Block(face, 0, 0, w, h, W.accent)
            line:ClearAllPoints()
            line:SetPoint("CENTER", face, "RIGHT", -16, 0)
            return line
        end
        stroke(12, 2)
        face.vertical = stroke(2, 12)
    elseif thumb then
        rest = { background = W.accent }
    elseif symbol == "close" then
        closeMark(face)
    elseif symbol == "expand" or symbol == "restore" then
        windowMark(face, symbol == "expand")
    elseif crumb then
        if symbol then W.Glyph(face, 1, 7, 16, symbol) end
        label = W.Label(face, symbol and 18 or 8, 0, 1, 30, W.font.small, W.white)
        textStyles[label].minSize = 12
        rule = W.Block(face, 0, 28, 1, 2, W.accent)
        face.label, face.rule = label, rule
    elseif symbol and not variant then
        W.Glyph(face, 6, 6, 20, symbol)
    elseif symbol then
        local glyph = W.Glyph(face, 0, 0, 18, symbol, symbol == "reset" and W.override or W.accent)
        glyph:ClearAllPoints()
        glyph:SetPoint("CENTER", variant == "overflow" and -9 or 0, 0)
        face.glyph = glyph
    else
        label = W.Label(face, 4, 0, 1, 28, nil, nil, "CENTER")
        label:SetWordWrap(false)
    end
    local enabled, over, fullName
    local function draw(style)
        if not face:IsShown() then return end
        -- Opaque faces cover native artwork without changing click or drag
        -- handling. The disabled breadcrumb is the current map.
        face:SetAlpha((variant or enabled) and 1 or W.theme.disabledAlpha)
        local pair = enabled and style or (symbol == "close" and W.theme.ghost or W.theme.secondary)
        if variant then
            if thumb then
                bg:SetColorTexture(unpack(style == W.theme.pressed and W.override or style and W.white or rest.background))
                return
            end
            if variant == "step" then face.glyph:SetAlpha(enabled and 1 or W.theme.disabledAlpha) end
            if crumb then
                rule:SetShown(not enabled)
                if face.separator then face.separator:SetShown(enabled) end
                rest = enabled and W.theme.tab or W.theme.secondary
            end
            pair = enabled and style or rest
        end
        bg:SetShown(pair.background ~= nil)
        if pair.background then bg:SetColorTexture(unpack(pair.background)) end
    end
    local function describe()
        if symbol == "close" then W.ShowTooltip(face, E.L.close)
        elseif face.tooltip then W.ShowTooltip(face, face.tooltip)
        elseif crumb or section then
            local truncated = label:IsTruncated()
            if not (issecretvalue and issecretvalue(truncated)) and truncated then
                W.ShowTooltip(face, fullName)
            else
                W.HideTooltip(face)
            end
        end
    end
    local function leave()
        if over and (symbol == "close" or crumb or section or face.tooltip) then W.HideTooltip(face) end
        over = nil
        draw()
    end
    button:HookScript("OnEnter", function()
        if not face:IsShown() then return end
        over = true
        describe()
        draw(W.theme.hover)
    end)
    button:HookScript("OnLeave", leave)
    button:HookScript("OnMouseDown", function() draw(W.theme.pressed) end)
    button:HookScript("OnMouseUp", function() draw(over and W.theme.hover) end)
    button:HookScript("OnEnable", function() enabled = true draw() end)
    button:HookScript("OnDisable", function() enabled = false leave() end)
    face:SetScript("OnHide", leave)
    function face:Apply(text, width, collapsed)
        enabled = enabledButton(button)
        fullName = text
        if section then
            label:SetSize(width-38, 22)
            label:SetText(text)
            self.vertical:SetShown(collapsed)
        elseif crumb then
            local room = math.max(1, width-(symbol and 20 or enabled and 26 or 12))
            label:SetSize(room, 30)
            W.SetFittedText(label, text, room)
            rule:SetSize(width, 2)
        elseif label then
            label:SetSize(width-8, 28)
            label:SetText(text)
            textStyles[label].fitWidth = width-8
            W.PreviewFont(label, E.db.typeface, E.db.fontSize)
        end
        self:Show()
        if over and (crumb or section) then describe() end
        draw(over and W.theme.hover)
    end
    return face
end

-- One clock for active visual transitions. It never owns a click, a saved
-- value or a completion callback. Retarget from the last rendered position.
W.motion = { feedback = 0.14 }
local clock, moving = CreateFrame("Frame"), {}

local function stop(t)
    moving[t] = nil
    if not next(moving) then clock:SetScript("OnUpdate", nil) end
end

local function finish(t)
    if moving[t] then stop(t) end
    t.value = t.target
    E.Diagnostics.Call("EkoSystem", "motion", "Finish", t.draw, t.value)
end

function W.FinishMotion()
    for t in pairs(moving) do finish(t) end
end

local function advance(_, elapsed)
    for t in pairs(moving) do
        t.elapsed = t.elapsed + elapsed
        if t.elapsed >= t.duration then
            finish(t)
        else
            local p = t.elapsed/t.duration
            -- Smooth acceleration and deceleration between the two stops.
            t.value = t.from + (t.target-t.from) * p*p*(3-2*p)
            if not E.Diagnostics.Call("EkoSystem", "motion", "OnUpdate", t.draw, t.value) then stop(t) end
        end
    end
end

function W.Transition(owner, duration, draw)
    local t = { draw = draw, duration = duration }
    owner:HookScript("OnHide", function() if moving[t] then finish(t) end end)
    return function(target, animate)
        if moving[t] and t.target == target and animate then return end
        t.target = target
        if animate and E.db and E.db.animateSwitches == true and not InCombatLockdown()
            and owner:IsVisible() and t.value and t.value ~= target and duration > 0 then
            t.elapsed, t.from = 0, t.value
            if not next(moving) then clock:SetScript("OnUpdate", advance) end
            moving[t] = true
        elseif moving[t] or t.value ~= target then
            finish(t)
        end
    end
end

function W.Switch(parent, x, y, change)
    local b = W.Button(parent, x, y, 124, 32, "")
    b.track = W.Block(b, 80, 5, 44, 22, W.raised)
    b.thumb = b:CreateTexture(nil, "OVERLAY")
    b.thumb:SetSize(16, 16)
    local move = W.Transition(b, W.motion.feedback, function(offset)
        b.thumb:ClearAllPoints()
        b.thumb:SetPoint("TOPLEFT", offset, -8)
    end)
    b.label:ClearAllPoints()
    b.label:SetPoint("TOPLEFT", 0, 0)
    b.label:SetSize(70, 32)
    b.label:SetJustifyH("RIGHT")
    b:SetScript("OnClick", function(self, key)
        if not enabledButton(self) or not self:IsVisible() then return end
        self.pointer = not (issecretvalue and issecretvalue(key)) and key == "LeftButton"
        E.Diagnostics.Call("EkoSystem", "controls", "OnClick", change, not self.value)
        self.pointer = nil
    end)
    b:SetScript("OnDragStart", clearPointer)
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStop", function(self)
        if enabledButton(self) and self:IsVisible() then
            local cx = self:GetCenter()
            if cx then change(GetCursorPosition()/self:GetEffectiveScale() >= cx+40) end
        end
    end)
    b.SetValue = function(self, value, enabled)
        local previous = self.value
        self.value = not not value
        self:SetState(self.value, enabled)
        self.label:SetText(self.value and E.L.yes or E.L.no)
        if previous ~= self.value or not enabledButton(self) then
            move(self.value and 105 or 83, self.pointer and enabledButton(self))
        end
    end
    return b
end

function W.SwitchRow(parent, x, y, width, symbol, label, hint, change, divided)
    local row = W.GroupRow(parent, x, y, width, 76, divided)
    row.focus = W.Block(row, 0, 0, 3, 76, W.accent)
    row.focus:Hide()
    row.icon = W.Glyph(row, 16, 26, 24, symbol)
    row.title = W.Label(row, 56, 2, width-212, 26)
    row.title:SetText(label)
    row.hint = W.Label(row, 56, 28, width-212, 46, W.font.small, W.muted)
    -- Keep a one-line hint with its title and allow a second translated line.
    local function layout()
        row.hint:SetSize(width-212, 46)
        local h = row.hint:GetStringHeight()
        if (issecretvalue and issecretvalue(h)) or not h or h <= 0 then return end
        h = h <= 23 and 24 or 46
        local top = math.floor((76-26-h)/2)
        row.title:ClearAllPoints()
        row.title:SetPoint("TOPLEFT", 56, -top)
        row.hint:ClearAllPoints()
        row.hint:SetPoint("TOPLEFT", 56, -top-26)
        row.hint:SetSize(width-212, h)
    end
    function row:SetHint(text)
        if self.hint:GetText() == text then return end
        self.hint:SetText(text)
        layout()
    end
    W.OnFontChanged(row.hint, layout)
    row:SetHint(hint)
    row.toggle = W.Switch(row, width-140, 22, change)
    return row
end

function W.SliderText(range, value)
    if value == "auto" then return E.L.auto end
    return tostring(value) .. (range.suffix or "")
end

-- A drag previews the number and creates one undo entry on release.
-- Setting the thumb during a redraw never writes a profile.
function W.Slider(parent, x, y, width, range, change)
    local slider = CreateFrame("Slider", nil, parent)
    local step = range.step or 1
    local first, last = range.auto and range.min-step or range.min, range.max
    local track = width-142
    slider:SetPoint("TOPLEFT", x, -y)
    slider:SetSize(track, 32)
    slider:SetOrientation("HORIZONTAL")
    slider:SetMinMaxValues(first, last)
    slider:SetValueStep(step)
    slider:SetObeyStepOnDrag(true)
    W.Block(slider, 7, 14, track-14, 4, W.raised)
    local fill = W.Block(slider, 7, 14, 1, 4, W.accent)
    local thumb = slider:CreateTexture(nil, "OVERLAY")
    thumb:SetSize(14, 22)
    thumb:SetColorTexture(unpack(W.accent))
    slider:SetThumbTexture(thumb)
    slider.amount = W.Label(slider, track+8, 0, width-track-8, 32, W.font.small, W.white, "CENTER")
    local function preview(self, value)
        value = math.floor(value+0.5)
        fill:SetShown(value > first)
        fill:SetSize(math.max(1, (track-14)*(value-first)/(last-first)), 4)
        self.amount:SetText(W.SliderText(range, range.auto and value == first and "auto" or value))
    end
    local function commit(self)
        if not self:IsEnabled() or not self:IsVisible() then return end
        local value = math.floor(self:GetValue()+0.5)
        if range.auto and value == first then value = "auto" end
        if value ~= self.saved then change(value) end
    end
    slider:SetScript("OnValueChanged", preview)
    slider:SetScript("OnMouseUp", commit)
    slider:EnableMouseWheel(true)
    slider:SetScript("OnMouseWheel", function(self, delta)
        if not self:IsEnabled() then return end
        self:SetValue(self:GetValue() + (delta > 0 and step or -step))
        commit(self)
    end)
    function slider:Refresh(value, enabled)
        self.saved = value
        self:SetEnabled(enabled)
        self:SetAlpha(enabled and 1 or W.theme.disabledAlpha)
        self:SetValue(type(value) == "number" and value or first)
        preview(self, self:GetValue())
    end
    return slider
end

-- Scroll whole rows, using the same offset for wheel input and thumb dragging.
function W.Scrollbar(parent, rows, rowHeight, change)
    local height
    local slider = CreateFrame("Slider", nil, parent)
    slider:SetPoint("TOPRIGHT", -2, -2)
    slider:SetOrientation("VERTICAL")
    slider:SetValueStep(1)
    slider:SetObeyStepOnDrag(true)
    W.Fill(slider, W.ink)
    local track = W.Block(slider, 7, 0, 4, 0, W.raised)
    local thumb = slider:CreateTexture(nil, "OVERLAY")
    thumb:SetColorTexture(unpack(W.accent))
    slider:SetThumbTexture(thumb)
    -- Lists whose rows grow with the font show fewer of them. Configure next.
    function slider:SetRows(count, size)
        rows, height = count, count*size
        self:SetSize(18, height)
        track:SetSize(4, height)
    end
    slider:SetRows(rows, rowHeight)
    function slider:Configure(total, offset)
        local limit = math.max(0, total-rows)
        self:SetShown(limit > 0)
        self:SetMinMaxValues(0, math.max(1, limit))
        thumb:SetSize(10, math.max(24, math.floor(height*rows/math.max(rows, total))))
        self:SetValue(math.max(0, math.min(limit, offset)))
    end
    slider:SetScript("OnValueChanged", function(self)
        if self:IsVisible() then change() end
    end)
    parent:EnableMouseWheel(true)
    parent:SetScript("OnMouseWheel", function(_, delta)
        if slider:IsVisible() then slider:SetValue(slider:GetValue() - delta) end
    end)
    return slider
end

-- Clip content that is taller than its view. The scrollbar keeps a 20-unit
-- column of its own, so content ends before it. One wheel step moves the given
-- distance and the last one stops where the content ends. A down arrow below
-- the scrollbar shows until then and moves one step per click.
function W.ScrollArea(parent, x, width, step, change)
    local view = CreateFrame("Frame", nil, parent)
    local scroll = CreateFrame("ScrollFrame", nil, view)
    scroll:SetPoint("TOPLEFT", 0, 0)
    view.content = CreateFrame("Frame", nil, scroll)
    scroll:SetScrollChild(view.content)
    local range = 0
    local function draw()
        local offset = math.min(range, math.floor(view.slider:GetValue()+0.5)*step)
        scroll:SetVerticalScroll(offset)
        view.arrow:SetShown(offset < range)
        change(offset)
    end
    view.slider = W.Scrollbar(view, 1, step, draw)
    view.arrow = W.Action(view, 0, 0, 18, 24, "down", nil, function()
        view.slider:SetValue(view.slider:GetValue()+1)
    end, "secondary", W.accent)
    view.arrow:ClearAllPoints()
    view.arrow:SetPoint("BOTTOMRIGHT", -2, 2)
    -- Call this for other content only. It moves the view to the given offset.
    function view:Configure(y, height, total, offset)
        self:ClearAllPoints()
        self:SetPoint("TOPLEFT", x, -y)
        self:SetSize(width, height)
        scroll:SetSize(width-20, height)
        self.content:SetSize(width-20, total)
        range = math.max(0, total-height)
        local rows = math.floor(height/step)
        -- Leave room for the arrow and a 4-unit gap, even while it is hidden.
        self.slider:SetRows(rows, (height-32)/rows)
        self.slider:Configure(rows+math.ceil(range/step), math.ceil(offset/step))
        draw()
    end
    return view
end

-- A single inset edge makes focus visible without shifting the field or
-- replacing text selection, Escape or any native edit box behaviour.
local function focusLine(parent, width, height, edit)
    local edge = W.Block(parent, 0, height-2, width, 2, W.accent)
    edge:Hide()
    if edit then
        edit:HookScript("OnEditFocusGained", function() edge:Show() end)
        edit:HookScript("OnEditFocusLost", function() edge:Hide() end)
    end
    parent:HookScript("OnHide", function() edge:Hide() end)
    return edge
end

-- Native multiline selection permits keyboard copy without touching the
-- clipboard. Keep the report immutable and discard any typed or pasted input.
function W.ReportBox(parent, x, y, width, rows)
    local step = 24
    local view = CreateFrame("Frame", nil, parent)
    view:SetPoint("TOPLEFT", x, -y)
    view:SetSize(width, rows*step+4)
    local scroll = CreateFrame("ScrollFrame", nil, view)
    scroll:SetPoint("TOPLEFT", 0, -2)
    scroll:SetSize(width-24, rows*step)
    local box = CreateFrame("EditBox", nil, scroll)
    -- As in Blizzard's script error frame, provide a viewport-sized field.
    -- Multiline edit boxes expand the scroll child as the text wraps.
    box:SetSize(width-24, rows*step)
    box:SetAutoFocus(false)
    box:SetFontObject(GameFontHighlight)
    readable(box, W.font.small)
    box:SetTextColor(unpack(W.white))
    box:SetJustifyV("TOP")
    box:SetMultiLine(true)
    box:SetScript("OnEscapePressed", function() parent:Hide() end)
    box:SetScript("OnTextChanged", function(self, userInput)
        if userInput then self:SetText(view.text or "") end
    end)
    scroll:SetScrollChild(box)
    view.box = box
    view.focus = focusLine(view, width-24, rows*step+4, box)
    local range = 0
    view.slider = W.Scrollbar(view, rows, step, function()
        scroll:SetVerticalScroll(math.min(range, view.slider:GetValue()*step))
    end)
    scroll:SetScript("OnScrollRangeChanged", function(_, _, height)
        if (issecretvalue and issecretvalue(height)) or not view:IsVisible() then return end
        range = math.max(0, height)
        view.slider:Configure(rows + math.ceil(range/step), view.slider:GetValue())
    end)
    view.slider:Configure(rows, 0)
    function view:SetReport(text)
        if text == self.text then return end
        self.text = text
        box:ClearFocus()
        box:SetText(text)
        box:SetCursorPosition(0)
        box:HighlightText(0, 0)
        if text == "" then self.slider:Configure(rows, 0) else self.slider:SetValue(0) end
        scroll:SetVerticalScroll(0)
    end
    function view:SelectReport()
        box:SetFocus()
        box:HighlightText()
    end
    return view
end

-- One focusable field with a separate list layer. The caller owns selection.
function W.Dropdown(parent, x, y, width, toggle, above)
    local field = W.Button(parent, x, y, width, 38, "", toggle):SetVariant("field")
    field.label:ClearAllPoints()
    field.label:SetPoint("TOPLEFT", 12, 0)
    field.label:SetSize(width-52, 38)
    field.label:SetJustifyH("LEFT")
    field.arrow = W.Glyph(field, width-30, 9, 20, "down")
    field.focus = focusLine(field, width, 38)
    local list = CreateFrame("Frame", nil, parent)
    list:Hide()
    list:SetFrameLevel(parent:GetFrameLevel()+10)
    if above then list:SetPoint("BOTTOMLEFT", field, "TOPLEFT", 0, 2)
    else list:SetPoint("TOPLEFT", field, "BOTTOMLEFT", 0, -2) end
    list:EnableMouse(true)
    W.Fill(list, W.raised)
    local function opened(open)
        W.SetGlyph(field.arrow, open == (above == true) and "down" or "up")
        field.focus:SetShown(open)
    end
    list:SetScript("OnShow", function() opened(true) end)
    list:SetScript("OnHide", function() opened(false) end)
    opened(false)
    return field, list
end

local function captureText(region)
    local function values(...)
        for i = 1, select("#", ...) do
            local value = select(i, ...)
            assert(not issecretvalue or not issecretvalue(value))
        end
        return { ... }
    end
    local state = { font = values(region:GetFont()), color = values(region:GetTextColor()),
        shadow = values(region:GetShadowOffset()) }
    assert(state.font[1] and state.color[1] and state.shadow[1])
    return state
end

local function restoreText(region, state)
    textStyles[region] = nil
    region:SetFont(unpack(state.font))
    region:SetTextColor(unpack(state.color))
    region:SetShadowOffset(unpack(state.shadow))
end

-- Keep the native quantity string, including Blizzard's localized abbreviations.
function W.CurrencyAmount(label, width)
    local saved = captureText(label)
    readable(label, W.font.small)
    label:SetTextColor(unpack(W.white))
    textStyles[label].fitWidth = width
    W.PreviewFont(label, E.db.typeface, E.db.fontSize)
    return function() restoreText(label, saved) end
end

-- Keep Blizzard's search field, focus, filter callbacks, character limit and clear button.
-- Only change these two local font instances while the bag skin owns the field.
function W.SearchSkin(box)
    local fill = W.Fill(box, W.surface)
    fill:ClearAllPoints()
    fill:SetPoint("TOPLEFT", -20, 0)
    fill:SetPoint("BOTTOMRIGHT", 0, 0)
    local lens = W.Glyph(box, -12, 7, 18, "search")
    fill:Hide()
    lens:Hide()
    local saved
    return function(enabled)
        if enabled and not saved then
            local originals = { [box] = captureText(box) }
            if box.Instructions then originals[box.Instructions] = captureText(box.Instructions) end
            saved = originals
            for region in pairs(saved) do
                readable(region, W.font.body)
                region:SetTextColor(unpack(region == box and W.white or W.muted))
            end
        elseif not enabled and saved then
            for region, state in pairs(saved) do restoreText(region, state) end
            saved = nil
        end
        fill:SetShown(enabled)
        lens:SetShown(enabled)
    end
end

-- Plain, single-line input. Leave a permanent label beside or above it.
function W.Field(parent, x, y, width, limit, height)
    height = height or 38
    local box = CreateFrame("EditBox", nil, parent)
    box:SetPoint("TOPLEFT", x, -y)
    box:SetSize(width, height)
    box:SetAutoFocus(false)
    box:SetFontObject(GameFontHighlight)
    readable(box, W.font.body)
    box:SetTextColor(unpack(W.white))
    box:SetTextInsets(10, 10, 0, 0)
    box:SetMaxLetters(limit)
    W.Fill(box, W.surface)
    box.focus = focusLine(box, width, height, box)
    box:SetScript("OnEscapePressed", box.ClearFocus)
    box:HookScript("OnHide", box.ClearFocus)
    return box
end

function W.Search(parent, x, y, width, changed, placeholder, height)
    height = height or 38
    local box = W.Field(parent, x, y, width, 120, height)
    box:SetTextInsets(40, 42, 0, 0)
    box.icon = W.Glyph(box, 10, (height-20)/2, 20, "search")
    local hint = W.Label(box, 40, 0, width-82, height, nil, W.muted)
    hint:SetText(placeholder or E.L.search)
    local function clear() box:SetText("") box:ClearFocus() end
    box.clear = W.Close(box, width-35, (height-32)/2, clear, E.L.clear)
    box.clear:Hide()
    function box:SetFieldWidth(w)
        self:SetSize(w, height)
        self.focus:SetSize(w, 2)
        hint:SetSize(w-82, height)
        self.clear:SetPoint("TOPLEFT", w-35, -(height-32)/2)
    end
    box:SetScript("OnEscapePressed", clear)
    box:SetScript("OnTextChanged", function(self)
        local text = self:GetText()
        hint:SetShown(text == "")
        self.clear:SetShown(text ~= "")
        changed(text)
    end)
    return box
end

-- A shown region can still lack a rectangle after its parent changes scale.
local function resolveNavRegion(region, ...)
    if region:IsRectValid() then return end
    region:ClearAllPoints()
    region:SetPoint(...)
end

function W.Nav(parent, y, label, symbol, status, click)
    local height = status and 32 or 52
    local b = buttonBase(parent, 200, height, "LEFT", parent, "TOPLEFT", 16, -y-height/2)
    b.nav = true
    b.icon = W.Glyph(b, 12, (height-24)/2, 24, symbol)
    local marker = W.Block(b, 0, 0, 3, height, W.accent)
    b.label = W.Label(b, 48, 0, 150, height)
    W.SetFittedText(b.label, label, 150)
    buttonBehavior(b, height, click, marker):SetVariant("ghost")
    function b:ResolveLayout()
        -- Forever can retain the size and anchor but lose the hit rectangle.
        -- Rebuild it from the bottom edge without relying on another row.
        resolveNavRegion(self, "BOTTOMLEFT", parent, "TOPLEFT", 16, -y-height)
        resolveNavRegion(self.icon, "LEFT", self, "LEFT", 12, 0)
        resolveNavRegion(self.marker, "LEFT", self, "LEFT", 0, 0)
        resolveNavRegion(self.label, "LEFT", self, "LEFT", 48, 0)
    end
    if status then
        b.icon:SetDesaturated(true)
        b.icon:SetAlpha(0.75)
    end
    b:SetState(false, not status)
    return b, y+height
end

-- Order only visible suite windows. Blizzard owns the bag trees at MEDIUM.
-- Move our dialogs around them without changing native levels, scripts or parents.
local windows, mouse = {}, CreateFrame("Frame")
local function secret(value)
    return issecretvalue and issecretvalue(value)
end

local function layer(panel, strata, level)
    local forbidden = panel:IsForbidden()
    if secret(forbidden) or forbidden then return end
    if InCombatLockdown() then
        local protected = panel:IsProtected()
        if secret(protected) or protected then
            E.Listen(mouse, "PLAYER_REGEN_ENABLED")
            return
        end
    end
    local current, depth = panel:GetFrameStrata(), panel:GetFrameLevel()
    if secret(current) or secret(depth) then return end
    if current ~= strata then panel:SetFrameStrata(strata) end
    if depth ~= level then panel:SetFrameLevel(level) end
end

local function arrange()
    local strata = "DIALOG"
    for i = #windows, 1, -1 do
        local panel = windows[i]
        if panel.ownsNative then
            strata = "LOW"
        else
            -- Leave room for the dropdown and its buttons (up to 13 levels).
            layer(panel, strata, 2 + (i-1)*16)
        end
    end
end

local function removeWindow(panel)
    for i, current in ipairs(windows) do
        if current == panel then table.remove(windows, i) return true end
    end
end

function W.FocusWindow(panel)
    if windows[#windows] == panel or not removeWindow(panel) then return end
    windows[#windows+1] = panel
    arrange()
end

mouse:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_REGEN_ENABLED" then
        self:UnregisterEvent(event)
        arrange()
        return
    end
    local foci = GetMouseFoci()
    if secret(foci) or not foci then return end
    local frame = foci[1]
    while not secret(frame) and frame and frame ~= UIParent do
        if not frame.IsForbidden then return end
        local forbidden = frame:IsForbidden()
        if secret(forbidden) or forbidden then return end
        for _, panel in ipairs(windows) do
            if frame == panel or (panel.ownsNative and panel.ownsNative(frame)) then
                W.FocusWindow(panel)
                return
            end
        end
        if not frame.GetParent then return end
        frame = frame:GetParent()
    end
end)

function W.TrackWindow(panel, ownsNative)
    if not GetMouseFoci then return end
    panel.ownsNative = ownsNative
    panel:HookScript("OnShow", function(self)
        if #windows == 1 and not E.Listen(mouse, "GLOBAL_MOUSE_DOWN") then return end
        windows[#windows+1] = self
        arrange()
    end)
    panel:HookScript("OnHide", function(self)
        if not removeWindow(self) then return end
        if #windows < 2 then mouse:UnregisterEvent("GLOBAL_MOUSE_DOWN") end
        if #windows == 0 then mouse:UnregisterEvent("PLAYER_REGEN_ENABLED") end
        arrange()
    end)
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
        self:SetScale(math.min(maxScale or 1, (UIParent:GetWidth()-32)/self:GetWidth(), (UIParent:GetHeight()-32)/self:GetHeight()))
    end
    panel:SetScript("OnShow", function(self)
        fit(self)
        E.Listen(self, "UI_SCALE_CHANGED")
        E.Listen(self, "DISPLAY_SIZE_CHANGED")
    end)
    panel:SetScript("OnEvent", fit)
    panel:SetScript("OnSizeChanged", fit)
    panel:SetScript("OnHide", function(self)
        self:UnregisterAllEvents()
        if self.onClose then self.onClose() end
    end)
    W.TrackWindow(panel)
    W.Fill(panel, W.ink)
    panel.icon = W.Icon(panel, 16, 12, 32, icon or W.logo)
    panel.title = W.Label(panel, 56, 12, width - 176, 32, W.font.title)
    panel.title:SetText(title)
    panel.close = W.Close(panel, width - 48, 12, function() panel:Hide() end)
    table.insert(UISpecialFrames, name)
    return panel
end

-- An invisible target for a borrowed key. WoW runs the macro in its own code
-- on key down. It has no size, so the mouse can never reach it.
function W.SecureKey(name, macro, prepare)
    local button = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
    button:RegisterForClicks("AnyDown")
    button:SetAttribute("useOnKeyDown", true)
    button:SetAttribute("type", "macro")
    button:SetAttribute("macrotext", macro)
    button:SetScript("PreClick", prepare)
    return button
end
