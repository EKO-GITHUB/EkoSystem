local _, M = ...
local W, read = EkoSystem.Widgets, M.read

-- Blizzard owns all input, button states and the map canvas. Only Reset
-- changes anchor. Never hide a native frame or change a global CVar.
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
    if M.stopped("Skin") or not M.number(alpha) or alpha == 0 then return end
    s.original[region] = { parent = parent, alpha = alpha }
    region:SetAlpha(0)
    -- A block report doesn't always name the call. Check the result in combat.
    if M.locked() and read(region.GetAlpha, region) ~= 0 then
        s.original[region] = nil
        M.block("Skin")
    end
end

local function tint(s, parent, region, color)
    if M.stopped("Skin") or not safe(region, parent) then return end
    s.keep[region] = true
    if not s.original[region] then
        local undo = W.TintText(region, color)
        if undo and not M.paused("Skin") then s.original[region] = { parent = parent, undo = undo } end
    end
end

local function restore(s)
    for region, saved in pairs(s.original) do
        if M.paused("Skin") then return end
        if not s.keep[region] and safe(region, saved.parent) then
            if saved.undo then
                if saved.undo() and not M.paused("Skin") then s.original[region] = nil end
            else
                local alpha = read(region.GetAlpha, region)
                if alpha == 0 then
                    pcall(region.SetAlpha, region, saved.alpha)
                    alpha = read(region.GetAlpha, region)
                    if alpha == 0 and M.locked() then M.block("Skin") end
                end
                if M.number(alpha) and alpha ~= 0 then s.original[region] = nil end
            end
        end
    end
end

local minimap = { original = {} }
function M.minimapStyle(active)
    if not active and not next(minimap.original) then return end
    minimap.keep = {}
    local container = M.available(MinimapCluster) and MinimapCluster.MinimapContainer
    local native = M.available(container) and container.PlayerCoords
    if active and not M.stopped("Skin") and safe(native, container) then mute(minimap, container, native) end
    restore(minimap)
end

local function decorations(s, parent, keys)
    for _, key in ipairs(keys) do mute(s, parent, parent[key]) end
end

local function surface(s, host, color, inset)
    local fill = s.fills[host] or W.Underlay(host, color, -7, inset)
    s.fills[host] = fill
    s.show[fill] = true
    fill:Show()
end

local function face(s, parent, button, symbol, kind, text, width)
    if M.stopped("Skin") or not safe(button, parent) then return end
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

-- Replace only the stock CENTER anchor. Never clear it first or overwrite
-- another addon's position. GetPoint may return restricted offsets.
local function resetAt(button, filter, edge, x, y)
    if read(button.GetNumPoints, button) ~= 1 then return end
    local ok, point, parent, to, dx, dy = pcall(button.GetPoint, button, 1)
    if not ok or M.secret(point) or M.secret(parent) or M.secret(to) or M.secret(dx) or M.secret(dy) then return end
    return point == "CENTER" and parent == filter and to == edge
        and type(dx) == "number" and type(dy) == "number" and math.abs(dx-x) < 0.001 and math.abs(dy-y) < 0.001
end

local function moveReset(s, filter, button, counter)
    if M.blocked.Point or s.Reset then return end
    local saved = s.original[button]
    if saved then
        if not resetAt(button, filter, "CENTER", saved.x, saved.y) then return end
    elseif not resetAt(button, filter, "TOPRIGHT", -5, -7) then return end

    -- Forever leaves 50 units after the breadcrumb strip. Retail puts the
    -- filter on the canvas, with an optional counter extending 22 units left.
    local x, y = 12, 2
    if counter then
        local counted = read(counter.IsShown, counter)
        if counted == nil then return end
        x, y = counted and -50 or -28, 0
    end
    if not saved or saved.x ~= x then
        if M.paused("Point") or M.paused("Reset") then return end
        if not pcall(button.SetPoint, button, "CENTER", filter, "CENTER", x, y)
            or not resetAt(button, filter, "CENTER", x, y) then
            M.block("Reset", s)
            return
        end
        if not saved then
            saved = { parent = filter }
            s.original[button] = saved
            function saved.undo()
                if M.stopped("Point") or M.paused("Reset") or not safe(filter) then return end
                local ours = resetAt(button, filter, "CENTER", saved.x, saved.y)
                if ours ~= true then return ours == false end
                if pcall(button.SetPoint, button, "CENTER", filter, "TOPRIGHT", -5, -7)
                    and resetAt(button, filter, "TOPRIGHT", -5, -7) then return true end
                if M.locked() then M.block("Reset", s) end
            end
        end
        saved.x, saved.y = x, y
    end
    s.keep[button] = true
    return true
