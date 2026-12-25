local spellbook = dofile("tests/tools/spellbook.lua")
-- The number can come first or last and has no fixed separator.
local formats = { deDE = "Rang %d", frFR = "Rang %d", esES = "Rango %d", esMX = "Rango %d", itIT = "Grado %d",
    koKR = "%d 레벨", ptBR = "Grau %d", ptPT = "Grau %d", ruRU = "Уровень %d", zhCN = "等级 %d", zhTW = "等級%d" }

return function(newClient, eq)
    local s = newClient()
    local book, g = spellbook(s), s.env
    local E, T = book.load()
    local function rank(n) return (formats[g.GetLocale()] or "Rank %d"):format(n) end
    for n = 1, 10 do book.learn(100+n, "Frostbolt", rank(n)) end
    book.learn(201, "Demon Armor", rank(1))
    book.learn(202, "Demon Armor", rank(2))
    book.learn(300, "Shoot")
    book.put(1, 101)
    book.put(2, 109) -- Rank 9 sorts after Rank 10 as text.
    book.put(3, 110)
    book.put(14, 201)
    book.put(180, 101)
    book.put(5, 300)
    book.put(6, 101, "macro")
    book.put(7, 101, "item")
    book.put(8, 101, "flyout")
    book.put(9, 101, "spell", "assistedcombat")
    book.bind(101, "Button3", 5)
    book.bind(101, "LeftButton", 0, 2)
    book.bind(1, "LeftButton", 0, 3)
    local count = #s.messages

    eq(T.ranksActive, false)
    eq(next(T.rankEvents.events), nil)
    book.changed()
    s.fire("LEARNED_SPELL_IN_SKILL_LINE", 110, 2, false)
    book.advance(5)
    eq(book.scans, 0)
    eq(book.at(1), 101)

    E.OpenModule(T)
    local window = g.EkoSystemOptions
    local row = window.rows.EkoTools[4]
    eq(window.rows.EkoTools[3].section.label.text, T.L.automation)
    eq(row.section, nil)
    eq(row.value, false)
    E.Widgets.ApplyFont(nil, 20)
    eq(row.title:GetUnboundedStringWidth() <= row.title:GetWidth(), true)
    for _, text in ipairs({ T.L.ranks, T.L.rankKeywords }) do
        window.search:SetText(text)
        eq(window.results[1].result.key, "spellRanks")
    end
    window.search.handlers.OnEnterPressed(window.search)
    eq(row.focus:IsVisible(), true)
    row.handlers.OnEnter(row)
    eq(window.hint.text, T.L.ranksHint)
    eq(window.hint:GetStringHeight() <= window.hint:GetHeight(), true)

    -- Turning it on moves everything at once and reports it in one line.
    row.toggle.handlers.OnClick(row.toggle)
    eq(T.ranksActive, true)
    eq(T.active, false)
    eq(T.servicesActive, false)
    eq(T.breathActive, false)
    book.advance(0)
    for _, slot in ipairs({ 1, 2, 3, 180 }) do eq(book.at(slot), 110) end
    eq(book.at(14), 202)
    eq(book.at(5), 300)
    for slot = 6, 9 do eq(book.at(slot), 101) end
    eq(#book.placed, 4)
    eq(book.saves, 1)
    eq(#book.profile, 3)
    eq(book.profile[1].actionID, 110)
    eq(book.profile[1].button, "Button3")
    eq(book.profile[1].modifiers, 5)
    eq(book.profile[2].actionID, 101)
    eq(book.profile[2].type, 2)
    eq(book.profile[3].actionID, 1)
    eq(#s.messages, count+1)
    local moved = T.L.ranksMoved:format("Frostbolt (" .. rank(10) .. "), Demon Armor (" .. rank(2) .. ")")
    eq(s.messages[count+1]:sub(-#moved), moved)
    eq(s.messages[count+1]:find(T.name, 1, true) ~= nil, true)
    eq(book.cursor, nil)

    -- A second scan finds nothing to do and stays quiet.
    book.changed()
    eq(book.scans, 2)
    eq(#book.placed, 4)
    eq(book.saves, 1)
    eq(#s.messages, count+1)
    eq(#book.requests, 0)
    eq(book.pending(), 0)

    s.click(E.L.character)
    row.toggle.handlers.OnClick(row.toggle)
    eq(T.ranksActive, false)
    eq(next(T.rankEvents.events), nil)
    eq(book.at(1), 110) -- Buttons already moved stay.
    eq(row.path:IsVisible(), true)
    book.put(1, 101)
    book.changed()
    eq(book.at(1), 101)
    row.reset.handlers.OnClick(row.reset)
    eq(T.ranksActive, true)
    E.Undo()
    eq(T.ranksActive, false)
    eq(book.pending(), 0)
    E.Undo()
    E.Edit(T, "character", "spellRanks", nil)
    eq(T.ranksActive, true)
    book.advance(0)
    eq(book.at(1), 110)
    eq(T:Hint(), T.L.credit)
    s.loaded.AutoSpellRanks = true
    eq(T:Hint(), T.L.ranksConflict:format("AutoSpellRanks", T.L.ranks))
    g.SlashCmdList.EKOSYSTEM("reset all")
    eq(T.ranksActive, false)
    eq(T:Hint(), T.L.credit)
    E.Undo()
    eq(T.ranksActive, true)
    T:Disable()
    eq(book.pending(), 0)
    eq(next(T.rankEvents.events), nil)
    eq(#s.errors, 0)
    eq(#E.Diagnostics.List(), 0)
end
