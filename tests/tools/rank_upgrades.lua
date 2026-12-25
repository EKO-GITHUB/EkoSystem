local spellbook = dofile("tests/tools/spellbook.lua")
-- Upgrade all now moves every lower rank once, even an intended one.

return function(newClient, eq)
    -- Frostbolt up to Rank 3, with lower ranks on two buttons and a binding.
    local function client(prepare)
        local s = newClient()
        local book = spellbook(s)
        for n = 1, 3 do book.learn(100+n, "Frostbolt", "Rank " .. n) end
        book.put(1, 101)
        book.put(2, 102)
        book.bind(101, "LeftButton")
        if prepare then prepare(s.env, book, s) end
        local E, T = book.load(true)
        return s, book, E, T
    end
    local function said(s, text, count)
        eq(#s.messages, count)
        eq(s.messages[count]:sub(-#text), text)
    end
    local function low(book)
        book.put(1, 101)
        book.put(2, 102)
        book.profile[1].actionID = 101
    end
    local function bars(book, first, second, bound)
        eq(book.at(1), first)
        eq(book.at(2), second)
        eq(book.profile[1].actionID, bound)
    end

    local s, book, E, T = client()
    bars(book, 101, 102, 101)
    T.UpgradeRanks()
    bars(book, 103, 103, 103)
    said(s, T.L.ranksMoved:format("Frostbolt (Rank 3)"), 1)
    -- Once. Later checks leave the same ranks alone.
    low(book)
    book.changed()
    bars(book, 101, 102, 101)
    eq(#s.messages, 1)
    T.UpgradeRanks()
    T.UpgradeRanks()
    said(s, T.L.ranksNone, 3)
    book.changed()
    eq(#s.messages, 3)

    -- It needs the switch and a known character.
    low(book)
    E.Edit(T, "account", "spellRanks", false)
    T.UpgradeRanks()
    said(s, E.L.unavailable, 4)
    E.Edit(T, "account", "spellRanks", true)
    book.advance(0)
    local guid = E.context.keys.character
    E.context.keys.character = nil
    T.UpgradeRanks()
    said(s, E.L.unavailable, 5)
    E.context.keys.character = guid
    book.changed()
    bars(book, 101, 102, 101)
    -- It also works before the first check, which it replaces.
    E.Edit(T, "account", "spellRanks", false)
    E.Edit(T, "account", "spellRanks", true)
    T.UpgradeRanks()
    bars(book, 103, 103, 103)
    eq(book.pending(), 0)
    eq(book.saved("buttons"), "103")
    eq(#s.messages, 6)

    -- It finishes after combat or once the cursor is free, with one report.
    low(book)
    s.combat = true
    T.UpgradeRanks()
    bars(book, 101, 102, 101)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    book.advance(1)
    bars(book, 103, 103, 103)
    eq(#s.messages, 7)
    low(book)
    book.hold("item", 6948)
    T.UpgradeRanks()
    bars(book, 101, 102, 101)
    book.hold()
    book.advance(1)
    bars(book, 103, 103, 103)
    eq(#s.messages, 8)
    low(book)
    book.onPlace = function() s.combat = true end
    T.UpgradeRanks()
    bars(book, 103, 102, 101)
    book.onPlace, s.combat = nil, false
    s.fire("PLAYER_REGEN_ENABLED")
    book.advance(1)
    bars(book, 103, 103, 103)
    eq(#s.messages, 10)
    -- Something moved before combat, so an empty rest needs no line.
    low(book)
    book.onPlace = function() s.combat = true end
    T.UpgradeRanks()
    bars(book, 103, 102, 101)
    book.put(2, 103)
    book.profile[1].actionID = 103
    book.onPlace, s.combat = nil, false
    s.fire("PLAYER_REGEN_ENABLED")
    book.advance(1)
    eq(#s.messages, 11)
    s.combat = true
    T.UpgradeRanks()
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    book.advance(1)
    said(s, T.L.ranksNone, 12)

    -- A loading screen or switching it off drops a request that still waits.
    for _, drop in ipairs({ function()
        s.combat = false
        s.fire("PLAYER_LEAVING_WORLD")
        s.fire("PLAYER_ENTERING_WORLD", false, false)
    end, function()
        s.combat = false
        E.Edit(T, "account", "spellRanks", false)
        E.Edit(T, "account", "spellRanks", true)
    end }) do
        low(book)
        s.combat = true
        T.UpgradeRanks()
        drop()
        book.advance(1)
        s.fire("PLAYER_REGEN_ENABLED")
        book.advance(1)
        bars(book, 101, 102, 101)
        eq(#s.messages, 12)
    end

    -- It waits for the text of a spell it found, and for nothing else.
    book.learn(104, "Frostbolt", "Rank 4")
    book.spells[104].loaded = false
    for n = 1, 2 do book.learn(500+n, "Pyroblast", "Rank " .. n) end
    book.put(20, 501)
    T.UpgradeRanks()
    bars(book, 101, 102, 101)
    eq(book.at(20), 502)
    said(s, T.L.ranksMoved:format("Pyroblast (Rank 2)"), 13)
    book.put(20, 501)
    book.changed()
    eq(book.at(20), 501)
    book.spells[104].loaded = true
    s.fire("SPELL_TEXT_UPDATE", 104)
    book.advance(1)
    bars(book, 104, 104, 104)
    eq(book.at(20), 501)
    said(s, T.L.ranksMoved:format("Frostbolt (Rank 4)"), 14)
    low(book)
    book.changed()
    bars(book, 101, 102, 101)
    book.put(20, 502)
    book.profile[1].actionID, book.slots[1], book.slots[2] = 104, nil, nil
    book.learn(601, "Unused", "Rank 1")
    book.learn(602, "Unused", "Rank 2")
    book.spells[602].loaded = false
    T.UpgradeRanks()
    said(s, T.L.ranksNone, 15)

    -- An open Click Casting window or a failed half cannot finish. Neither
    -- leaves the request behind.
    s, book, E, T = client()
    local g = s.env
    g.ClickBindingFrame = g.CreateFrame("Frame", nil, g.UIParent)
    T.UpgradeRanks()
    bars(book, 103, 103, 101)
    eq(#s.messages, 1)
    T.UpgradeRanks()
    said(s, E.L.unavailable, 2)
    g.ClickBindingFrame:Hide()
    book.changed()
    bars(book, 103, 103, 101)
    T.UpgradeRanks()
    bars(book, 103, 103, 103)
    s, book, E, T = client(function(env) env.PlaceAction = function() error("denied") end end)
    T.UpgradeRanks()
    bars(book, 101, 102, 103)
    eq(book.saved("buttons"), "103")
    eq(T.ranksStopped, true)
    book.profile[1].actionID = 101
    book.changed()
    bars(book, 101, 102, 101)
    -- Even a failure on the very last slot leaves the check incomplete.
    s, book, E, T = client(function(env, other)
        env.PlaceAction = function() error("denied") end
        other.slots = {}
        other.put(180, 103)
    end)
    book.learn(104, "Frostbolt", "Rank 4")
    book.changed()
    eq(book.saved("buttons"), "103")
    eq(book.saved("clicks"), "104")
    s, book, E, T = client(function(env)
        env.PlaceAction = function() error("denied") end
        env.C_ClickBindings.SetProfileByInfo = env.PlaceAction
    end)
    T.UpgradeRanks()
    eq(T.ranksActive, false)
    said(s, E.L.unavailable, #s.messages)
    -- Without click bindings the buttons are all there is.
    s, book, E, T = client(function(env) env.C_ClickBindings = nil end)
    T.UpgradeRanks()
    eq(book.at(1), 103)
    T.UpgradeRanks()
    said(s, T.L.ranksNone, 2)
    eq(#s.errors, 0)
end
