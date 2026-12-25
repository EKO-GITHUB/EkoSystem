local checkFonts = dofile("tests/core/fonts.lua")

return function(s, eq, E)
    local g, map, window = s.env, E.mapButton, s.env.EkoSystemOptions
    eq(window.icon.texture, E.Widgets.logo)
    eq(window.tabs.EkoBags.icon.texture, E.Widgets.sheet)
    eq(window.tabs.EkoMerchants.icon.texture, E.Widgets.sheet)
    eq(window.tabs.EkoBags.icon.coords[1] ~= window.tabs.EkoMerchants.icon.coords[1], true)
    eq(window.statusLabels[3].text, E.L.planned)
    eq(window.undo.label:GetWidth() >= 130, true)
    eq(window.scopes[2].point[2]+window.scopes[2]:GetWidth() < window.undo.point[2], true)
    eq(window.scopeLabel.point[2]+window.scopeLabel:GetWidth() < window.scopes[1].point[2], true)
    eq(window.search.icon.texture, E.Widgets.sheet)
    for _, tab in pairs(window.tabs) do
        eq(tab.icon.texture, tab == window.tabs.EkoSocial and E.Widgets.socialGlyph
            or tab == window.tabs.EkoMinimaps and E.Widgets.minimapGlyph or E.Widgets.sheet)
        local _, bottom = tab:GetRect()
        eq(bottom >= select(2, window:GetRect())+16, true)
    end
    eq(window.tabs.EkoPlates.icon.gray, true)
    eq(window.tabs.EkoPlates:IsEnabled(), false)
    eq(window.mapIcon.texture, E.Widgets.sheet)
    eq(window.updateIcon:IsVisible(), false)
    eq(window.updateToggle.value, true)
    eq(window.updateHint.text, E.L.updateHint)
    window.search:SetText(E.L.updates)
    eq(window.results[1].result.key, "updates")
    window.search.handlers.OnEnterPressed(window.search)
    eq(window.updateFocus:IsVisible(), true)
    eq(s.prefix, "EkoSystemVer1")
    eq(window.general:IsVisible(), true)
    eq(window.mapToggle.label.shadow, 0)
    eq(window.mapToggle.label.fontSize, 15)

    window.search:SetText(E.L.minimap)
    window.search.handlers.OnEnterPressed(window.search)
    eq(window.map.focus:IsVisible(), true)
    for _, term in ipairs({ E.L.motion, E.L.motionHint }) do
        window.search:SetText(term)
        eq(window.results[1].result.key, "motion")
        window.search.handlers.OnEnterPressed(window.search)
        eq(window.map.focus:IsVisible(), false)
        eq(window.motion.focus:IsVisible(), true)
        eq(window.motion.toggle.value, false)
    end
    eq(window.motion.hint:GetText(), E.L.motionHint)
    for _, size in ipairs({ 12, 20 }) do
        E.Widgets.ApplyFont(nil, size)
        for _, row in ipairs({ window.map, window.updates, window.motion }) do
            eq(row.title:GetStringHeight() <= row.title:GetHeight(), true)
            eq(row.hint:GetStringHeight() <= row.hint:GetHeight(), true)
            eq(-row.title.point[3]+row.title:GetHeight() <= -row.hint.point[3], true)
            eq(-row.hint.point[3]+row.hint:GetHeight() <= row:GetHeight(), true)
        end
    end
    E.Widgets.ApplyFont(nil, nil)

    checkFonts(s, eq, E, window)

    map.handlers.OnEnter(map)
    window.mapToggle.handlers.OnClick(window.mapToggle)
    eq(map.rim:GetWidth(), 24)
    eq(g.GameTooltip:IsShown(), false)
    eq(map:IsShown(), false)
    g.SlashCmdList.EKOSYSTEM()
    g.SlashCmdList.EKOSYSTEM()
    window.mapToggle.handlers.OnClick(window.mapToggle)
    eq(map:IsShown(), true)
end
