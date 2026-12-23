local setup, minimap = dofile("tests/maps/map.lua"), dofile("tests/maps/minimap.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local map = setup(s)
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local t = minimap(s, M)
    local hidden, slots, lines, parents = {}, {}, {}, {}
    local calls, broken = 0, false
    g.issecretvalue = function(value) return value == hidden end
    g.Enum.UIMapType = { Continent = 2, Zone = 3 }
    g.C_Map.GetMapInfo = function() return { mapType = 3, name = "Map" } end
    g.UnitFactionGroup = function() return "Alliance" end
    g.C_TradeSkillUI = { GetTradeSkillDisplayName = function(line) return "Skill " .. line end }
    -- Seven slots as on Forever: two primary, then the rest with gaps.
    local function getProfessions()
        calls = calls+1
        if broken then error("broken") end
        return unpack(slots, 1, 7)
    end
    local function getProfessionInfo(index)
        return "Name", 1, 75, 150, 2, 40, lines[index], 0, nil, nil, "Name"
    end
    local function getSkillLine(id)
        return parents[id] and { skillID = id, parentSkillLineID = parents[id] } or nil
    end
    g.GetProfessions, g.GetProfessionInfo = getProfessions, getProfessionInfo
    g.C_SkillInfo = { GetSkillLineInfoByID = getSkillLine }
    -- Each argument is a slot's skill line, or false for a gap.
    local function learn(...)
        slots, lines = {}, {}
        for i = 1, select("#", ...) do
            local line = select(i, ...)
            if line then slots[i], lines[i+20] = i+20, line end
        end
    end
    local function set(key, value) E.Edit(M, "account", key, value) end
    s.fire("PLAYER_LOGIN")
    if not forever then
        for _, option in ipairs(M.allOptions) do eq(option.key ~= "knownProfessions", true) end
        eq(M.L.knownProfessions ~= nil, true)
        learn(171, 164)
        set("professiontrainer", true)
        set("boat", true)
        map:Show()
        eq(M.travel.professiontrainer, nil)
        eq(M.events.events.SKILL_LINES_CHANGED, nil)
        s.fire("PLAYER_ENTERING_WORLD")
        eq(calls, 0)
        return
    end

    -- One trainer of every kind within reach of the player.
    local letters = { "a", "b", "c", "e", "g", "f", "i", "h", "l", "m", "r", "s", "t" }
    local types = M.serviceTypes.professiontrainer
    local records = {}
    for i, letter in ipairs(letters) do
        records[i] = ("B%s%04d5000"):format(letter, 5000+(i-7)*100)
    end
    M.services.professiontrainer = { [1455] = table.concat(records), [1453] = records[1] }
    M.services.weaponmaster = { [1455] = "B51005100B52005200" }
    s.zone, s.player[1455], s.player[1453] = 1455, { 0.5, 0.5 }, { 0.5, 0.5 }
    map.id = 1455

    local all = { 129, 164, 165, 171, 182, 185, 186, 197, 202, 333, 356, 393, 762 }
    local function names(list)
        local found = {}
        for _, p in ipairs(list) do
            if p.kind == "professiontrainer" then found[#found+1] = tonumber(p.name:match("Skill (%d+)")) end
        end
        table.sort(found)
        return table.concat(found, " ")
    end
    -- Compare both maps with the expected skill lines.
    local function expect(...)
        local wanted = { ... }
        table.sort(wanted)
        eq(names(M.view.travel), table.concat(wanted, " "))
        local near = 0
        local _, icons = t.icons()
        for _, icon in ipairs(icons) do if icon.kind == "professiontrainer" then near = near+1 end end
        eq(near, #wanted)
    end
    local function listening() return M.events.events.SKILL_LINES_CHANGED == true end
    local function changed(...)
        learn(...)
        s.fire("SKILL_LINES_CHANGED")
    end

    -- On by default, and without effect on its own.
    learn(171, 164)
    eq(M.knownProfessions, true)
    eq(E.Profiles.get(E.db, E.context, M.name, "account", "knownProfessions"), nil)
    set("knownProfessions", false)
    set("knownProfessions", true)
    eq(M.travel, nil)
    eq(calls, 0)
    set("weaponmaster", true)
    map:Show()
    eq(calls, 0)
    eq(listening(), false)
    learn()
    set("professiontrainer", true)
    eq(M.travel.knownProfessions, nil)
    eq(listening(), true)

    -- Fewer than two primary professions show every trainer.
    expect(unpack(all))
    for _, case in ipairs({ { 171 }, { false, 171 }, { false, false, 129, 356, 185 }, { 171, false, false, 356, 185 } }) do
        changed(unpack(case))
        expect(unpack(all))
    end
    -- Two show only the character's own. Gaps must not end the reading.
    changed(171, 164)
    expect(171, 164, 762)
    changed(182, 186, false, false, 185)
    expect(182, 186, 185, 762)
    changed(182, 186, 129, 356, 185)
    expect(182, 186, 129, 356, 185, 762)
    changed(182, 186, false, false, false, false, 356)
    expect(182, 186, 356, 762)
    for _, line in ipairs(all) do
        if line ~= 762 and line ~= 129 and line ~= 356 and line ~= 185 and line ~= 171 then
            changed(171, line)
            expect(171, line, 762)
        end
    end

    -- Every skill point sends the event. Only a new set redraws.
    changed(171, 164, 129)
    local list, icon = M.view.travel, t.at(0, 0)
    local world, mini, draws = M.refreshTravel, M.travelPoints, 0
    M.travelPoints = function(...) draws = draws+1 return mini(...) end
    for _ = 1, 5 do s.fire("SKILL_LINES_CHANGED") end
    learn(164, 171, 129)
    s.fire("SKILL_LINES_CHANGED")
    eq(draws, 0)
    eq(M.view.travel, list)
    eq(t.at(0, 0), icon)
    eq(M.refreshTravel, world)
    changed(164, 171, 129, false, 185)
    eq(draws, 2)
    expect(164, 171, 129, 185, 762)
    -- Dropping one primary profession brings every trainer back once.
    changed(164, false, 129, false, 185)
    eq(draws, 4)
    expect(unpack(all))
    changed(164, false, 129)
    changed(false, false, 129)
    eq(draws, 4)
    changed(164, 393, 129)
    eq(draws, 6)
    expect(164, 393, 129, 762)

    -- In combat the minimap follows. The world map waits for the end.
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(M.view.travel, nil)
    eq(listening(), true)
    changed(164)
    eq(select(2, t.icons())[1] ~= nil, true)
    local count = t.icons()
    eq(count, #all+2)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    expect(unpack(all))

    -- Uncertain data never hides a trainer, and recovers on the next event.
    local good = { 171, 164 }
    local function uncertain(change, restore)
        changed(unpack(good))
        expect(171, 164, 762)
        change()
        s.fire("SKILL_LINES_CHANGED")
        expect(unpack(all))
        restore()
        s.fire("SKILL_LINES_CHANGED")
        expect(171, 164, 762)
    end
    uncertain(function() g.GetProfessions = nil end, function() g.GetProfessions = getProfessions end)
    uncertain(function() g.GetProfessions = hidden end, function() g.GetProfessions = getProfessions end)
    uncertain(function() broken = true end, function() broken = false end)
    uncertain(function() g.GetProfessionInfo = nil end, function() g.GetProfessionInfo = getProfessionInfo end)
    uncertain(function() g.GetProfessionInfo = function() error("broken") end end,
        function() g.GetProfessionInfo = getProfessionInfo end)
    uncertain(function() g.GetProfessionInfo = function() end end,
        function() g.GetProfessionInfo = getProfessionInfo end)
    for _, value in ipairs({ hidden, "x", 0, -1, 1.5, {} }) do
        uncertain(function() slots[2] = value end, function() slots[2] = 22 end)
        uncertain(function() slots[5] = value end, function() slots[5] = nil end)
        uncertain(function() lines[22] = value end, function() lines[22] = 164 end)
    end
    uncertain(function() lines[22] = nil end, function() lines[22] = 164 end)

    -- A client that reports an expansion's line resolves to the profession.
    -- An unknown one filters nothing. A plain skill of its own is ignored.
    parents[2477], parents[2550], parents[633] = 164, 9999, 0
    changed(171, 2477)
    expect(171, 164, 762)
    changed(171, 2550)
    expect(unpack(all))
    changed(171, 4000)
    expect(unpack(all))
    changed(171, 164, 633)
    expect(171, 164, 762)
    parents[633] = hidden
    changed(171, 164, false, 633)
    expect(unpack(all))
    g.C_SkillInfo = nil
    changed(171, 164)
    expect(171, 164, 762)
    changed(171, 2477)
    expect(unpack(all))
    g.C_SkillInfo = { GetSkillLineInfoByID = getSkillLine }

    -- Hidden trainers leave the limit to the ones shown.
    M.serviceLimit = 5
    changed(393, 197)
    expect(393, 197, 762)
    eq(#M.view.travel, 5)
    M.serviceLimit = 240

    -- Off shows everything and stops listening. Reset and Undo agree.
    set("knownProfessions", false)
    expect(unpack(all))
    eq(listening(), false)
    local before = calls
    s.fire("SKILL_LINES_CHANGED")
    s.fire("PLAYER_ENTERING_WORLD")
    eq(calls, before)
    E.Undo()
    expect(393, 197, 762)
    eq(listening(), true)
    E.Edit(M, "character", "knownProfessions", false)
    expect(unpack(all))
    E.Edit(M, "character", "knownProfessions", nil)
    expect(393, 197, 762)
    set("professiontrainer", false)
    eq(listening(), false)
    before = calls
    s.fire("SKILL_LINES_CHANGED")
    eq(calls, before)
    eq(M.knownProfessions, true)
    set("professiontrainer", true)
    expect(393, 197, 762)

    -- Either map keeps the listener. Without both there is nothing to update.
    map:Hide()
    eq(listening(), true)
    set("minimapIcons", false)
    eq(listening(), false)
    map:Show()
    eq(listening(), true)
    map:Hide()
    set("minimapIcons", true)
    s.zone = 23
    s.fire("ZONE_CHANGED_NEW_AREA")
    eq(listening(), false)
    s.zone = 1455
    s.fire("ZONE_CHANGED_NEW_AREA")
    eq(listening(), true)
    map:Show()
    M:Disable()
    eq(next(M.events.events), nil)
    eq(#E.Diagnostics.List(), 0)

    -- After login the professions can arrive late, with or without an event.
    for _, event in ipairs({ "SKILL_LINES_CHANGED", "PLAYER_ENTERING_WORLD" }) do
        learn()
        E.Refresh()
        expect(unpack(all))
        learn(171, 164, false, 356)
        s.fire(event)
        expect(171, 164, 356, 762)
        -- The slots can also be known before their details are.
        lines = {}
        E.Refresh()
        expect(unpack(all))
        learn(171, 164)
        s.fire(event)
        expect(171, 164, 762)
        M:Disable()
        eq(next(M.events.events), nil)
    end
    eq(#E.Diagnostics.List(), 0)
end
