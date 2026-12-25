return function(s, eq, core, merchant)
    local g, L = s.env, merchant.L
    core.Toggle()
    local f = g.EkoSystemOptions
    f.search:SetText(L.trash .. " " .. L.openRules)
    eq(f.results[1].result.key, "rules")
    f.search.handlers.OnEnterPressed(f.search)
    eq(g.EkoMerchantsReview, nil)
    local rows = f.rows.EkoMerchants
    eq(rows[6].focus:IsVisible(), true)
    eq(f.hint.text, L.bagsHint)
    eq(rows[1].title.text, L.junk)
    for i = 2, 6 do eq(rows[i].section, nil) end
    local open = rows[6].action
    core.Edit(merchant, "account", "rules", true)
    eq(core.undo, nil)
    eq(merchant.settings.rules, nil)
    f.scopes[2].handlers.OnClick(f.scopes[2])
    eq(rows[6].reset:IsVisible(), false)
    eq(rows[6].mark:IsVisible(), false)
    eq(rows[6].path:IsVisible(), false)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(open:IsEnabled(), false)
    open.handlers.OnClick(open)
    eq(g.EkoMerchantsReview, nil)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(open:IsEnabled(), true)
    open.handlers.OnClick(open)
    return open
end
