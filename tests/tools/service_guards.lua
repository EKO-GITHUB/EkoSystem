local gossip = dofile("tests/tools/gossip.lua")
local flights = dofile("tests/tools/flights.lua")

return function(newClient, eq)
    local s = newClient()
    local npc, g = gossip(s), s.env
    local E, T = npc.load(true)
    local api = g.C_GossipInfo
    local function skip(option, change)
        npc.open(option)
        if change then change() end
        s.tick()
        eq(#npc.requests, 0)
        npc.close()
    end
    for _, icon in ipairs({ 132049, 132051, 132052, 132053, 132054, 132055, 132056, 132059, 999 }) do
        skip(npc.option(icon))
    end
    for _, fields in ipairs({
        { icon = 132053, overrideIconID = 132060 }, { overrideIconID = 132050 },
        { flags = 1 }, { flags = 3 }, { flags = 4 }, { flags = 8 },
        { spellID = 21 }, { status = 1 }, { status = 2 }, { status = 3 }, { failureDescription = "Locked" },
        { rewards = { {} } }, { cost = 1 }, { confirmation = "Confirm" }, { coded = true },
        { orderIndex = -1 }, { orderIndex = 0.5 }, { orderIndex = "1" },
        { selectOptionWhenOnlyOption = true }, -- Already selected by Blizzard without ForceGossip.
    }) do
        local option = npc.option()
        for key, value in pairs(fields) do option[key] = value end
        skip(option)
    end
    for _, field in ipairs({ "flags", "icon", "status", "rewards", "orderIndex", "selectOptionWhenOnlyOption" }) do
        local option = npc.option()
        option[field] = nil
        skip(option)
    end
    local hidden = {}
    npc.secret = hidden
    for _, field in ipairs({ "gossipOptionID", "icon", "overrideIconID", "flags", "status", "spellID",
            "failureDescription", "orderIndex", "selectOptionWhenOnlyOption", "rewards" }) do
        local option = npc.option()
        option[field] = hidden
        skip(option)
    end
    skip(hidden)
    npc.hiddenTable = npc.option()
    skip(npc.hiddenTable)
    skip(nil, function() npc.hiddenTable = npc.options end)
    for _, field in ipairs({ "active", "available", "shift", "instance", "force", "guid", "popup" }) do
        local original = npc[field]
        npc[field] = hidden
        skip()
        npc[field] = original
    end
    for _, kind in pairs(g.Enum.AddOnRestrictionType) do
        npc.restricted = kind
        skip()
    end
    npc.restricted = nil
    for _, key in ipairs({ "GetOptions", "GetNumActiveQuests", "GetNumAvailableQuests", "ForceGossip" }) do
        local native = api[key]
        api[key] = function() error("unavailable") end
        skip()
        api[key] = nil
        skip()
        api[key] = native
    end
    for _, options in ipairs({ {}, { npc.option(), npc.option() }, { npc.option(), [3] = npc.option() }, hidden }) do
        local get = api.GetOptions
        api.GetOptions = function() return options end
        skip()
        api.GetOptions = get
    end
    -- Neither a second show nor changing from unsafe to safe permits a retry.
    for key, value in pairs({ shift = true, active = 1, available = 1, instance = true, popup = true }) do
        local old = npc[key]
        npc[key] = value
        skip(nil, function() npc[key] = old s.fire("GOSSIP_SHOW") end)
        skip(nil, function() npc[key] = value end)
        npc[key] = old
    end
    s.combat = true
    skip(nil, function() s.combat = false s.fire("PLAYER_REGEN_ENABLED") end)
    skip(nil, function() s.combat = true end)
    s.combat = false
    skip(nil, function() npc.guid = "Creature-2" end)
    skip(nil, function() npc.live = false end)
    skip(nil, function() g.GossipFrame:Hide() end)
    g.GossipFrame.forbidden = true
    skip()
    g.GossipFrame.forbidden = false
    skip(nil, function() npc.options[2] = npc.option() end)
    skip(nil, function() npc.options[1].icon = 132050 end)
    skip(nil, function() npc.options[1].orderIndex = 3 end)
    skip(nil, function() npc.options[1].gossipOptionID = 1 end)
    skip(nil, function() npc.options[1].status = 1 end)
    skip(nil, function() npc.close(true) npc.open() end)
    local get = api.GetOptions
    skip(nil, function()
        api.GetOptions = function()
            npc.close() -- Loss of context inside the final read.
            return npc.options
        end
    end)
    api.GetOptions = get
    skip(nil, function() s.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 5) end)
    for _, event in ipairs({ "GOSSIP_CONFIRM", "GOSSIP_ENTER_CODE", "GOSSIP_OPTIONS_REFRESHED", "GOSSIP_SHOW",
            "GOSSIP_CLOSED", "PLAYER_DEAD", "PLAYER_REGEN_DISABLED", "PLAYER_LEAVING_WORLD" }) do
        skip(nil, function() s.fire(event) end)
    end
    skip(nil, function()
        E.Edit(T, "character", "npcServices", false)
        E.Undo()
    end)
    skip(nil, function() api.SelectOption(77) end)
    eq(npc.manual, 77)
    npc.live = true
    api.SelectOption(99) -- An earlier GOSSIP_SHOW listener chose this page already.
    skip()
    npc.open()
    api.SelectOptionByIndex(24)
    s.tick()
    eq(#npc.requests, 1)
    eq(npc.requests[1], 24)
    npc.close()

    npc.onSelect = function()
        s.fire("GOSSIP_CONFIRM", 7, "Cost", 500)
        s.fire("GOSSIP_ENTER_CODE", 7)
        npc.open(npc.option(132050))
    end
    npc.open()
    s.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 3)
    s.tick()
    s.tick()
    eq(#npc.requests, 2)
    eq(npc.manual, 99) -- No confirmation or code submitted.
    npc.close()
    npc.onSelect = nil
    npc.open(npc.option(132060, 5))
    npc.close()
    npc.open(npc.option(132050, 7))
    s.tick()
    eq(#npc.requests, 3)
    eq(npc.requests[3], 7)
    npc.close()
    eq(#E.Diagnostics.List(), 0)

    -- Failures stop this feature for the session without stopping flight timing.
    for _, signal in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "error" }) do
        local other = newClient()
        local service = gossip(other)
        local flight = flights(other)
        local suite, module = flight.enable()
        suite.Edit(module, "account", "npcServices", true)
        other.fire("ADDON_ACTION_BLOCKED", "AnotherAddon", "SelectOptionByIndex()")
        service.onSelect = function()
            if signal == "error" then error("denied") end
            other.fire(signal, module.name, "C_GossipInfo.SelectOptionByIndex()")
        end
        service.open()
        flight.advance(0)
        service.close()
        suite.Refresh()
        service.open()
        flight.advance(0)
        eq(#service.requests, 1)
        eq(module.servicesActive, false)
        eq(module.active, true)
        eq(module:Hint(), module.L.services .. "   /   " .. suite.L.unavailable)
        eq(#suite.Diagnostics.List(), 1)
        eq(#other.errors, 0)
    end
    local missing = newClient()
    local service = gossip(missing)
    missing.env.C_GossipInfo.SelectOptionByIndex = nil
    local suite, module = service.load(true)
    eq(module.servicesActive, false)
    eq(module:Hint(), module.L.services .. "   /   " .. suite.L.unavailable)
    local unavailable = newClient()
    local inactive = gossip(unavailable)
    unavailable.env.C_EventUtils = { IsEventValid = function(event) return event ~= "GOSSIP_CLOSED" end }
    local _, disabled = inactive.load(true)
    eq(disabled.servicesActive, false)
    inactive.open()
    unavailable.tick()
    eq(#inactive.requests, 0)
    local other = newClient()
    local isolated = gossip(other)
    local flight = flights(other)
    local core, tools = flight.enable()
    core.Edit(tools, "account", "npcServices", true)
    other.fire("ADDON_ACTION_BLOCKED", tools.name, "TakeTaxiNode()")
    eq(tools.active, false)
    isolated.open()
    flight.advance(0)
    eq(#isolated.requests, 1)
end
