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
    if not forever then
        child(filter, "FilterCounter")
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
    local sliders, resetFace = faces[filter].glyph, faces[reset]
    eq(resetFace:IsVisible(), false)
    eq(sliders.point[2], 0)
    reset:Show()
    eq(sliders.point[2] < 0 and sliders.point[3] < 0, true)
    eq(resetFace.glyph.coords[1], 3/8)
    eq(resetFace.glyph.coords[3], 1/4)
    eq(reset:GetWidth(), 23)
    eq(reset.point[4], -5)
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
    eq(sliders.point[2], 0)
    reset:Show()
    if not forever then
        eq(filter.FilterCounterBanner:GetAlpha(), 0)
        eq(filter.FilterCounter:IsVisible(), true)
    end
    reset.handlers.OnEnter(reset)
    M:Disable()
    eq(tip:IsShown(), false)
    eq(reset:IsVisible(), true)
    eq(resetFace:IsVisible(), false)
    eq(faces[arrow]:IsVisible(), false)
    eq(faces[overflow]:IsVisible(), false)
    if not forever then eq(filter.FilterCounterBanner:GetAlpha(), 1) end
    eq(#E.Diagnostics.List(), 0)
end
