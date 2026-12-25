return function(newClient, eq)
    local s = newClient()
    s.addBag(0, 12)
    s.env.EkoUIDB = { fontSize = 12, animateSwitches = true }
    local E = s.load(true)
    local B = s.loadAddon("EkoBags")
    s.loadAddon("EkoMaps")
    s.loadAddon("EkoMerchants")
    s.loadAddon("EkoTools")
    s.loadAddon("EkoSocial")
    s.loadAddon("EkoMinimaps")
    s.fire("PLAYER_LOGIN")
    E.Toggle()
    local f, W = s.env.EkoSystemOptions, E.Widgets
    local bags = f.tabs.EkoBags
    local left, base = f:GetRect()
    local top = base + f:GetHeight()
    eq(bags.label.fontSize, 12)
    eq(f.motion.toggle.value, true)
    -- Forever reported a visible, enabled 200 x 52 button with one point
    -- but no rectangle. A synthetic click alone would still pass.
    eq(bags:IsVisible(), true)
    eq(bags:IsEnabled(), true)
    eq(bags:GetNumPoints(), 1)
    bags.invalidRect = true
    eq(select("#", bags:GetRect()), 0)
    eq(f.tabs.EkoMaps:IsRectValid(), true)
    s.tick()
    eq(bags:IsRectValid(), true)
    local x, bottom, width, height = bags:GetRect()
    eq(x, left+16)
    eq(bottom, top-180)
    eq(width, 200)
    eq(height, 52)
    local maps = f.tabs.EkoMaps
    local _, mapsBottom = maps:GetRect()
    eq(mapsBottom+maps:GetHeight(), bottom)
    -- A later scale change can invalidate a different row or just its icon.
    local bagsPoint = bags.point
    maps.invalidRect, bags.icon.invalidRect = true, true
    s.fire("UI_SCALE_CHANGED")
    s.fire("DISPLAY_SIZE_CHANGED")
    s.tick()
    eq(maps:IsRectValid(), true)
    eq(bags.icon:IsRectValid(), true)
    eq(bags.point, bagsPoint)
    local function color(actual, expected)
        for i = 1, 4 do eq(actual[i], expected[i]) end
    end
    local function check(button, text, selected, fill)
        local bx, by, bw, bh = button:GetRect()
        eq(bx, left+16)
        eq(bw, 200)
        eq(bh, button:IsEnabled() and 52 or 32)
        eq(button.label:IsVisible(), true)
        eq(button.label:GetText(), text)
        eq(button.marker:IsVisible(), selected)
        eq(button.icon:IsVisible(), true)
        color(button.label.fg, selected and W.white or fill == W.ink and W.accent or fill and W.white or W.muted)
        eq(button.bg:IsVisible(), selected or fill ~= nil)
        if selected or fill then color(button.bg.color, fill or W.surface) end
        if selected then color(button.marker.color, W.accent) end
        local function region(part, layer, inset, w, h)
            eq(part:GetParent(), button)
            eq(part.layer, layer)
            local px, py, pw, ph = part:GetRect()
            eq(px, bx+inset)
            eq(py, by+(bh-h)/2)
            eq(pw, w)
            eq(ph, h)
        end
        region(button.bg, "BACKGROUND", 0, bw, bh)
        region(button.marker, "ARTWORK", 0, 3, bh)
        region(button.icon, "OVERLAY", 12, 24, 24)
        region(button.label, "OVERLAY", 48, 150, bh)
        eq(button.label:GetUnboundedStringWidth() <= button.label:GetWidth(), true)
    end
    local function checkPage(key)
        check(bags, B.name, true)
        local row = f.rows[key][1]
        eq(row.link, nil)
        eq(row.section:IsVisible(), true)
        local active = key == B.name and 1 or 2
        for index, tab in ipairs(f.pageTabs) do
            eq(tab:GetParent(), f.content)
            eq(tab:IsVisible(), true)
            eq(tab.selected, index == active)
            eq(tab.point[2] > x-left+width, true)
            eq(tab.point[2] + tab:GetWidth() < f.scopes[1].point[2], true)
        end
        eq(row.section:GetParent(), f.content)
        eq(row.section.point[2] + row.section:GetWidth() <= f:GetWidth() - 16, true)
        eq(row.section.label.point[2] + row.section.label:GetWidth() <= row.section:GetWidth(), true)
        for _, item in ipairs(f.rows[key]) do
            eq(item.point[2] > x-left+width, true)
            eq(item.point[2] + item:GetWidth() <= f:GetWidth() - 16, true)
        end
    end

    check(f.generalTab, E.L.general, true)
    for _, entry in ipairs(f.entries) do
        local button = f.tabs[entry.name]
        check(button, entry.name, false)
        eq(button:IsEnabled(), entry.module ~= nil)
        if not entry.module then
            eq(button.icon.gray, true)
            eq(button:GetAlpha(), W.theme.disabledAlpha)
        end
    end
    bags.handlers.OnEnter(bags)
    check(bags, B.name, false, W.raised)
    s.mouseDown(bags)
    check(bags, B.name, false, W.ink)
    bags.handlers.OnMouseUp(bags, "LeftButton")
    s.clickButton(bags)
    check(bags, B.name, true, W.raised)
    s.mouseDown(bags)
    check(bags, B.name, true, W.ink)
    bags.handlers.OnLeave(bags)
    checkPage(B.name)
    -- The older failure left the selected fill and glyph intact.
    E.Toggle()
    bags.label.invalidRect, bags.marker.invalidRect = true, true
    E.Toggle()
    s.tick()
    checkPage(B.name)
    s.clickButton(f.pageTabs[2])
    checkPage(B.subpage)
    s.clickButton(f.scopes[2])
    check(bags, B.name, true)
    s.clickButton(f.pageTabs[1])
    checkPage(B.name)
    f.search:SetText(B.L.bankLayout .. " " .. B.L.slotSize .. " 125%")
    check(bags, B.name, false)
    f.search.handlers.OnEnterPressed(f.search)
    checkPage(B.subpage)
    for _, size in ipairs({ 12, 20 }) do
        W.ApplyFont("AddOns/Aurora.ttf", size)
        eq(bags.label.fontSize, size)
        eq(bags.label.fontPath, "AddOns/Aurora.ttf")
        eq(bags.label:GetUnboundedStringWidth() <= bags.label:GetWidth(), true)
        check(bags, B.name, true)
    end
    for _, entry in ipairs(f.entries) do
        check(f.tabs[entry.name], entry.name, entry.module == B)
    end
    for _, name in ipairs({ "EkoMaps", "EkoMerchants", "EkoTools", "EkoSocial", "EkoMinimaps" }) do
        s.clickButton(f.tabs[name])
        check(f.tabs[name], name, true)
        check(bags, B.name, false)
    end
    s.clickButton(f.generalTab)
    check(f.generalTab, E.L.general, true)
    check(bags, B.name, false)
    s.env.ContainerFrameCombinedBags:Show()
    s.tick()
    s.clickButton(B.View.panel.settings)
    eq(f:GetFrameStrata(), "DIALOG")
    checkPage(B.name)
    eq(#s.errors, 0)
    eq(#E.Diagnostics.List(), 0)
end
