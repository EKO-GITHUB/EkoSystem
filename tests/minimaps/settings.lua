local install = dofile("tests/minimaps/client.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local x = install(s, forever)
    local E, M = x.load()
    local g, L = s.env, M.L
    E.Toggle()
    local f = g.EkoSystemOptions
    s.clickButton(f.tabs.EkoMinimaps)
    local rows = f.rows.EkoMinimaps
    eq(#rows, 5)
    eq(#M.options, 5)
    eq(M.options[5].key, forever and "dial" or "expansion")
    -- Only Retail's default mask is unknown.
    eq(M.options[1].help:find("/reload", 1, true) ~= nil, not forever)
    local defaults = { square = false, zoom = 0, buttons = "show", header = false, dial = false, expansion = false }
    local sections = 0
    for i, option in ipairs(M.options) do
        eq(option.default, defaults[option.key])
        eq(option.help ~= nil and option.help ~= "", true)
        if option.section then sections = sections+1 end
        eq(rows[i].point[3] - rows[i]:GetHeight() >= -634, true)
        eq(rows[i].title:GetText(), option.label)
    end
    eq(sections, 3)
    eq(f.hint.text, L.guidance)
    eq(f.scopes[1]:IsVisible(), true)
    eq(f.scopes[2]:IsVisible(), true)
    eq(f.roles:IsVisible(), false)

    for _, size in ipairs({ 12, 20 }) do
        E.Widgets.ApplyFont(nil, size)
        for i, row in ipairs(rows) do
            eq(row.title:GetStringHeight() <= row:GetHeight(), true)
            for _, button in ipairs(row.controls) do
                eq(button.label:GetUnboundedStringWidth() <= button.label:GetWidth(), true)
            end
            f.hint:SetText(M.options[i].help)
            eq(f.hint:GetStringHeight() <= 66, true)
        end
    end
    E.Widgets.ApplyFont(nil, nil)

    -- Every label, choice and help text is searchable.
    local terms = { L.square, L.zoom, L.addons, L.header, L.guidance, L.hoverHint, L.menuHint, L.seconds:format(20), L.zoomHint }
    terms[#terms+1] = forever and L.dial or L.expansion
    for _, term in ipairs(terms) do
        f.search:SetText(term)
        local found
        for _, button in ipairs(f.results) do
            found = found or button.result and button.result.module == M
        end
        eq(found, true)
    end
    f.search:SetText(L.menuHint)
    f.search.handlers.OnEnterPressed(f.search)
    eq(rows[3]:IsVisible(), true)
    eq(rows[3].focus:IsVisible(), true)

    -- A character can keep an explicit Off below the account's On.
    E.Edit(M, "account", "header", true)
    eq(x.header[1]:GetAlpha(), 0)
    E.Edit(M, "character", "header", false)
    eq(x.header[1]:GetAlpha(), 1)
    E.Edit(M, "character", "header", nil)
    eq(x.header[1]:GetAlpha(), 0)
    E.Edit(M, "spec", "header", false)
    eq(x.header[1]:GetAlpha(), 0)

    -- Other minimap addons are a suggestion, and only once an option is on.
    s.loaded.HidingBar, s.loaded.SexyMap = true, true
    eq(M:Hint(), L.conflict:format("SexyMap, HidingBar"))
    E.Edit(M, "account", "header", false)
    eq(M:Hint(), L.guidance)
    eq(#E.Diagnostics.List(), 0)
end
