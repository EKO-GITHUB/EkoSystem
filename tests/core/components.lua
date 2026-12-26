return function(newClient, eq)
    local s = newClient()
    local E = s.load(true)
    s.fire("PLAYER_LOGIN")
    E.Toggle()
    local W, f = E.Widgets, s.env.EkoSystemOptions
    local function color(actual, expected)
        for i = 1, 4 do eq(actual[i], expected[i]) end
    end
    local function linear(c)
        return c <= 0.04045 and c/12.92 or ((c+0.055)/1.055)^2.4
    end
    local function luminance(c)
        return 0.2126*linear(c[1]) + 0.7152*linear(c[2]) + 0.0722*linear(c[3])
    end
    for _, pair in pairs(W.theme) do
        if type(pair) == "table" then
            local a, b = luminance(pair.background or W.panel), luminance(pair.foreground)
            eq((math.max(a, b)+0.05)/(math.min(a, b)+0.05) >= 4.5, true)
        end
    end
    -- Inline symbols show the same sheet, cell and tint as a texture.
    local media = [[|TInterface\AddOns\EkoSystem\EkoUI\Media\]]
    eq(W.GlyphText("dungeon"), media .. "Travel.tga:16:16:0:0:256:128:64:128:64:128:207:222:239|t")
    eq(W.GlyphText("station"), media .. "Services.tga:16:16:0:0:256:256:192:256:192:256:207:222:239|t")
    eq(W.GlyphText("compass", W.warning), media .. "Settings.tga:16:16:0:0:512:256:320:384:128:192:255:209:138|t")
    eq(W.GlyphText("EkoSocial"), media .. "SocialGlyph.tga:16:16:0:0:64:64:0:64:0:64:207:222:239|t")
    eq(W.GlyphText("EkoMinimaps"), media .. "MinimapGlyph.tga:16:16:0:0:64:64:0:64:0:64:207:222:239|t")
    eq(W.GlyphText("missing"), W.GlyphText("general"))
    eq(W.GlyphText(), W.GlyphText("general"))
    local drawn = W.Glyph(f, 0, 0, 16, "general")
    for _, name in ipairs({ "general", "EkoMaps", "banker", "repair", "flight", "book", "innkeeper",
        "professiontrainer", "EkoSocial", "EkoMinimaps", "missing" }) do
        W.SetGlyph(drawn, name, W.success)
        local sheet, w, h, left, right, top, bottom = W.GlyphText(name, W.success)
            :match("^|T(.-):16:16:0:0:(%d+):(%d+):(%d+):(%d+):(%d+):(%d+):121:229:165|t$")
        eq(sheet, drawn.texture)
        for i, value in ipairs({ left/w, right/w, top/h, bottom/h }) do eq(value, drawn.coords[i]) end
    end
    drawn:Hide()
    -- One of the client's color tables tints a part of a line.
    eq(W.ColorText("19–30", { r = 1, g = 0.82, b = 0, font = "Any" }), "|cffffd10019–30|r")
    eq(W.ColorText("7", { r = 0, g = 0.5, b = 1 }), "|cff0080ff7|r")
    for _, value in ipairs({ "red", 1, {}, { 1, 0.82, 0 }, { r = 1, g = 1 }, { r = 1, g = 1, b = 1.1 } }) do
        eq(W.ColorText("19–30", value), "19–30")
    end
    eq(W.ColorText("19–30"), "19–30")
    local clicks = 0
    local b = W.Button(f, 2, 4, 120, 32, "Test", function() clicks = clicks + 1 end)
    local compact = W.Button(f, 2, 4, 120, 32, "Test", nil, nil, W.font.small)
    eq(b.label.fontSize, 15)
    eq(compact.label.fontSize, 14)
    compact:Hide()
    color(b.bg.color, W.surface)
    color(b.label.fg, W.white)
    eq(b:SetVariant("ghost"), b)
    eq(b.bg:IsShown(), false)
    b.handlers.OnEnter(b)
    color(b.bg.color, W.raised)
    s.mouseDown(b)
    color(b.bg.color, W.ink)
    eq(b:GetWidth(), 120)
    eq(b.point[2], 2)
    eq(clicks, 0)
    b.handlers.OnMouseUp(b, "LeftButton")
    color(b.bg.color, W.raised)
    b.handlers.OnClick(b)
    eq(clicks, 1)
    b:SetVariant("tab")
    b:SetState(true)
    eq(b.marker:IsShown(), true)
    color(b.label.fg, W.ink)
    b.handlers.OnLeave(b)
    color(b.bg.color, W.accent)
    b:SetState(false)
    color(b.bg.color, W.panel)
    eq(b.marker:IsShown(), false)
    b:SetVariant("primary")
    color(b.bg.color, W.accent)
    s.mouseDown(b)
    b:SetState(false, false)
    eq(b:IsEnabled(), false)
    eq(b:GetAlpha(), 0.72)
    eq(b.marker:IsShown(), false)
    eq(b.pressed, nil)
    b.handlers.OnClick(b)
    b:SetState(false, true)
    b.handlers.OnEnter(b)
    s.mouseDown(b)
    b:Hide()
    b.handlers.OnClick(b)
    eq(clicks, 1)
    eq(b.hover, nil)
    eq(b.pressed, nil)
    b:Show()
    color(b.bg.color, W.accent)
    b:SetVariant("destructive")
    color(b.label.fg, W.warning)
    b.handlers.OnEnter(b)
    color(b.label.fg, W.warning)
    b:SetState(true, true, W.roles.HEALER)
    color(b.bg.color, W.roles.HEALER)
    color(b.label.fg, W.ink)

    eq(f.generalTab.marker:IsShown(), true)
    color(f.generalTab.marker.color, W.accent)
    eq(f.search.focus:IsShown(), false)
    f.search:SetFocus()
    eq(f.search.focus:IsVisible(), true)
    f.search.handlers.OnEscapePressed(f.search)
    eq(f.search.focus:IsVisible(), false)
    f.face.handlers.OnClick(f.face)
    eq(f.face.focus:IsVisible(), true)
    f.dismissFonts.handlers.OnMouseDown(f.dismissFonts)
    eq(f.face.focus:IsVisible(), false)
    local field, list = W.Dropdown(f, 0, 0, 200, function() end)
    eq(list.point[1], "TOPLEFT")
    local down = field.arrow.coords[3]
    list:Show()
    eq(field.arrow.coords[3] ~= down, true)
    list:Hide()
    eq(field.arrow.coords[3], down)

    -- Fewer, taller rows keep the offset and resize the bar and its range.
    local host, moved = s.env.CreateFrame("Frame", nil, f), 0
    local scroll = W.Scrollbar(host, 6, 44, function() moved = moved+1 end)
    scroll:Configure(16, 8)
    eq(scroll.max, 10)
    eq(scroll:GetHeight(), 264)
    eq(scroll.knob:GetHeight(), 99)
    scroll:SetRows(4, 60)
    scroll:Configure(16, scroll:GetValue())
    eq(scroll.max, 12)
    eq(scroll:GetValue(), 8)
    eq(scroll:GetHeight(), 240)
    eq(scroll.knob:GetHeight(), 60)
    moved = 0
    host.handlers.OnMouseWheel(host, -1)
    eq(scroll:GetValue(), 9)
    eq(moved, 1)
    host:Hide()

    -- Content moves by whole steps and stops at its end. The scrollbar keeps
    -- its own column and hides when everything fits. The arrow below it shows
    -- until the end.
    local offset
    local area = W.ScrollArea(f, 0, 300, 44, function(value) offset = value end)
    local frame, arrow = area.content:GetParent(), area.arrow
    local function at(value, range)
        eq(offset, value)
        eq(frame.offset, value)
        eq(area.slider:IsVisible(), range > 0)
        eq(arrow:IsVisible(), value < range)
        eq(area.slider:GetHeight(), 192)
    end
    area:Configure(0, 224, 324, 0)
    eq(area.content:GetWidth(), 280)
    eq(frame:GetWidth() <= 300-2-area.slider:GetWidth(), true)
    at(0, 100)
    for _, value in ipairs({ 44, 88, 100, 100 }) do
        area.handlers.OnMouseWheel(area, -1)
        at(value, 100)
    end
    for _, value in ipairs({ 88, 44, 0, 0 }) do
        area.handlers.OnMouseWheel(area, 1)
        at(value, 100)
    end
    for _, value in ipairs({ 44, 88, 100 }) do
        s.clickButton(arrow)
        at(value, 100)
    end
    -- A click that arrives after the arrow has gone does nothing.
    arrow.handlers.OnClick(arrow, "LeftButton")
    at(100, 100)
    for value, place in pairs({ [0] = 0, [2] = 88, [3] = 100 }) do
        area.slider:SetValue(value)
        at(place, 100)
    end
    area:Configure(0, 224, 324, 50)
    at(88, 100)
    area:Configure(0, 224, 200, 50)
    at(0, 0)
    area:Configure(0, 224, 224, 0)
    at(0, 0)

    -- A silver chevron on the resting fill, inside the scrollbar's column.
    area:Configure(0, 224, 324, 0)
    local x, y, w, h = arrow:GetRect()
    local areaX, areaY = area:GetRect()
    local barX, barY, barWidth = area.slider:GetRect()
    eq(w, 18)
    eq(h, 24)
    eq(x, barX)
    eq(w, barWidth)
    eq(x >= areaX+area.content:GetWidth(), true)
    eq(y-areaY, 2)
    eq(math.floor(barY-y-h+0.5), 4)
    eq(arrow.glyph:GetWidth() <= w, true)
    eq(arrow.label:GetText(), "")
    local reference = W.Glyph(f, 0, 0, 16, "down")
    eq(arrow.glyph.texture, reference.texture)
    for i = 1, 4 do eq(arrow.glyph.coords[i], reference.coords[i]) end
    reference:Hide()
    local function rests()
        eq(arrow.hover, nil)
        eq(arrow.pressed, nil)
        color(arrow.bg.color, W.surface)
        color(arrow.glyph.vertex, W.accent)
        eq(arrow.marker:IsShown(), false)
        eq(arrow:GetAlpha(), 1)
    end
    rests()
    arrow.handlers.OnEnter(arrow)
    color(arrow.bg.color, W.raised)
    color(arrow.glyph.vertex, W.accent)
    eq(s.env.GameTooltip:IsShown(), false)
    s.mouseDown(arrow, "RightButton")
    eq(arrow.pressed, nil)
    s.mouseDown(arrow)
    color(arrow.bg.color, W.ink)
    -- Holding the button never repeats. The wheel goes to the view.
    eq(offset, 0)
    eq(arrow.handlers.OnUpdate, nil)
    eq(s.wheel(arrow, -1), area)
    at(44, 100)
    eq(arrow.pressed, true)
    -- Hiding under the pointer leaves nothing for the next appearance.
    area.slider:SetValue(3)
    at(100, 100)
    rests()
    s.wheel(area, 1)
    at(88, 100)
    rests()
    arrow.handlers.OnEnter(arrow)
    s.clickButton(arrow)
    at(100, 100)
    s.wheel(area, 1)
    rests()
    arrow.handlers.OnEnter(arrow)
    area:Hide()
    area:Show()
    rests()
    area:Hide()

    -- Removing an optional value restores all of the detail's space.
    local bar = W.ProgressBar()
    eq(bar:Layout("Title", "Detail", "123"), true)
    eq(bar.value:IsShown(), true)
    color(bar.value.fg, W.accent)
    eq(bar.detail:GetWidth()+12+bar.value:GetWidth(), bar.track:GetWidth())
    for _, value in ipairs({ false, string.rep("x", 80) }) do
        eq(bar:Layout("Title", "Detail", value or nil), true)
        eq(bar.value:IsShown(), false)
        eq(bar.detail:GetWidth(), bar.track:GetWidth())
    end
    local secret = {}
    s.env.issecretvalue = function(value) return value == secret end
    bar.value.GetUnboundedStringWidth = function() return secret end
    eq(bar:Layout("Title", "Detail", "123"), true)
    eq(bar.value:IsShown(), false)
    eq(bar.detail:GetWidth(), bar.track:GetWidth())
    eq(#E.Diagnostics.List(), 0)
end
