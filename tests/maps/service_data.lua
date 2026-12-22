local setup = dofile("tests/maps/map.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local map, _, canvas = setup(s)
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    if not forever then
        eq(M.services, nil)
        eq(M.servicePoints, nil)
        return
    end
    local L, hidden = M.L, {}
    local side, class, names = "Alliance", "HUNTER", 0
    g.issecretvalue = function(value) return value == hidden end
    g.Enum.UIMapType = { Continent = 2, Zone = 3 }
    g.C_Map.GetMapInfo = function(id) return { name = "Map", mapType = (id == 1414 or id == 1415) and 2 or 3 } end
    g.C_Map.GetAreaInfo = function(id) return "Area " .. id end
    g.UnitFactionGroup = function() return side end
    g.UnitClass = function() return "Class", class end
    g.C_TradeSkillUI = { GetTradeSkillDisplayName = function(line)
        names = names+1
        return "Skill " .. line
    end }

    -- Validate every record against its format, range, side and type.
    local total, maps, sides = 0, {}, { A = 0, H = 0, B = 0 }
    for _, kind in ipairs(M.serviceKinds) do
        eq(type(M.services[kind]), "table")
        eq(type(L[kind]), "string")
        local count = 0
        for id, records in pairs(M.services[kind]) do
            eq(M.id(id) and id ~= 1414 and id ~= 1415 and id ~= 1459, true)
            maps[id] = true
            local size, seen = 0, {}
            for owner, sub, x, y in records:gmatch("(%u)(%l?)(%d%d%d%d)(%d%d%d%d)") do
                local record = owner .. sub .. x .. y
                size, count = size+#record, count+1
                sides[owner] = sides[owner]+1
                eq(seen[record], nil)
                seen[record] = true
                x, y = tonumber(x), tonumber(y)
                assert(x > 0 and y > 0, record)
                local types = M.serviceTypes[kind]
                eq(sub ~= "", types ~= nil)
                eq(not types or types[sub] ~= nil, true)
            end
            eq(size, #records)
        end
        eq(count > 0, true)
        total = total+count
    end
    eq(total > 1500 and total < 2500, true)
    eq(sides.A > 300 and sides.H > 300 and sides.B > 300, true)
    for _, id in ipairs({ 1411, 1412, 1420, 1426, 1429, 1438, 1453, 1454, 1455, 1456, 1457, 1458, 2482, 2521, 2548 }) do eq(maps[id], true) end
    -- Dun Morogh is area 1, which the source stores as an array.
    eq(M.services.innkeeper[1426]:find("^A47%d%d52%d%d$") ~= nil, true)

    s.fire("PLAYER_LOGIN")
    map.id = 1455
    map:Show()
    eq(names, 0)
    eq(M.view, nil)
    local function set(value) for _, key in ipairs(M.serviceKinds) do E.Edit(M, "account", key, value) end end
    set(true)
    local v = M.view

    -- All categories at once, on every map, for both sides and each class.
    local most = 0
    local function inspect(shift)
        local placed, moved = {}, 0
        for i, frame in ipairs(v.pool) do
            local p = frame.position
            if p then
                eq(frame.kind, p.kind)
                eq(math.max(math.abs(frame.shiftX), math.abs(frame.shiftY)) <= 36, true)
                if frame.shiftX ~= 0 or frame.shiftY ~= 0 then moved = moved+1 end
                placed[i] = p
            end
        end
        if shift then eq(moved > 0, true) end
        return placed
    end
    for _, faction in ipairs({ "Alliance", "Horde" }) do
        side = faction
        for token in pairs({ HUNTER = true, WARLOCK = true, DRUID = true }) do
            class = token
            for id in pairs(maps) do
                map.id = id
                map:OnMapChanged()
                most = math.max(most, #v.travel)
                inspect()
            end
        end
    end
    eq(most < M.serviceLimit, true)
    eq(#v.pool <= most, true)

    -- Zooming only moves markers. It never decodes or asks for names again.
    side, class, map.id = "Alliance", "HUNTER", 1455
    map:OnMapChanged()
    local before, list = names, v.travel
    inspect(true)
    canvas:SetScale(4)
    map:OnCanvasScaleChanged()
    eq(names, before)
    eq(v.travel, list)
    inspect()
    canvas:SetScale(1)
    map:OnCanvasScaleChanged()

    local function count(kind, text)
        local n = 0
        for _, p in ipairs(v.travel) do
            if (not kind or p.kind == kind) and (not text or p.name:find(text, 1, true)) then n = n+1 end
        end
        return n
    end
    eq(count("classtrainer", L.petTrainer) > 0, true)
    eq(count("classtrainer", L.demonTrainer), 0)
    eq(count("professiontrainer", E.Widgets.GlyphText("professiontrainer") .. " · Skill 164 · ") > 0, true)
    eq(count("station", E.Widgets.GlyphText("station") .. " · " .. L.anvil .. " · ") > 0, true)
    eq(count("station", L.forge) > 0, true)
    -- Without a name of its own, a marker still says what it is.
    for _, kind in ipairs({ "innkeeper", "banker", "repair" }) do
        eq(count(kind) > 0, true)
        eq(count(kind, E.Widgets.GlyphText(kind) .. " · " .. L[kind] .. " · "), count(kind))
    end
    local hunters = count("classtrainer")
    class = "WARLOCK"
    M.refreshTravel()
    eq(count("classtrainer", L.demonTrainer) > 0, true)
    eq(count("classtrainer", L.petTrainer), 0)

    -- An enemy city offers only what both sides can use.
    side = "Horde"
    M.refreshTravel()
    eq(count("innkeeper"), 0)
    eq(count("banker"), 0)
    eq(count("mailbox"), 0)
    eq(#v.travel < #list/4, true)
    side = "Alliance"

    -- Restricted or missing facts hide what depends on them, without errors.
    class = hidden
    M.refreshTravel()
    eq(count("classtrainer"), 0)
    eq(count("innkeeper"), 1)
    class, side = "HUNTER", hidden
    M.refreshTravel()
    eq(count("innkeeper"), 0)
    side = "Alliance"
    g.C_TradeSkillUI.GetTradeSkillDisplayName = function() return hidden end
    M.refreshTravel()
    eq(count("classtrainer"), hunters)
    eq(count("professiontrainer", E.Widgets.GlyphText("professiontrainer") .. " · " .. L.professiontrainer .. " · "),
        count("professiontrainer"))
    eq(count("professiontrainer") > 0, true)
    g.C_TradeSkillUI = nil
    M.refreshTravel()
    eq(count("professiontrainer") > 0, true)
    M.serviceLimit = 7
    M.refreshTravel()
    eq(#v.travel, 7)
    M.serviceLimit = 240
    map.id = 1415
    map:OnMapChanged()
    eq(#v.travel, 0)

    -- Travel markers and books keep their places, and win where they touch.
    set(false)
    map.id = 1455
    for _, key in ipairs({ "flight", "crossing", "book", "dungeon" }) do E.Edit(M, "account", key, true) end
    local fixed = {}
    for i, frame in ipairs(v.pool) do if frame.position then fixed[i] = { frame.kind, frame.shiftX, frame.shiftY } end end
    eq(#fixed > 1, true)
    set(true)
    for i, old in ipairs(fixed) do
        eq(v.pool[i].kind, old[1])
        eq(v.pool[i].shiftX, old[2])
        eq(v.pool[i].shiftY, old[3])
        eq(v.pool[i]:GetFrameLevel(), map.flightLevel)
    end
    local flight, near = v.pool[1]
    for _, frame in ipairs(v.pool) do
        if frame.position and frame.position.service then near = frame break end
    end
    near.position.x, near.position.y = flight.position.x, flight.position.y
    near.shiftX, near.shiftY = 0, 0
    map.x, map.y = flight.position.x, flight.position.y
    v.root.handlers.OnUpdate(v.root, 0.2)
    eq(v.info.label.text, flight.position.name)
    eq(#E.Diagnostics.List(), 0)
    M:Disable()
    eq(next(M.events.events), nil)
    eq(near:IsVisible(), false)
end
