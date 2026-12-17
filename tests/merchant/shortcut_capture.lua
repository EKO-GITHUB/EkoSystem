return function(newClient, eq, s, E, M, click)
    local g, L, R = s.env, M.L, M.Rules
    E.Toggle()
    local f = g.EkoSystemOptions
    f.search:SetText(L.trash .. " " .. L.junkKey)
    eq(f.results[1].result.key, "junkKey")
    f.search.handlers.OnEnterPressed(f.search)
    local rows = f.rows.EkoMerchant
    local row = rows[6]
    local key = row.shortcut
    eq(row.focus:IsVisible(), true)
    eq(row.title.text, L.junkKey)
    eq(f.hint.text, L.junkKeyHint)
    eq(key.label.text, E.L.no)
    eq(s.keyboard:IsVisible(), false)

    click(key)
    eq(key.label.text, E.L.pressKey)
    eq(key.clear.label.text, E.L.back)
    s.bindings.B, s.overrides.K = "OPENALLBAGS", "OTHER"
    s.key("B")
    eq(key.label.text, E.L.keyConflict)
    s.key("K")
    eq(M.settings.junkKey, false)
    s.key("ESCAPE")
    eq(s.keyboard:IsVisible(), false)
    click(key)
    click(key.clear)
    eq(E.undo, nil)
    click(key)
    s.ctrl, s.alt, s.shift = true, true, true
    s.key("LCTRL")
    eq(key.selected, true)
    s.typing = f.search
    s.key("J")
    eq(M.settings.junkKey, false)
    s.typing = nil
    s.key("J", 2)
    eq(M.settings.junkKey, "ALT-CTRL-SHIFT-J")
    eq(R.get(22), nil)
    eq(row.reset:IsShown(), true)

    click(f.scopes[2])
    eq(key.label.text, "ALT-CTRL-SHIFT-J")
    eq(row.reset:IsShown(), false)
    click(key)
    s.key("U")
    eq(M.settings.junkKey, "ALT-CTRL-SHIFT-U")
    click(row.reset)
    eq(M.settings.junkKey, "ALT-CTRL-SHIFT-J")
    click(key.clear)
    eq(M.settings.junkKey, false)
    eq(row.mark:IsShown(), true)
    eq(row.reset:IsShown(), true)
    click(f.scopes[1])
    eq(key.label.text, "ALT-CTRL-SHIFT-J")
    eq(row.path.to.text:find(E.L.no, 1, true) ~= nil, true)
    eq(s.keyboard:IsVisible(), false)

    local reload = newClient()
    reload.env.EkoUIDB = g.EkoUIDB
    local _, _, restored = reload.load(false, "EkoBags")
    reload.fire("PLAYER_LOGIN")
    eq(restored.settings.junkKey, false)
    E.Undo()
    eq(M.settings.junkKey, "ALT-CTRL-SHIFT-J")
    return f, row
end
