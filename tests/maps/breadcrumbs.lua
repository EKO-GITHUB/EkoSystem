local setup = dofile("tests/maps/map.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local map, W = setup(s), E.Widgets
    local function child(parent, name, kind)
        local f = g.CreateFrame(kind or "Frame", nil, parent)
        parent[name] = f
        return f
    end
    local border = child(map, "BorderFrame")
    for _, key in ipairs({ "TitleContainer", "NineSlice", "PortraitContainer" }) do child(border, key) end
    child(map, "TitleCanvasSpacerFrame")
    local nav = child(map, "NavBar")
    nav:SetSize(580, 33)
    local overflow = child(nav, "overflowButton", "DropdownButton")
    overflow:SetSize(44, 30)
    overflow:Hide()
    local function crumb(key, text, width)
        local b = child(nav, key, "Button")
        child(b, "text", "FontString"):SetText(text)
        b:SetSize(width, 30)
        if key ~= "homeButton" then
            child(b, "MenuArrowButton", "DropdownButton"):SetSize(27, 31)
            b.MenuArrowButton:SetPoint("RIGHT", b, "TOPRIGHT", -2, -15)
        end
        return b
    end
    local home = crumb("homeButton", "World", 78)
    -- NavBar_AddButton measures the native 12-unit font, then adds 53.
    local continent = crumb("continent", "Eastern Kingdoms", 169)
    local zone = crumb("zone", "Wetlands", 111)
    nav.navList = { home, continent, zone }
    zone:SetEnabled(false)
    local arrow = continent.MenuArrowButton
    local filter = child(map, "WorldMapTrackingOptionsButton", "DropdownButton")
    filter:SetSize(32, 32)
    filter.Icon, filter.highlight = filter:CreateTexture(), filter:CreateTexture()
    function filter:GetHighlightTexture() return self.highlight end
    if not forever then
        local counter = child(filter, "FilterCounter")
        counter:SetSize(24, 22)
        counter:SetPoint("RIGHT", filter, "LEFT", 2, -1)
        filter.FilterCounterBanner = filter:CreateTexture()
    end
    local reset = child(filter, "ResetButton", "Button")
    reset:SetSize(23, 23)
    reset:SetPoint("CENTER", filter, "TOPRIGHT", -5, -7)
    reset:Hide()
    local clicks = 0
    local function clicked() clicks = clicks+1 end
    for _, b in ipairs({ overflow, arrow, reset }) do b:SetScript("OnClick", clicked) end
    s.fire("PLAYER_LOGIN")
    E.Edit(M, "account", "coords", true)
    map:Show()
    local skin = M.view.skin
    local faces, tip = skin.faces, g.GameTooltip
    local f = faces[continent]
    eq(f.label:GetUnboundedStringWidth() <= f.label:GetWidth(), true)
    eq(f.label:GetWidth()+f.label.point[2] <= continent:GetWidth()-31, true)
    eq(f.rule:IsShown(), false)
    eq(faces[zone].rule:IsShown(), true)
    eq(faces[home].separator:IsShown(), true)
    eq(faces[overflow]:IsVisible(), false)
    eq(faces[arrow]:GetWidth(), 32)
    eq(arrow:GetWidth(), 27)
    eq(arrow.point[4], -2)
    W.ApplyFont(nil, 20)
    eq(f.label:GetUnboundedStringWidth() <= f.label:GetWidth(), true)
    eq(f.label.fontSize >= 12, true)
    local long = "Östliche Königreiche · Восточные королевства · 東部王國"
    continent.text:SetText(long)
    map:OnMapChanged()
    eq(f.label.fontSize, 12)
    f.label.truncated = true
    continent.handlers.OnEnter(continent)
    eq(tip.text, long)
    continent.text:SetText("Kalimdor")
    f.label.truncated = false
    arrow:Hide()
    continent:SetSize(130, 30)
    map:OnMapChanged()
    eq(tip:IsShown(), false)
    eq(f.label:GetText(), "Kalimdor")
    eq(f.label.fontSize, 19)
    eq(faces[arrow]:IsShown(), false)
    eq(f.rule:GetWidth(), 130)
    continent.handlers.OnLeave(continent)
    home:Hide()
    overflow:Show()
    arrow:Show()
    arrow.restricted = true
    map:OnMapChanged()
    eq(f:IsShown(), false)
    eq(faces[arrow]:IsShown(), false)
    arrow.restricted = false
    map:OnMapChanged()
    eq(f:IsShown(), true)
    local main, resetFace = faces[filter], faces[reset]
    local sliders = main.glyph
    local function layout(active)
        eq(sliders.point[2], 0)
        eq(sliders.point[3], 0)
        eq(sliders:GetWidth(), 18)
        eq(resetFace.allPoints, reset)
        if forever then
            eq(main.point[2], active and -8 or 0)
            eq(main.point[3], 2)
            eq(main:GetWidth(), active and 16 or 23)
            eq(main:GetHeight(), reset:GetHeight())
            if active then
                eq(main.point[3], reset.point[5])
                eq(main.point[2]+main:GetWidth()/2 <= reset.point[4]-reset:GetWidth()/2, true)
            end
        else
            eq(main.allPoints, filter)
            eq(reset.point[5], 0)
        end
    end
    eq(resetFace:IsVisible(), false)
    layout(false)
    eq(filter.Icon:GetAlpha(), 0)
    eq(filter.highlight:GetAlpha(), 0)
    reset:Show()
    layout(true)
    eq(sliders:GetWidth(), resetFace.glyph:GetWidth())
    eq(reset.point[2], filter)
    eq(reset.point[3], "CENTER")
    eq(reset.point[4], forever and 12 or -50)
    if forever then
        -- Nav ends 50 units before the map edge, with a 10-unit gap.
        eq(10+16+reset.point[4]+reset:GetWidth()/2 < 50, true)
    else
        local count = filter.FilterCounter
        eq(reset.point[4]+reset:GetWidth()/2 < -16+count.point[4]-count:GetWidth(), true)
        count:Hide()
        eq(reset.point[4], -28)
        count:Show()
        eq(reset.point[4], -50)
    end
    eq(resetFace.glyph.coords[1], 3/8)
    eq(resetFace.glyph.coords[3], 1/4)
    eq(reset:GetWidth(), 23)
    local anchor = reset.point
    map:OnMapChanged()
    eq(reset.point, anchor)
    filter.handlers.OnEnter(filter)
    eq(main.children[1].color[1], W.raised[1])
    layout(true)
    filter.handlers.OnLeave(filter)
    for _, b in ipairs({ overflow, arrow, reset }) do
        local face = faces[b]
        eq(face:IsVisible(), true)
        eq(face:IsMouseEnabled(), false)
        eq(b.handlers.OnClick, clicked)
        b.handlers.OnEnter(b)
        eq(face.children[1].color[1], W.raised[1])
        b.handlers.OnMouseDown(b)
        eq(face.children[1].color[1], W.ink[1])
        b.handlers.OnMouseUp(b)
        b.handlers.OnClick(b)
        b.handlers.OnLeave(b)
    end
    eq(clicks, 3)
    reset.handlers.OnEnter(reset)
    eq(tip:IsShown(), true)
    eq(tip.text, M.L.resetFilters)
    reset:Hide()
    eq(tip:IsShown(), false)
    layout(false)
    reset:Show()
    if not forever then
        eq(filter.FilterCounterBanner:GetAlpha(), 0)
        eq(filter.FilterCounter:IsVisible(), true)
    end

    -- Parent visibility and gamepad transitions release the anchor. Combat
    -- defers native edits, including a change to the Retail counter.
    map:Hide()
    eq(reset.point[3], "TOPRIGHT")
    map:Show()
    layout(true)
    local trim = child(map, "GamepadMapTrimTexture")
    s.fire("INPUT_DEVICE_INTERFACE_TRANSITION")
    eq(reset.point[3], "TOPRIGHT")
    eq(main:IsVisible(), false)
    trim:Hide()
    s.fire("INPUT_DEVICE_INTERFACE_TRANSITION")
    layout(true)
    local before = reset.point
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    if not forever then filter.FilterCounter:Hide() end
    reset:Hide()
    reset:Show()
    eq(reset.point, before)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(reset.point[4], forever and 12 or -28)
    layout(true)

    -- A new owner takes precedence over our original placement.
    reset:SetPoint("CENTER", filter, "RIGHT", -20, 1)
    map:OnMapChanged()
    eq(reset.point[3], "RIGHT")
    eq(resetFace:IsVisible(), false)
    eq(filter.Icon:GetAlpha(), 1)
    reset:SetPoint("CENTER", filter, "TOPRIGHT", -5, -7)
    reset.restricted = true
    map:OnMapChanged()
    eq(reset.point[3], "TOPRIGHT")
    eq(main:IsVisible(), false)
    reset.restricted = false
    local secret, getPoint = {}, reset.GetPoint
    g.issecretvalue = function(value) return value == secret end
    function reset:GetPoint() return "CENTER", filter, "TOPRIGHT", -5, secret end
    map:OnMapChanged()
    eq(reset.point[3], "TOPRIGHT")
    eq(resetFace:IsVisible(), false)
    reset.GetPoint = getPoint
    map:OnMapChanged()
    layout(true)
    reset.handlers.OnEnter(reset)
    M:Disable()
    eq(tip:IsShown(), false)
    eq(reset:IsVisible(), true)
    eq(resetFace:IsVisible(), false)
    eq(faces[arrow]:IsVisible(), false)
    eq(faces[overflow]:IsVisible(), false)
    eq(reset.point[3], "TOPRIGHT")
    eq(reset.point[4], -5)
    eq(reset.point[5], -7)
    eq(filter.Icon:GetAlpha(), 1)
    eq(filter.highlight:GetAlpha(), 1)
    if not forever then eq(filter.FilterCounterBanner:GetAlpha(), 1) end
    -- A declined anchor write leaves the native filter untouched. Do not retry.
    local attempts = 0
    function reset:SetPoint() attempts = attempts+1 end
    E.Refresh()
    map:OnMapChanged()
    eq(attempts, 1)
    eq(reset:GetNumPoints(), 1)
    eq(reset.point[3], "TOPRIGHT")
    eq(main:IsVisible(), false)
    eq(resetFace:IsVisible(), false)
    eq(filter.Icon:GetAlpha(), 1)
    eq(#E.Diagnostics.List(), 0)
end
