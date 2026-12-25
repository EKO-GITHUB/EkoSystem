local spellbook = dofile("tests/tools/spellbook.lua")
-- A learned rank replaces the previous highest one. Everything else stays.

return function(newClient, eq)
    -- Frostbolt up to Rank 6. Ranks 1 and 6 are on the bars and bound to clicks.
    local function client(prepare)
        local s = newClient()
        local book = spellbook(s)
        for n = 1, 6 do book.learn(100+n, "Frostbolt", "Rank " .. n) end
        book.put(1, 101)
        book.put(2, 106)
        book.put(120, 106)
        book.bind(101, "LeftButton")
        book.bind(106, "RightButton")
        if prepare then prepare(s.env, book, s) end
        local E, T = book.load(true)
        return s, book, E, T
    end
    local function learn(book, ...)
        for _, n in ipairs({ ... }) do book.learn(100+n, "Frostbolt", "Rank " .. n) end
    end
    local function bars(book, ...)
        for i, slot in ipairs({ 1, 2, 120 }) do eq(book.at(slot), (select(i, ...))) end
        eq(book.profile[1].actionID, (select(4, ...)))
        eq(book.profile[2].actionID, (select(5, ...)))
    end
    local function both(book, ids, guid)
        eq(book.saved("buttons", guid), ids)
        eq(book.saved("clicks", guid), ids)
    end

    -- Turning it on records the highest rank, moves nothing and says nothing.
    local s, book, E, T = client()
    bars(book, 101, 106, 106, 101, 106)
    both(book, "106")
    eq(#book.placed, 0)
    eq(book.saves, 0)
    eq(#s.messages, 0)
    learn(book, 7)
    book.changed()
    bars(book, 101, 107, 107, 101, 107)
    both(book, "107")
    eq(#s.messages, 1)

    -- Ranks put back on purpose survive every later check and session.
    book.put(2, 103)
    book.put(120, 106)
    book.profile[2].actionID = 106
    book.put(3, 107)
    book.changed()
    E.Refresh()
    book.advance(1)
    s.fire("PLAYER_LEAVING_WORLD")
    s.fire("PLAYER_ENTERING_WORLD", false, false)
    book.advance(1)
    book.learn(300, "Shoot")
    book.changed()
    bars(book, 101, 103, 106, 101, 106)
    eq(#s.messages, 1)
    s, book, E, T = book.reload(newClient)
    book.advance(0)
    book.changed()
    bars(book, 101, 103, 106, 101, 106)
    both(book, "107,300")
    eq(#s.messages, 0)

    -- One trainer visit goes straight to the newest rank, in one line.
    for n = 8, 10 do
        learn(book, n)
        s.fire("LEARNED_SPELL_IN_SKILL_LINE", 100+n, 2, false)
        book.advance(0.5)
    end
    book.changed()
    bars(book, 101, 103, 106, 101, 106)
    eq(book.at(3), 110)
    eq(#book.placed, 1)
    eq(#s.messages, 1)

    -- A rank learned right before a logout or in combat still counts later.
    learn(book, 11)
    s, book, E, T = book.reload(newClient)
    eq(book.at(3), 110)
    s.combat = true
    book.advance(0)
    eq(book.at(3), 110)
    both(book, "110,300")
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    book.advance(1)
    eq(book.at(3), 111)
    learn(book, 12)
    book.hold("item", 6948)
    book.changed()
    eq(book.at(3), 111)
    book.hold()
    book.advance(1)
    eq(book.at(3), 112)
    bars(book, 101, 103, 106, 101, 106)

    -- Combat in the middle of the bars keeps the rest for afterwards.
    s, book, E, T = client()
    learn(book, 7)
    book.onPlace = function() s.combat = true end
    book.changed()
    bars(book, 101, 107, 106, 101, 106)
    both(book, "106")
    book.onPlace, s.combat = nil, false
    s, book, E, T = book.reload(newClient)
    book.advance(0)
    bars(book, 101, 107, 107, 101, 107)
    both(book, "107")

    -- 0.48 saved the switch without any ranks. Each half starts on its own.
    s, book, E, T = client()
    learn(book, 7)
    E.db.spellRanks = nil
    s, book, E, T = book.reload(newClient)
    book.advance(0)
    bars(book, 101, 106, 106, 101, 106)
    both(book, "107")
    eq(#s.messages, 0)
    learn(book, 8)
    E.db.spellRanks["Player-1"].clicks = nil
    book.put(2, 107)
    book.profile[2].actionID = 107
    book.changed()
    bars(book, 101, 108, 106, 101, 107)
    both(book, "108")

    -- An empty or short spellbook at login forgets nothing. The ranks it does
    -- list are not the highest ones.
    s, book, E, T = client()
    book.put(1, 103)
    local items = book.items
    book.items = {}
    s, book, E, T = book.reload(newClient)
    book.advance(0)
    both(book, "106")
    book.items = { items[1], items[2], items[3] }
    book.changed()
    book.items = items
    book.changed()
    bars(book, 103, 106, 106, 101, 106)
    both(book, "106")
    learn(book, 7)
    book.changed()
    bars(book, 103, 107, 107, 101, 107)
    eq(#s.messages, 1)

    -- Another specialization can hide a spell, or put an override in its place.
    s, book, E, T = client()
    book.learn(501, "Pyroblast", "Rank 1")
    book.learn(502, "Pyroblast", "Rank 2")
    book.put(20, 501)
    book.put(21, 502)
    book.changed()
    book.forget(501, 502, 106)
    book.learn(906, "Frostbolt", "Rank 6", { actionID = 106 })
    book.changed()
    both(book, "106,502,906")
    book.put(2, 906)
    learn(book, 7)
    book.changed()
    bars(book, 101, 107, 107, 101, 107)
    both(book, "107,502")
    for n = 1, 3 do book.learn(500+n, "Pyroblast", "Rank " .. n) end
    book.changed()
    eq(book.at(20), 501)
    eq(book.at(21), 503)
    both(book, "107,503")
    -- A single override needs no text, and its base spell counts as well.
    s, book, E, T = client(function(_, other)
        other.forget(101, 102, 103, 104, 105, 106)
        other.learn(906, "Frostbolt", "Rank 6", { actionID = 106 })
        other.spells[906].loaded, other.spells[106].loaded = false, false
    end)
    both(book, "106,906")
    eq(#book.requests, 0)
    book.spells[906].loaded, book.spells[106].loaded = true, true
    learn(book, 7)
    book.changed()
    bars(book, 101, 107, 107, 101, 107)
    -- Never count a base spell that is itself a lower rank.
    learn(book, 1)
    book.forget(107)
    book.learn(107, "Frostbolt", "Rank 7", { actionID = 101 })
    book.changed()
    both(book, "107")

    -- IDs outlast a change of language, and names whose text is still loading.
    s, book, E, T = client()
    for n = 1, 6 do book.define(100+n, "Frostblitz", "Rang " .. n) end
    book.define(107, "Frostblitz", "Rang 7", false)
    book.items[7] = { spellID = 107 }
    s, book, E, T = book.reload(newClient)
    book.advance(0)
    bars(book, 101, 106, 106, 101, 106)
    both(book, "106")
    book.spells[107].loaded = true
    s.fire("SPELL_TEXT_UPDATE", 107)
    book.advance(1)
    bars(book, 101, 107, 107, 101, 107)
    both(book, "107")

    -- Every character has its own ranks.
    s, book, E, T = client()
    s, book, E, T = book.reload(newClient, function(env, other)
        env.UnitGUID = function() return "Player-2" end
        other.forget(104, 105, 106)
        other.put(2, 103)
        other.put(120, 102)
        other.profile = {}
        other.bind(101, "LeftButton")
        other.bind(103, "RightButton")
    end)
    book.advance(0)
    both(book, "103", "Player-2")
    learn(book, 4)
    book.changed()
    bars(book, 101, 104, 102, 101, 104)
    both(book, "104", "Player-2")
    both(book, "106")
    E.Edit(T, "character", "spellRanks", false)
    eq(E.db.spellRanks["Player-2"], nil)
    both(book, "106")

    -- Off forgets this character, however it is reached. On starts afresh.
    s, book, E, T = client()
    local function current() return E.db.spellRanks["Player-1"] end
    E.Edit(T, "account", "spellRanks", false)
    eq(current(), nil)
    learn(book, 7)
    E.Undo()
    eq(T.ranksActive, true)
    book.advance(0)
    bars(book, 101, 106, 106, 101, 106)
    both(book, "107")
    E.Edit(T, "character", "spellRanks", true)
    E.Edit(T, "account", "spellRanks", false)
    both(book, "107")
    E.Edit(T, "character", "spellRanks", nil)
    eq(current(), nil)
    E.Edit(T, "account", "spellRanks", true)
    book.advance(0)
    both(book, "107")
    E.Edit(T, "character", "spellRanks", false)
    eq(current(), nil)
    s, book, E, T = book.reload(newClient)
    eq(T.ranksActive, false)
    eq(book.pending(), 0)
    eq(current(), nil)

    -- Reset all clears the ranks. Undo brings them back with the settings.
    s, book, E, T = client()
    s.env.SlashCmdList.EKOSYSTEM("reset all")
    eq(E.db.spellRanks, nil)
    learn(book, 7)
    book.changed()
    E.Undo()
    both(book, "106")
    book.advance(0)
    bars(book, 101, 107, 107, 101, 107)
    both(book, "107")

    -- A disabled or failed module and a missing identity keep them.
    T:Disable()
    both(book, "107")
    E.Refresh()
    book.advance(0)
    E.Diagnostics.Fail(T)
    eq(T.ranksActive, false)
    E.Refresh()
    both(book, "107")
    s, book, E, T = client()
    E.Edit(T, "account", "spellRanks", false)
    E.Edit(T, "character", "spellRanks", true)
    book.advance(0)
    learn(book, 7)
    local guid
    s, book, E, T = book.reload(newClient, function(env, other)
        other.secret, guid = {}, env.UnitGUID
        env.UnitGUID = function() return other.secret end
    end)
    eq(T.ranksActive, false)
    both(book, "106")
    E.Edit(T, "account", "spellRanks", true)
    book.advance(0)
    book.changed()
    bars(book, 101, 106, 106, 101, 106)
    both(book, "106")
    s.env.UnitGUID = guid
    s.fire("PLAYER_ENTERING_WORLD", false, false)
    s.tick()
    book.advance(1)
    bars(book, 101, 107, 107, 101, 107)

    -- Damaged saved values count as missing.
    local halves = { "x", 7, true, { buttons = "x", clicks = 7 } }
    for _, value in ipairs({ "x", 7, true, {}, { ["Player-1"] = "x" }, { ["Player-1"] = halves[4] } }) do
        s, book, E, T = client()
        E.db.spellRanks = value
        book.changed()
        bars(book, 101, 106, 106, 101, 106)
        both(book, "106")
        eq(T.ranksActive, true)
        E.db.spellRanks = value
        E.Edit(T, "account", "spellRanks", false)
        eq(#E.Diagnostics.List(), 0)
        eq(#s.messages, 0)
    end
    s, book, E, T = client()
    local odd = { x = true, [-1] = true, [1.5] = true, [true] = true, [1e300] = 5, [106] = "x" }
    E.db.spellRanks["Player-1"] = { buttons = odd, clicks = odd }
    learn(book, 7)
    book.changed()
    bars(book, 101, 107, 107, 101, 107)
    eq(E.db.spellRanks["Player-1"].buttons.x, nil)
    eq(E.db.spellRanks["Player-1"].buttons[106], nil)
    eq(#E.Diagnostics.List(), 0)
    eq(#s.errors, 0)
end