end

local function filters(s, map)
    local filter = map.WorldMapTrackingOptionsButton
    if not safe(filter, map) then return end
    local button, counter = filter.ResetButton, filter.FilterCounter
    if M.secret(counter) or counter and not safe(counter, filter) then return end
    local icon, highlight = filter.Icon, read(filter.GetHighlightTexture, filter)
    if not counter and (M.secret(icon) or icon and not safe(icon, filter) or highlight and not safe(highlight, filter)) then return end
    if not safe(button, filter) or not moveReset(s, filter, button, counter) then return end
    decorations(s, filter, { "Border", "Background", "Icon" })
    mute(s, filter, highlight)
    if counter then
        mute(s, filter, filter.FilterCounterBanner)
        surface(s, counter, W.surface)
    end
    local main = face(s, map, filter, "sliders")
    local reset = face(s, filter, button, "reset")
    if not main or not reset or reset.tooltip then return end
    reset.tooltip = M.L.resetFilters
    if counter then
        -- The active count and reset state can change independently.
        local function recount()
            if s.show[reset] and safe(map) and safe(filter, map) and safe(counter, filter)
                and safe(button, filter) and read(filter.IsVisible, filter) then
                moveReset(s, filter, button, counter)
            end
        end
        counter:HookScript("OnShow", recount)
        counter:HookScript("OnHide", recount)
        return
    end
    -- The Forever button sits two units below the breadcrumb center.
    -- Keep hover inside the remaining 16 units when Reset appears.
    main:ClearAllPoints()
    local function align()
        local active = read(reset.IsVisible, reset)
        main:SetSize(active and 16 or 23, 23)
        main:SetPoint("CENTER", active and -8 or 0, 2)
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

-- The thumb and steppers keep Blizzard's input, visibility and dimensions.
local function scrollbar(s, scroll)
    local bar = scroll.ScrollBar
    if not safe(bar, scroll) or not safe(bar.Track, bar) then return end
    local track = bar.Track
    local thumb = track.Thumb
    if not safe(thumb, track) then return end
    local pieces = { "Begin", "Middle", "End" }
    decorations(s, track, pieces)
    surface(s, track, W.raised, 2)
    decorations(s, thumb, pieces)
    face(s, track, thumb, nil, "thumb")
    for key, symbol in pairs({ Back = "up", Forward = "down" }) do
        local button = bar[key]
        local f = face(s, bar, button, symbol, "step")
        if f then
            mute(s, button, button.Texture)
            f.glyph:SetSize(14, 14)
        end
    end
end

-- Only standard zone headers use the plain 22-unit list template. Leave
-- campaign art, calling counts, quest colors and the details page native.
local function section(s, contents, button)
    if not safe(button, contents) or not safe(button.ButtonText, button)
        or not safe(button.CollapseButton, button) then return end
    local toggle = button.CollapseButton
    local collapsed = toggle.collapsed
    if M.secret(collapsed) or type(collapsed) ~= "boolean" then return end
    local title = read(button.ButtonText.GetText, button.ButtonText)
    local width = read(button.GetWidth, button)
    local level = read(toggle.GetFrameLevel, toggle)
    if type(title) ~= "string" or title == "" or not M.number(width) or width <= 38 or not M.number(level) then return end
    local f = s.sections[button] or W.ButtonSkin(button, nil, "section")
    s.sections[button] = f
    f:SetFrameLevel(level+1)
    f:Apply(title, width, collapsed)
end

local function sections(s)
    local scroll = s.questScroll
    if not safe(scroll) or not safe(scroll.Contents, scroll) or not M.table(scroll.headerFramePool) then return end
    for button in scroll.headerFramePool:EnumerateActive() do
        if M.stopped("Skin") or M.secret(button) then return end
        section(s, scroll.Contents, button)
    end
end

