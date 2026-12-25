local spellbook = dofile("tests/tools/spellbook.lua")
local fixtures = { dofile("tests/tools/gossip.lua"), dofile("tests/tools/diving.lua"), dofile("tests/tools/flights.lua") }

return function(newClient, eq)
    -- Frostbolt up to Rank 3 and one button on Rank 1, the previous highest.
    local function client(prepare, idle)
        local s = newClient()
        local book = spellbook(s)
        for n = 1, 3 do book.learn(100+n, "Frostbolt", "Rank " .. n) end
        book.put(1, 101)
        if prepare then prepare(s.env, book, s) end
        local E, T = book.load()
        if not idle then
            E.Edit(T, "account", "spellRanks", true)
            book.before(101, 102)
            book.advance(0)
        end
        return s, book, E, T
    end
    local function listens(T, event) return T.rankEvents.events[event] == true end
    local s, book, E, T = client()
    local g = s.env
    eq(book.at(1), 103)
    local count = #s.messages

    -- Two unrelated Rank 1 spells share a name on Forever. Neither replaces the other.
    book.learn(401, "Seal", "Rank 1")
    book.learn(402, "Seal", "Rank 1")
    book.put(20, 401)
    book.put(21, 402)
    book.changed()
    eq(book.at(20), 401)
    eq(book.at(21), 402)
    book.learn(403, "Seal", "Rank 2")
    book.learn(404, "Seal", "Rank 2")
    for _, unknown in ipairs({ false, 402 }) do
        book.byName.Seal = unknown or nil
        book.before(401, 402)
        book.changed()
        eq(book.at(20), 401)
        eq(book.saved("buttons"):find("403,404", 1, true) ~= nil, true)
    end
    eq(#s.messages, count)
    book.byName.Seal = 404
    book.before(401, 402)
    book.changed()
    eq(book.at(20), 404)
    eq(book.at(21), 404)
    eq(#s.messages, count+1)

    -- Only active, known player spells count. A rank needs a printed number.
    for i, fields in ipairs({ { isPassive = true }, { isOffSpec = true }, { itemType = 0 }, { itemType = 2 },
        { itemType = 3 }, { itemType = 4 } }) do
        book.learn(500+i, "Frostbolt", "Rank " .. 10+i, fields)
    end
    book.learn(510, "Frostbolt", "Passive")
    book.define(511, "Frostbolt")
    book.put(22, 510)
    book.put(23, 511)
    book.put(24, 999)
    T.UpgradeRanks()
    eq(book.at(1), 103)
    eq(book.at(22), 510)
    eq(book.at(23), 511)
    eq(book.at(24), 999)
    eq(#book.requests, 0)

    -- Gamepad storage ends at the first invalid slot, or at the limit.
    book.put(181, 101)
    book.put(208, 101)
    book.put(209, 101)
    book.before(101)
    book.changed()
    eq(book.at(181), 101)
    book.gamepad = 28
    book.before(101)
    book.changed()
    eq(book.at(181), 103)
    eq(book.at(208), 103)
    eq(book.at(209), 101)
    book.gamepad = math.huge
    book.before(101)
    book.changed()
    eq(book.at(209), 103)

    -- A refused slot is skipped and does not hold back the check. So is one
    -- that changes during the pickup.
    count = #s.messages
    book.put(30, 101)
    book.locked = 30
    book.before(101)
    book.changed()
    eq(book.at(30), 101)
    eq(book.saved("buttons"):find("101", 1, true), nil)
    eq(book.cursor, nil)
    eq(#s.messages, count)
    book.locked = nil
    local pickup, placed = g.C_Spell.PickupSpell, #book.placed
    for _, other in ipairs({ function() end, function() book.hold("spell", 1, 0, 102, 102) end }) do
        g.C_Spell.PickupSpell = other
        book.before(101)
        book.changed()
        eq(#book.placed, placed)
        eq(book.cursor, nil)
    end
    g.C_Spell.PickupSpell = pickup
    book.onPickup = function() book.put(30, 7, "macro") end
    book.before(101)
    book.changed()
    eq(book.at(30), 7)
    eq(book.cursor, nil)
    book.onPickup = nil
    eq(#s.messages, count)

    -- One scan per burst, a second after its last event.
    local scans = book.scans
    for _ = 1, 5 do
        s.fire("SPELLS_CHANGED")
        s.fire("LEARNED_SPELL_IN_SKILL_LINE", 103, 2, false)
        book.advance(0.5)
    end
    eq(book.scans, scans)
    eq(book.pending(), 1)
    book.advance(0.5)
    eq(book.scans, scans+1)
    s.fire("SPELLS_CHANGED")
    s.fire("PLAYER_LEAVING_WORLD")
    eq(book.pending(), 0)
    s.fire("PLAYER_ENTERING_WORLD", false, true)
    book.advance(1)
    eq(book.scans, scans+2)

    -- Wait for the end of combat, including combat that starts mid-scan.
    book.put(1, 101)
    book.put(2, 102)
    book.before(101, 102)
    s.combat = true
    book.changed()
    eq(book.at(1), 101)
    eq(book.pending(), 0)
    eq(listens(T, "PLAYER_REGEN_ENABLED"), true)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(listens(T, "PLAYER_REGEN_ENABLED"), false)
    s.combat = true
    book.advance(1)
    eq(book.at(1), 101)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    count = #s.messages
    book.bind(101, "Button4")
    book.onPlace = function() s.combat = true end
    book.advance(1)
    eq(book.at(1), 103)
    eq(book.at(2), 102)
    eq(book.saves, 0)
    for _, half in ipairs({ "buttons", "clicks" }) do eq(book.saved(half), "101,102") end
    eq(#s.messages, count+1)
    book.onPlace, s.combat = nil, false
    s.fire("PLAYER_REGEN_ENABLED")
    book.advance(1)
    eq(book.at(2), 103)
    eq(book.profile[1].actionID, 103)
    eq(#s.messages, count+2)
    eq(listens(T, "PLAYER_REGEN_ENABLED"), false)
    for _, half in ipairs({ "buttons", "clicks" }) do eq(book.saved(half):find("10[12]"), nil) end

    -- Never touch what the player carries, and never poll for it.
    book.put(1, 101)
    book.before(101)
    book.hold("item", 6948, "item:6948")
    book.changed()
    eq(book.at(1), 101)
    eq(book.cursor[2], 6948)
    eq(book.pending(), 0)
    book.hold("spell", 1, 0, 102, 102)
    eq(book.pending(), 0)
    eq(listens(T, "CURSOR_CHANGED"), true)
    book.hold()
    eq(listens(T, "CURSOR_CHANGED"), false)
    book.advance(1)
    eq(book.at(1), 103)
    eq(book.pending(), 0) -- Our own pickups never start another scan.

    -- Wait for a rank that has not loaded instead of settling for a lower one.
    book.learn(104, "Frostbolt", "Rank 4")
    book.spells[104].loaded = false
    book.learn(600, "Alone", "Rank 1")
    book.spells[600].loaded = false
    book.put(1, 102)
    book.put(40, 600)
    book.before(102)
    book.changed()
    book.changed()
    eq(book.at(1), 102)
    eq(table.concat(book.requests, ","), "104")
    s.fire("SPELL_TEXT_UPDATE", 600)
    eq(book.pending(), 0)
    book.spells[104].loaded = true
    s.fire("SPELL_TEXT_UPDATE", 104)
    book.advance(1)
    eq(book.at(1), 104)
    eq(listens(T, "SPELL_TEXT_UPDATE"), false)

    -- A spell without any text never counts as loaded here. One answer settles it.
    book.learn(610, "Frostbolt")
    book.spells[610].loaded = false
    book.put(1, 101)
    book.before(101)
    book.changed()
    eq(book.at(1), 101)
    scans = book.scans
    for _ = 1, 3 do
        s.fire("SPELL_TEXT_UPDATE", 610)
        book.advance(1)
    end
    eq(book.scans, scans+1)
    eq(book.at(1), 104)
    eq(#book.requests, 2)
    eq(listens(T, "SPELL_TEXT_UPDATE"), false)

    -- Leave the profile alone while the Click Casting window is open.
    book.profile = {}
    book.bind(101, "LeftButton", 3)
    g.ClickBindingFrame = g.CreateFrame("Frame", nil, g.UIParent)
    book.put(1, 101)
    book.before(101)
    book.changed()
    eq(book.at(1), 104)
    eq(book.profile[1].actionID, 101)
    eq(book.saved("buttons"):find("101", 1, true), nil)
    eq(book.saved("clicks"), "101")
    -- The next check after closing it catches up with the bindings alone.
    g.ClickBindingFrame:Hide()
    book.put(1, 101)
    count = #s.messages
    book.changed()
    eq(book.at(1), 101)
    eq(book.profile[1].actionID, 104)
    eq(book.saved("clicks"), book.saved("buttons"))
    eq(#s.messages, count+1)
    book.profile[1].actionID = 101
    book.before(101)
    book.ignoreSave = true
    book.changed()
    eq(book.at(1), 104)
    eq(#s.messages, count+2) -- Report only what the client kept.
    book.before(101)
    book.changed()
    eq(#s.messages, count+2)
    book.ignoreSave = nil

    -- Skip anything restricted without comparing it.
    book.secret = {}
    book.put(50, book.secret)
    book.put(51, 101, book.secret)
    book.put(52, 101, "spell", book.secret)
    book.define(700, book.secret, "Rank 1")
    book.put(53, 700)
    book.define(701, "Frostbolt", book.secret)
    book.put(54, 701)
    for _, key in ipairs({ "itemType", "spellID", "actionID", "name", "subName", "isPassive", "isOffSpec" }) do
        book.learn(800, "Frostbolt", "Rank 50")
        book.items[#book.items] = { spellID = 800, [key] = book.secret }
        if key == "spellID" then book.spells[book.secret] = book.spells[800] end
        T.UpgradeRanks()
        table.remove(book.items)
    end
    local saves = book.saves
    for _, key in ipairs({ "type", "actionID", "button", "modifiers" }) do
        book.profile = {}
        book.bind(101, "LeftButton")
        book.bind(101, "RightButton")
        book.profile[2][key] = book.secret
        T.UpgradeRanks()
        book.before(101)
        book.changed()
        eq(book.saved("clicks"), "101") -- An unreadable profile is not a complete check.
    end
    eq(book.saves, saves)
    eq(book.profile[1].actionID, 101)
    for slot = 52, 54 do eq(book.at(slot) == 104, false) end
    book.profile = {}
    book.put(1, 101)
    book.before(101)
    book.hold(book.secret)
    book.changed()
    eq(book.at(1), 101)
    book.hold()
    s.fire("SPELL_TEXT_UPDATE", book.secret)
    s.fire("ADDON_ACTION_BLOCKED", book.secret, "PlaceAction()")
    book.advance(1)
    eq(book.at(1), 104)
    eq(T.ranksActive, true)
    book.secret = nil
    eq(#E.Diagnostics.List(), 0)
    eq(T:Hint(), T.L.credit)

    -- Turning it off while anything is pending leaves nothing behind.
    -- Settings stay locked until combat ends.
    for _, wait in ipairs({ function() s.combat = true book.changed() s.combat = false end,
        function() s.fire("SPELLS_CHANGED") end, function() book.hold("money", 5) book.changed() end }) do
        book.put(1, 101)
        book.before(101)
        wait()
        E.Edit(T, "account", "spellRanks", false)
        eq(E.db.spellRanks["Player-1"], nil)
        eq(next(T.rankEvents.events), nil)
        eq(book.pending(), 0)
        s.fire("PLAYER_REGEN_ENABLED")
        book.hold()
        book.advance(2)
        eq(book.at(1), 101)
        E.Edit(T, "account", "spellRanks", true)
        book.advance(0)
        eq(book.at(1), 101) -- It starts afresh.
        eq(book.saved("buttons"):find("101", 1, true), nil)
    end

    -- A failed operation stops its own half. Everything else keeps running.
    local function together(prepare)
        local other, record, core, tools = client(function(env, record, state)
            for _, fixture in ipairs(fixtures) do
                local timer, secret = env.C_Timer.NewTimer, env.issecretvalue
                fixture(state)
                env.C_Timer.NewTimer, env.issecretvalue = timer, secret
            end
            record.put(2, 102)
            record.bind(101, "LeftButton")
            prepare(env, record, state)
        end, true)
        for _, key in ipairs({ "flightPaths", "npcServices", "breath", "spellRanks" }) do core.Edit(tools, "account", key, true) end
        record.before(101, 102)
        record.advance(0)
        eq(tools.active, true)
        eq(tools.servicesActive, true)
        eq(tools.breathActive, true)
        return other, record, core, tools
    end
    local unavailable = T.L.ranks .. "   /   " .. E.L.unavailable
    for _, signal in ipairs({ "error", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
        for _, action in ipairs({ "PickupSpell", "PlaceAction", "SetProfileByInfo", "UNKNOWN", "unnamed" }) do
            local calls = 0
            local function deny(state)
                calls = calls+1
                if signal == "error" then error("denied") end
                state.fire(signal, "EkoTools", action ~= "unnamed" and action .. "()" or nil)
            end
            local clicks = action == "SetProfileByInfo"
            local other, record, core, tools = together(function(env, _, state)
                if action == "PickupSpell" then env.C_Spell.PickupSpell = function() deny(state) end
                elseif clicks then env.C_ClickBindings.SetProfileByInfo = function() deny(state) end
                else env.PlaceAction = function() deny(state) end end
            end)
            eq(record.at(1), clicks and 103 or 101)
            eq(record.at(2), clicks and 103 or 102)
            eq(record.profile[1].actionID, clicks and 101 or 103)
            eq(record.cursor, nil)
            eq(tools.ranksActive, true)
            eq(tools:Hint(), unavailable)
            eq(#core.Diagnostics.List(), 1)
            eq(core.Diagnostics.List()[1].feature, signal == "error" and "spellRanks"
                or (action == "UNKNOWN" or action == "unnamed") and "action" or action)
            -- The failed half keeps its ranks for the next session.
            eq(record.saved(clicks and "clicks" or "buttons"), "101,102")
            eq(record.saved(clicks and "buttons" or "clicks"), "103")
            record.put(1, 101)
            record.before(101)
            core.Refresh()
            record.changed()
            eq(record.at(1), clicks and 103 or 101)
            eq(calls, 1)
            eq(#other.errors, 0)
        end
    end

    -- With both halves gone, or after an internal error, nothing keeps listening.
    local _, both, _, tools = together(function(env)
        env.PlaceAction = function() error("denied") end
        env.C_ClickBindings.SetProfileByInfo = env.PlaceAction
    end)
    eq(tools.ranksActive, false)
    eq(next(tools.rankEvents.events), nil)
    eq(tools:Hint(), unavailable)
    eq(both.pending(), 0)
    eq(both.saved("buttons"), "101,102")
    eq(both.saved("clicks"), "101,102")
    local broken, record, core, module = client(nil, true)
    module.L.ranksMoved = nil
    core.Edit(module, "account", "spellRanks", true)
    core.Edit(module, "account", "breath", false)
    record.before(101, 102)
    record.advance(0)
    eq(module.ranksActive, false)
    eq(module.failed, nil)
    eq(next(module.rankEvents.events), nil)
    eq(module:Hint(), unavailable)
    core.Refresh()
    eq(module.ranksActive, false)
    core.Edit(module, "account", "spellRanks", false)
    eq(module:Hint(), module.L.credit)
    eq(#broken.errors, 0)

    -- Another utility's blocked action, or another addon's, leaves the ranks alone.
    local mixed, _, _, suite = together(function() end)
    mixed.fire("ADDON_ACTION_BLOCKED", "OtherAddon", "PlaceAction()")
    mixed.fire("ADDON_ACTION_BLOCKED", "EkoTools", "TakeTaxiNode()")
    eq(suite.active, false)
    eq(suite.ranksActive, true)
    eq(suite.ranksStopped, nil)

    for _, path in ipairs({ "GetActionInfo", "PlaceAction", "GetCursorInfo", "ClearCursor", "C_SpellBook", "C_Spell" }) do
        local _, missing, _, inactive = client(function(env) env[path] = nil end)
        eq(inactive.ranksActive, false)
        eq(inactive:Hint(), unavailable)
        eq(missing.at(1), 101)
        eq(missing.pending(), 0)
    end
    local _, _, _, deaf = client(function(env)
        env.C_EventUtils = { IsEventValid = function(event) return event ~= "SPELLS_CHANGED" end }
    end)
    eq(deaf.ranksActive, false)
    eq(next(deaf.rankEvents.events), nil)
    -- These only add slots, bindings or faster loading.
    for _, path in ipairs({ "C_GamepadUI", "C_ClickBindings" }) do
        local _, partial = client(function(env) env[path] = nil end)
        eq(partial.at(1), 103)
    end
    local _, slow, _, waits = client(function(env, state)
        state.spells[103].loaded = false
        env.C_Spell.RequestLoadSpellData, env.C_Spell.IsSpellDataCached = nil, nil
    end)
    eq(slow.at(1), 101)
    slow.spells[103].loaded = true
    slow.changed()
    eq(slow.at(1), 103)
    eq(listens(waits, "SPELL_TEXT_UPDATE"), false)
end
