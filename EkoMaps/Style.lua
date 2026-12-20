local _, M = ...
local W, read = EkoSystem.Widgets, M.read

-- Blizzard owns all input, geometry, button states and the map canvas. Only
-- mute known decorations. Never hide a native frame or change a global CVar.
local function safe(region, parent)
    return M.available(region) and read(region.IsProtected, region) == false
        and read(region.IsAnchoringRestricted, region) == false
        and (not parent or read(region.GetParent, region) == parent)
end

local function mute(s, parent, region)
    if not safe(region, parent) then return end
    s.keep[region] = true
    if s.original[region] then return end
    local alpha = read(region.GetAlpha, region)
    if M.blocked.Skin or not M.number(alpha) or alpha == 0 then return end
    s.original[region] = { parent = parent, alpha = alpha }
    region:SetAlpha(0)
end

local function restore(s)
    for region, saved in pairs(s.original) do
        if not s.keep[region] and safe(region, saved.parent) then
            local alpha = read(region.GetAlpha, region)
            if alpha == 0 then
                pcall(region.SetAlpha, region, saved.alpha)
                alpha = read(region.GetAlpha, region)
            end
            if M.number(alpha) and alpha ~= 0 then s.original[region] = nil end
        end
    end
end

local minimap = { original = {} }
function M.minimapStyle(active)
    if InCombatLockdown() then return end
    if not active and not next(minimap.original) then return end
    minimap.keep = {}
    local container = M.available(MinimapCluster) and MinimapCluster.MinimapContainer
    local native = M.available(container) and container.PlayerCoords
    if active and not M.blocked.Skin and safe(native, container) then mute(minimap, container, native) end
    restore(minimap)
end

local function decorations(s, parent, keys)
    for _, key in ipairs(keys) do mute(s, parent, parent[key]) end
end

local function surface(s, host, color)
    local fill = s.fills[host] or W.Underlay(host, color, -7)
    s.fills[host] = fill
    s.show[fill] = true
    fill:Show()
end

local function face(s, parent, button, symbol, kind, text, width)
    if M.blocked.Skin or not safe(button, parent) then return end
    local f = s.faces[button] or W.ButtonSkin(button, symbol, kind or "toolbar")
    s.faces[button], s.show[f] = f, true
    f:Apply(text, width)
    return f
end

-- The native nav bar recycles buttons and rebuilds their names on a map
-- change. Match their current widths and leave the dropdown targets intact.
local function breadcrumb(s, nav, b)
    if not safe(b, nav) or not M.available(b.text) then return end
    local name, w = read(b.text.GetText, b.text), read(b.GetWidth, b)
    if type(name) ~= "string" or name == "" or not M.number(w) or w < 28 then return end
    local arrow = b.MenuArrowButton
    if M.secret(arrow) then return end
    if arrow then
        if not safe(arrow, b) then return end
        local shown = read(arrow.IsShown, arrow)
        if shown == nil then return end
        if shown then
            if w < 53 then return end
            face(s, b, arrow, "down", "menuArrow")
            w = w-32
        end
    end
    decorations(s, b, { "arrowUp", "arrowDown" })
    face(s, nav, b, b ~= nav.homeButton and "next" or nil, "crumb", name, w)
end

local function navigation(s, map)
    local nav = map.NavBar
    if not safe(nav, map) or not M.table(nav.navList) then return end
    decorations(s, nav, { "overlay", "InsetBorderBottomLeft", "InsetBorderBottomRight",
        "InsetBorderBottom", "InsetBorderLeft", "InsetBorderRight" })
    if not s.fills[nav] then
        local fill = W.Block(nav, 0, 0, 1, 1, W.panel)
        fill:ClearAllPoints()
        fill:SetAllPoints()
        s.fills[nav] = fill
    end
    s.fills[nav]:Show()
    s.show[s.fills[nav]] = true
    face(s, nav, nav.overflowButton, "down", "overflow")
    for _, b in ipairs(nav.navList) do breadcrumb(s, nav, b) end
end

local function filters(s, map)
    local filter = map.WorldMapTrackingOptionsButton
    if not safe(filter, map) then return end
    decorations(s, filter, { "Border", "Background" })
    if safe(filter.FilterCounter, filter) then
        mute(s, filter, filter.FilterCounterBanner)
        surface(s, filter.FilterCounter, W.surface)
    end
    local main = face(s, map, filter, "sliders")
    local reset = face(s, filter, filter.ResetButton, "reset")
    if not main or not reset or reset.tooltip then return end
    reset.tooltip = M.L.resetFilters
    -- Move only the sliders glyph clear of the 23-unit reset target.
    -- A menu response can toggle Reset without a map change.
    local function align()
        local compact = read(reset.IsVisible, reset)
        local size = compact and 16 or 18
        main.glyph:SetSize(size, size)
        main.glyph:SetPoint("CENTER", compact and -8 or 0, compact and -8 or 0)
    end
    reset:HookScript("OnShow", align)
    reset:HookScript("OnHide", align)
    align()
end

