-- Reports must explain a problem to someone who no longer remembers it.
return function(newClient, eq, forever)
    local s = newClient()
    local g = s.env
    g.date = function() return "2026-12-23 06:36:30" end
    local E, B = s.load()
    s.fire("PLAYER_LOGIN")
    local D, L = E.Diagnostics, E.L
    local version = g.C_AddOns.GetAddOnMetadata("EkoSystem", "Version")
    local client = (forever and "Forever 1.60.1" or "Retail 12.1.7") .. ".test, enUS"
    local function latest() return D.List()[1] end
    local function has(text, part) eq(text:find(part, 1, true) ~= nil, true) end
    local function lacks(text, part) eq(text:find(part, 1, true), nil) end

    -- Feed Pet awaits a target and the player clicks an item in the reagent bag.
    if forever then s.reagentBag() end
    local slots = s.addBag(5, 4)
    g.ContainerFrame6:Show()
    g.ContainerFrameCombinedBags:Show()
    g.WorldMapFrame = g.CreateFrame("Frame", nil, g.UIParent)
    s.contents[5][3] = { itemID = 8952, stackCount = 5 }
    g.C_Item.GetItemInfo = function(id) if id == 8952 then return "Roasted Quail" end end
    s.mouseFocus = slots[3]
    g.SpellIsTargeting = function() return true end
    g.issecurevariable = function(button, key)
        eq(button, slots[3])
        if key == "GetBagID" then return false, "EkoBags" end
        return true
    end
    local handlers = "[Interface/AddOns/EkoSystem/EkoUI/Diagnostics.lua]:29: in function 'read'\n"
        .. "[Interface/AddOns/EkoSystem/EkoUI/Diagnostics.lua]:535: in function <Interface/AddOns/EkoSystem/EkoUI/Diagnostics.lua:510>\n"
    local click = "[Interface/AddOns/Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua]:1510: in function <...AddOns/Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua:1503>\n"
        .. "[C]: in function 'ContainerFrameItemButton_OnClick'\n"
        .. "[Interface/AddOns/Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua]:1696: in function 'OnClick'\n"
        .. "[Interface/AddOns/OtherAddon/Private.lua]:7: in function <Interface/AddOns/OtherAddon/Private.lua:1>\n"
    local used = "[C]: in function 'UseContainerItem'\n"
    local stack = handlers .. used .. click
    g.debugstack = function(level)
        eq(level, 2)
        return stack
    end
    s.fire("ADDON_ACTION_FORBIDDEN", "EkoBags", "UNKNOWN()")
    eq(D.Report(latest()), table.concat({
        "WoW blocked an action from EkoBags",
        "Function: UseContainerItem",
        "Pointing at: Roasted Quail (item 8952), reagent bag, slot 3",
        "A spell was waiting for a target",
        "Open: Bags, World map",
        "2026-12-23 06:36:30  ·  out of combat  ·  Occurrences: 1",
        "",
        "Details",
        "EkoSystem " .. version .. ", " .. client,
        "EkoBags / UseContainerItem / ADDON_ACTION_FORBIDDEN",
        "combat=false  count=1  first=2026-12-23 06:36:30  last=2026-12-23 06:36:30",
        "targeting=true  bag=5  slot=3  item=8952  open=bags,worldMap",
        "Slot taint: EkoBags (GetBagID)",
        "Blizzard_UIPanels_Game/ContainerFrame.lua:1510",
        "Blizzard_UIPanels_Game/ContainerFrame.lua:1696",
    }, "\n"))
    eq(#s.messages, 1)
    has(s.messages[1], L.blockedNotice:format("EkoBags"))
    -- Item names are looked up for display and never saved.
    for _, value in pairs(latest()) do lacks(tostring(value), "Quail") end
    g.C_Item.GetItemInfo = function() end
    has(D.Report(latest()), "Pointing at: item 8952, reagent bag, slot 3")
    g.C_Item.GetItemInfo = function() return "|cffffffffQuail|r" end
    lacks(D.Report(latest()), "|")

    -- A repeat describes the latest slot. Combat works the same way.
    s.combat, s.mouseFocus, g.SpellIsTargeting = true, slots[4], nil
    g.issecurevariable = function() return true end
    s.fire("ADDON_ACTION_FORBIDDEN", "EkoBags", "UNKNOWN()")
    s.combat = false
    eq(latest().count, 2)
    local report = D.Report(latest())
    has(report, "Pointing at: empty slot, reagent bag, slot 4")
    has(report, "in combat  ·  Occurrences: 2")
    has(report, "Slot taint: none on GetBagID, bagID, OnClick, GetID")
    lacks(report, L.reportTargeting)

    -- Name the function WoW gives. Otherwise use only the innermost C call.
    local function blocked(action, trace)
        stack = trace
        s.fire("ADDON_ACTION_BLOCKED", "EkoBags", action)
        return latest().feature
    end
    eq(blocked("C_Container.SortBags()", stack), "SortBags")
    has(D.Report(latest()), "Function: SortBags")
    eq(blocked("UNKNOWN()", handlers .. "[C]: in function 'pcall'\n[C]: in function `C_Container.PickupContainerItem'\n"), "PickupContainerItem")
    eq(blocked("TargetUnit(PRIVATE)", handlers .. "[C]: in function 'TargetUnit'\n[C]: in function 'SetScale'\n"), "action")
    for _, private in ipairs({ "TargetUnit", "SetScale", "PRIVATE" }) do lacks(D.Report(latest()), private) end
    eq(blocked("UNKNOWN()", ""), "action")
    has(D.Report(latest()), L.reportNoFunction)
    eq(blocked("UNKNOWN()", nil), "action")

    -- Blizzard and suite locations have separate room. Match on the suite's own.
    local lines = {}
    for i = 1, 9 do lines[#lines+1] = "[Interface/AddOns/Blizzard_Menu/Menu.lua]:" .. i .. ": in function 'x'" end
    for i = 1, 9 do lines[#lines+1] = "[Interface/AddOns/EkoTools/Flights.lua]:" .. i .. ": in function 'y'" end
    D.Capture("EkoTools", "test", "OnShow", "attempt to index a nil value", table.concat(lines, "\n"))
    local r = latest()
    eq(select(2, r.stack:gsub("Blizzard_Menu/Menu.lua", "")), 4)
    eq(select(2, r.stack:gsub("EkoTools/Flights.lua", "")), 6)
    lines[1] = "[Interface/AddOns/Blizzard_Menu/Menu.lua]:77: in function 'x'"
    D.Capture("EkoTools", "test", "OnShow", "attempt to index a nil value", table.concat(lines, "\n"))
    eq(latest(), r)
    eq(r.count, 2)

    -- A Lua error keeps the situation and uses the setting's own label.
    local T = s.loadAddon("EkoTools")
    s.mouseFocus, s.cursor = slots[3], "item"
    D.Capture("EkoTools", "flightPaths", "OnUpdate", "EkoTools/FlightBar.lua:42: attempt to index a nil value")
    report = D.Report(latest())
    eq(report:match("^(.-)\n\n"), table.concat({
        "EkoTools ran into a problem", "Error: attempt to index (nil)", "During: " .. T.L.paths .. " / OnUpdate",
        "Pointing at: item 8952, reagent bag, slot 3", L.reportCursor, "Open: Bags, World map",
        "2026-12-23 06:36:30  ·  out of combat  ·  Occurrences: 1" }, "\n"))
    has(report, "EkoTools / flightPaths / OnUpdate\nattempt to index (nil)\n")
    eq(latest().taint, nil)
    -- Every shipped module keeps its own source line, and reports name its setting.
    local minimaps = s.loadAddon("EkoMinimaps")
    D.Capture("EkoMinimaps", "square", "CVAR_UPDATE", "EkoMinimaps/Shape.lua:42: attempt to index a nil value")
    eq(latest().stack:match("^[^\n]+"), "EkoMinimaps/Shape.lua:42")
    has(D.Report(latest()), "During: " .. minimaps.L.square .. " / CVAR_UPDATE")

    -- Read nothing from forbidden, secret or lookalike targets, and survive
    -- missing or failing APIs. The rest of the report stays intact.
    local secret = setmetatable({}, { __index = function() error("secret read") end })
    g.issecretvalue = function(value) return rawequal(value, secret) end
    stack = used
    local function pointer(target)
        s.mouseFocus = target
        s.fire("ADDON_ACTION_FORBIDDEN", "EkoBags", "UNKNOWN()")
        local record = latest()
        eq(record.feature, "UseContainerItem")
        return record
    end
    eq(pointer(slots[3]).slot, 3)
    local forbidden = { IsForbidden = function() return true end }
    setmetatable(forbidden, { __index = function(_, key) if key ~= "GetBagID" then return end error("forbidden read") end })
    local fake = g.CreateFrame("Button")
    fake.GetBagID, fake.GetID = function() return 5 end, function() return 3 end
    for _, target in ipairs({ forbidden, secret, fake, g.ContainerFrame6, "text", 7 }) do
        r = pointer(target)
        eq(r.bag, nil) eq(r.slot, nil) eq(r.item, nil) eq(r.taint, nil)
        eq(r.open, "bags,worldMap")
    end
    eq(pointer(nil).bag, nil)
    local function with(key, value, check)
        local old = g[key]
        g[key] = value
        check(pointer(slots[3]))
        g[key] = old
    end
    local function fail() error("unavailable") end
    -- The harness falls back to real globals, so false stands in for missing.
    for _, value in ipairs({ false, fail, function() return secret end }) do
        with("GetMouseFoci", value, function(record) eq(record.bag, nil) end)
        with("SpellIsTargeting", value, function(record) eq(record.targeting, nil) eq(record.slot, 3) end)
        with("GetCursorInfo", value, function(record) eq(record.cursor, nil) eq(record.slot, 3) end)
        with("issecurevariable", value, function(record) eq(record.taint, nil) eq(record.slot, 3) end)
        with("ContainerFrameUtil_GetItemButtonAndContainer", value, function(record) eq(record.slot, nil) end)
    end
    with("C_Container", false, function(record) eq(record.item, nil) eq(record.slot, 3) end)
    with("ContainerFrameContainer", secret, function(record) eq(record.open, "bags,worldMap") end)
    with("WorldMapFrame", secret, function(record) eq(record.open, "bags") end)
    g.WorldMapFrame.forbidden = true
    eq(pointer(slots[3]).open, "bags")
    g.WorldMapFrame.forbidden = false
    for _, case in ipairs({ { "EkoSystem", "EkoSystem/GetBagID" }, { "PrivateAddon", "other/GetBagID" }, { "", "other/GetBagID" } }) do
        with("issecurevariable", function() return false, case[1] end, function(record)
            eq(record.taint, case[2])
            lacks(D.Report(record), "PrivateAddon")
        end)
    end
    has(D.Report(latest()), "Slot taint: another addon or macro (GetBagID)")

    -- Alternating operations share one line each, latest last.
    g.issecretvalue = nil
    D.ToggleDebug()
    for _ = 1, 3 do
        for _, module in ipairs({ "EkoBags", "EkoMerchants" }) do D.Call(module, "layout", "CURSOR_CHANGED", function() end) end
    end
    D.Call("EkoMaps", "events", "GLOBAL_MOUSE_DOWN", function() end)
    D.Call("EkoBags", "layout", "CURSOR_CHANGED", function() end)
    s.mouseFocus = slots[3]
    s.fire("ADDON_ACTION_FORBIDDEN", "EkoBags", "UNKNOWN()")
    r = latest()
    eq(r.trail, "EkoMerchants/layout/CURSOR_CHANGED x3\nEkoMaps/events/GLOBAL_MOUSE_DOWN\nEkoBags/layout/CURSOR_CHANGED x4")
    has(D.Report(r), "\n\n" .. L.reportActivity .. "\n" .. r.trail)

    -- Everything survives a reload. Older and edited records stay readable.
    local function copy(from, changes)
        local to = {}
        for key, value in pairs(from) do to[key] = value end
        for key, value in pairs(changes) do to[key] = value end
        return to
    end
    -- EkoMerchants was called EkoMerchant when this one was saved.
    local old = { module = "EkoBags", feature = "action", event = "ADDON_ACTION_FORBIDDEN", version = "0.37.1",
        client = "Forever", build = "1.60.1.71619", locale = "enUS", combat = false, first = 1, last = 1, count = 1,
        message = "blocked", stack = "EkoMerchant/Merchant.lua:120\nEkoMerchants/Merchant.lua:130",
        trail = "EkoBags/layout/A\nEkoMerchant/stock/B\nEkoBags/layout/A\nEkoMerchant/stock/B\nEkoMaps/events/C" }
    local tampered = copy(r, { targeting = "PRIVATE", cursor = 1, bag = 5, slot = 3, item = "PRIVATE", taint = "PRIVATE/GetBagID",
        open = "PRIVATE,worldMap,bags,PRIVATE", trail = "EkoBags/a/b xPRIVATE\nEkoBags/a/b x0\nEkoBags/a/c x2",
        stack = "Blizzard_X/PRIVATE me.lua:3\nInterface/AddOns/OtherAddon/PRIVATE.lua:3\nBlizzard_Menu/Menu.lua:5", private = "PRIVATE" })
    local bounds = copy(r, { bag = 1e9, slot = 0.5, item = -1, taint = "EkoBags/PRIVATE", open = {}, targeting = {}, trail = {} })
    g.EkoUIDB.errors = { r, old, tampered, bounds }
    local other = newClient()
    other.env.EkoUIDB = g.EkoUIDB
    local parent = other.load(true)
    other.fire("PLAYER_LOGIN")
    local saved = parent.Diagnostics
    local list = saved.List()
    eq(#list, 4)
    for key, value in pairs(r) do eq(list[1][key], value) end
    eq(list[2].trail, "EkoBags/layout/A x2\nEkoMerchant/stock/B x2\nEkoMaps/events/C")
    eq(list[2].stack, old.stack)
    report = saved.Report(list[2])
    eq(report:match("^WoW blocked an action from EkoBags\nWoW did not name a function EkoSystem knows\n[^\n]+\n\nDetails\n") ~= nil, true)
    lacks(report, "Slot taint")
    r = list[3]
    eq(r.targeting, nil) eq(r.cursor, nil) eq(r.item, nil) eq(r.taint, nil) eq(r.private, nil)
    eq(r.open, "bags,worldMap")
    eq(r.trail, "EkoBags/a/c x2")
    eq(r.stack, "Blizzard_Menu/Menu.lua:5")
    r = list[4]
    for _, key in ipairs({ "bag", "slot", "item", "taint", "open", "targeting", "trail" }) do eq(r[key], nil) end
    for _, record in ipairs(list) do lacks(saved.Report(record), "PRIVATE") end
    eq(#other.errors, 0)
    eq(#s.errors, 0)
end
