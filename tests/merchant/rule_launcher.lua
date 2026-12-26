return function(s, eq, core, merchant)
    local g, L = s.env, merchant.L
    core.Toggle()
    local f = g.EkoSystemOptions
    f.search:SetText(L.trash .. " " .. L.openRules)
    eq(f.results[1].result.key, "rules")
    f.search.handlers.OnEnterPressed(f.search)
    eq(g.EkoMerchantsReview, nil)
    local rules = s.settingRow(merchant, "rules")
    eq(rules.focus:IsVisible(), true)
    eq(f.hint.text, L.bagsHint)
    -- The row belongs to Trash, which starts with junk.
    local junk = s.settingRow(merchant, "junk")
    eq(junk.title.text, L.junk)
    eq(junk.section.label.text, L.trash)
    for _, key in ipairs({ "quick", "gear", "limit", "sellAll", "rules" }) do
        eq(s.settingRow(merchant, key).section, nil)
    end
    local open = rules.action
    core.Edit(merchant, "account", "rules", true)
    eq(core.undo, nil)
    eq(merchant.settings.rules, nil)
    f.scopes[2].handlers.OnClick(f.scopes[2])
    eq(rules.reset:IsVisible(), false)
    eq(rules.mark:IsVisible(), false)
    eq(rules.path:IsVisible(), false)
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