-- Forever's 28-unit targets start three units above the frame. Retail's
-- 24-unit pair extends one unit to the right. Fit only the artwork to the
-- title row, including hover and press, and leave the actual buttons alone.
local function titleButton(s, parent, button, symbol, width)
    if not safe(button, parent) or (width ~= 24 and width ~= 28) then return end
    local textures = {}
    for _, key in ipairs({ "GetNormalTexture", "GetHighlightTexture", "GetPushedTexture", "GetDisabledTexture" }) do
        local t = read(button[key], button)
        if not safe(t, button) then return end
        textures[#textures+1] = t
    end
    local f = face(s, parent, button, symbol)
    if not f then return end
    for _, t in ipairs(textures) do mute(s, button, t) end
    f:ClearAllPoints()
    f:SetSize(24, 24)
    f:SetPoint("CENTER", button, "CENTER", width == 24 and -1 or 0, width == 28 and -1 or 0)
end

local function controls(s, map, border)
    local close = border.CloseButton
    local measured = safe(close, border) and read(close.GetWidth, close)
    local width = M.number(measured) and math.floor(measured+0.5)
    -- One unit separates the native buttons. Continue their center spacing.
    s.gearInset = width == 24 and 50 or 60
    titleButton(s, border, close, "close", width)
    local size = border.MaximizeMinimizeFrame
    if safe(size, border) then
        titleButton(s, size, size.MaximizeButton, "expand", width)
        titleButton(s, size, size.MinimizeButton, "restore", width)
    end
    local help = border.Tutorial
    if safe(help, border) then
        decorations(s, help, { "I", "Ring", "BigIPulse", "RingPulse" })
        mute(s, help, read(help.GetHighlightTexture, help))
        face(s, border, help, "info", "help")
    end
    filters(s, map)
    -- Keep Blizzard's active-pin glow and desaturation.
    local pin = map.WorldMapTrackingPinButton
    if safe(pin, map) then
        decorations(s, pin, { "Border", "Background" })
        surface(s, pin, W.surface)
    end
    local side = map.SidePanelToggle
    if safe(side, map) then
        face(s, side, side.OpenButton, "next")
        face(s, side, side.CloseButton, "prev")
    end
end

local function quests(s, map)
    local log = map.QuestLog
    if not safe(log, map) or not safe(log.QuestsFrame, log) then return end
    local scroll = log.QuestsFrame.ScrollFrame
    if not safe(scroll, log.QuestsFrame) then return end
    -- The quest details page uses dark ink on parchment. Keep that page and
    -- every interactive quest row, tracker, reward and objective unchanged.
    surface(s, scroll, W.panel)
    mute(s, scroll, scroll.Background)
    if safe(scroll.BorderFrame, scroll) then
        decorations(s, scroll.BorderFrame, { "Border", "TopDetail", "Shadow" })
    end
    local search = scroll.SearchBox
    if safe(search, scroll) then
        decorations(s, search, { "Left", "Middle", "Right" })
        surface(s, search, W.surface)
    end
end

local function apply(s, map)
    local border = map.BorderFrame
    if not safe(border, map) or not safe(border.NineSlice, border)
        or not safe(border.TitleContainer, border) or not safe(border.PortraitContainer, border)
        or not safe(map.TitleCanvasSpacerFrame, map) then return false end
    surface(s, map, W.ink)
    decorations(s, border, { "NineSlice", "PortraitContainer", "TopTileStreaks", "InsetBorderTop" })
    -- SetupTitle reparents only the texture. Its parentKey remains on BorderFrame.
    mute(s, map, border.Bg)
    if safe(map.OverscrollBG, map) then
        decorations(s, map.OverscrollBG, { "Texture", "TopLeftVignette", "TopRightVignette",
            "BottomLeftVignette", "BottomRightVignette" })
        surface(s, map.OverscrollBG, W.panel)
    end
    local questie = read(C_AddOns and C_AddOns.IsAddOnLoaded, "Questie")
    s.title = M.coords or not questie
    if s.title then mute(s, border, border.TitleContainer) end
    navigation(s, map)
    controls(s, map, border)
    quests(s, map)
    return true
end

local function coordinates(s, map)
    if not M.table(map.overlayFrames) then return end
    for _, overlay in ipairs(map.overlayFrames) do
        if safe(overlay, map) and safe(overlay.CrosshairCoords, overlay)
            and safe(overlay.PlayerCoords, overlay) and safe(overlay.CursorCoords, overlay) then
            mute(s, overlay, overlay.PlayerCoords)
            mute(s, overlay, overlay.CursorCoords)
            -- Never suppress the gamepad crosshair.
            break
        end
    end
end

function M.mapStyle(view)
    local map, s = view.map, view.skin
    if not s then
        s = { original = {}, fills = {}, faces = {}, shown = {} }
        view.skin = s
    end
    if InCombatLockdown() then
        -- Recycled breadcrumb text may change in combat. Let native labels
        -- show immediately and defer writes to the native art until unlock.
        for _, f in pairs(s.faces) do if f.rule then f:Hide() end end
        return false
    end
    s.keep, s.show = {}, {}
    local ok, styled
    if view.visible and not M.blocked.Skin and safe(map)
        and not (M.available(map.GamepadMapTrimTexture) and read(map.GamepadMapTrimTexture.IsShown, map.GamepadMapTrimTexture)) then
        ok, styled = pcall(apply, s, map)
        if ok and M.coords then ok = pcall(coordinates, s, map) end
    end
    if not ok or M.blocked.Skin then
        s.keep, styled = {}, false
        for f in pairs(s.show) do f:Hide() end
        s.show = {}
    end
    for f in pairs(s.shown) do if not s.show[f] then f:Hide() end end
    s.shown = s.show
    restore(s)
    return styled
end