-- QuestLogQuests_Update releases and reacquires the pool during filtering,
-- expansion and quest updates. Retire old faces even on a failed refresh.
local function updateSections(s)
    for _, f in pairs(s.sections) do f:Hide() end
    if s.questScroll and not M.stopped("Skin") then
        if not pcall(sections, s) or M.stopped("Skin") then
            for _, f in pairs(s.sections) do f:Hide() end
        end
    end
end

local function quests(s, map)
    local log = map.QuestLog
    if not safe(log, map) or not safe(log.QuestsFrame, log) then return end
    local scroll = log.QuestsFrame.ScrollFrame
    if not safe(scroll, log.QuestsFrame) then return end
    surface(s, scroll, W.panel)
    mute(s, scroll, scroll.Background)
    if safe(scroll.BorderFrame, scroll) then
        decorations(s, scroll.BorderFrame, { "Border", "TopDetail", "Shadow" })
    end
    local contents = scroll.Contents
    if safe(contents, scroll) then
        local story = contents.StoryHeader
        if safe(story, contents) then
            surface(s, story, W.surface)
            decorations(s, story, { "Background", "Divider" })
        end
        local divider = contents.Separator
        if safe(divider, contents) then
            mute(s, divider, divider.Divider)
            local rule = s.fills[divider] or W.Separator(divider, 8, 7, 288)
            s.fills[divider], s.show[rule] = rule, true
            rule:Show()
        end
    end
    local search = scroll.SearchBox
    if safe(search, scroll) then
        decorations(s, search, { "Left", "Middle", "Right", "searchIcon" })
        surface(s, search, W.surface)
        tint(s, scroll, search, W.white)
        tint(s, search, search.Instructions, W.muted)
        local lens = s.lenses[search] or W.Glyph(search, 0, 3, 14, "search")
        s.lenses[search], s.show[lens] = lens, true
        lens:Show()
    end
    -- Forever adds this named frame and formats the over-limit warning
    -- inline. Never replace the count or change its visibility on Retail.
    if safe(QuestLogCount, scroll) then
        decorations(s, QuestLogCount, { "Left", "Middle", "Right" })
        surface(s, QuestLogCount, W.surface)
        tint(s, QuestLogCount, QuestLogQuestCount, W.muted)
    end
    local gear = face(s, scroll, scroll.SettingsDropdown, "general")
    if gear then gear.glyph:SetSize(16, 16) end
    scrollbar(s, scroll)
    if hooksecurefunc and type(QuestLogQuests_Update) == "function" then
        if not s.hooked then
            hooksecurefunc("QuestLogQuests_Update", function()
                if s.questScroll then updateSections(s) end
            end)
            s.hooked = true
        end
        s.questScroll = scroll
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

-- Combat can keep the native art out of reach. Leave it and the faces that
-- cover it as they are until combat ends. Only recycled names could go stale,
-- so let Blizzard's own labels show instead.
function M.freezeStyle(view)
    local s = view.skin
    for f in pairs(s.show) do s.shown[f] = true end
    for _, f in pairs(s.faces) do if f.rule then f:Hide() end end
    s.questScroll = nil
    updateSections(s)
    return view.styled == true
end

local function frozen(map)
    return M.paused("Skin") or M.locked() and not safe(map)
end

function M.mapStyle(view)
    local map, s = view.map, view.skin
    if not s then
        s = { original = {}, fills = {}, faces = {}, show = {}, shown = {}, sections = {}, lenses = {} }
        view.skin = s
    end
    s.questScroll = nil
    s.keep, s.show = {}, {}
    local ok, styled
    if view.visible and not M.stopped("Skin") and safe(map)
        and not (M.available(map.GamepadMapTrimTexture) and read(map.GamepadMapTrimTexture.IsShown, map.GamepadMapTrimTexture)) then
        ok, styled = pcall(apply, s, map)
        if ok and M.coords then ok = pcall(coordinates, s, map) end
    end
    if frozen(map) then return M.freezeStyle(view) end
    if not ok or M.blocked.Skin then
        s.questScroll = nil
        s.keep, styled = {}, false
        for f in pairs(s.show) do f:Hide() end
        s.show = {}
    end
    restore(s)
    if frozen(map) then return M.freezeStyle(view) end
    for f in pairs(s.shown) do if not s.show[f] then f:Hide() end end
    s.shown = s.show
    updateSections(s)
    return styled
end
