return function(newClient, eq, forever)
    local s = newClient()
    local g = s.env
    local global = g.geterrorhandler
    g.seterrorhandler = function() error("must leave other addons alone") end
    local E = s.load(true)
    local D = E.Diagnostics
    s.fire("PLAYER_LOGIN")
    eq(g.geterrorhandler, global)
    eq(E.db.errors, nil)
    eq(D.Debug(), false)
    local function capture(i)
        D.Capture("EkoSystem", "settings", "OnClick",
            "Interface\\AddOns\\EkoSystem\\EkoUI\\Settings.lua:" .. i ..
            ": attempt to index local 'Iris-Haven' (a nil value)\n |Ksecret|k Chat PRIVATE")
    end
    local start = s.now
    capture(1)
    local r = D.List()[1]
    eq(r.stack, "EkoUI/Settings.lua:1")
    eq(r.count, 1)
    eq(r.first, start)
    eq(r.last, start)
    eq(r.version, g.C_AddOns.GetAddOnMetadata("EkoSystem", "Version"))
    eq(r.client, forever and "Forever" or "Retail")
    eq(r.build, forever and "1.60.1.test" or "12.1.7.test")
    eq(r.locale, "enUS")
    eq(r.trail, nil)
    eq(r.message, "attempt to index (nil)")
    g.date = function(_, t) if t == start then return "2026-12-17 13:15:00" end end
    eq(D.Report(r):find("2026-12-17 13:15:00", 1, true) ~= nil, true)
    for i = 2, 50 do capture(i) end
    s.now = start+2
    capture(1)
    eq(D.List()[1], r)
    eq(r.first, start)
    eq(r.last, start+2)
    eq(r.count, 2)
    capture(51)
    eq(#D.List(), 50)
    eq(D.List()[2], r)
    eq(D.List()[50].stack, "EkoUI/Settings.lua:3")
    eq(#s.messages, 1)
    eq(#s.sent, 0)
    eq(s.messages[1]:find("/eko errors", 1, true) ~= nil, true)

    local secret = setmetatable({}, { __tostring = function() error("secret read") end })
    g.issecretvalue = function(value) return value == secret end
    g.debugstack = function() return secret end
    D.Capture("EkoSystem", "private", "OnShow", secret, secret)
    eq(D.List()[1].message, "restricted")
    eq(D.List()[1].stack, "")
    s.fire("ADDON_ACTION_BLOCKED", secret, secret)
    s.fire("ADDON_ACTION_BLOCKED", "OtherAddon", "SortBags()")
    eq(D.List()[1].event, "OnShow")
    s.fire("ADDON_ACTION_FORBIDDEN", "EkoSystem", "C_ChatInfo.SendAddonMessage(PRIVATE)")
    eq(D.List()[1].feature, "SendAddonMessage")
    eq(D.List()[1].message, "blocked")
    eq(#s.messages, 1)
    g.SlashCmdList.EKOSYSTEM(" DEBUG ")
    eq(D.Debug(), true)
    for i = 1, 12 do
        local ok, a, b, c = D.Call("EkoSystem", "action"..i, "Click", function(...) return ... end, 3, nil, 7)
        eq(ok, true)
        eq(a, 3)
        eq(b, nil)
        eq(c, 7)
    end
    local stack = { "C:/Users/Iris/WTF/Account/PRIVATE.lua:12", "OtherAddon/Private.lua:20" }
    for i = 1, 19 do
        stack[#stack+1] = '[string "@Interface/AddOns/EkoTools/Flights.lua"]:' .. i .. ": in function 'Iris'"
    end
    g.debugstack = function() return table.concat(stack, "\n") end
    local result = D.Call("EkoSystem", "test", "OnHide", function() error("PRIVATE") end)
    eq(result, false)
    local entry = D.List()[1]
    eq(entry.trail:match("^([^\n]+)"), "EkoSystem/action4/Click")
    eq(entry.trail:match("([^\n]+)$"), "EkoSystem/test/OnHide")
    eq(entry.stack:match("([^\n]+)$"), "EkoTools/Flights.lua:16")
    eq(entry.message, "LuaError")
    -- Saved records never gain account data, control codes or arbitrary fields on reload.
    E.db.errors[2].message = "|cffff0000PRIVATE"
    E.db.errors[2].stack = "Iris-Haven PRIVATE"
    E.db.errors[2].trail = "PRIVATE\naccount=123"
    E.db.errors[2].locals = "PRIVATE"
    E.db.errors[3] = 123
    local other = newClient()
    other.env.EkoUIDB = E.db
    local parent = other.load(true)
    other.fire("PLAYER_LOGIN")
    local saved = parent.Diagnostics
    eq(saved.Debug(), true)
    eq(#saved.List(), 49)
    eq(saved.List()[1].trail, entry.trail)
    eq(saved.List()[1].stack, entry.stack)
    for _, record in ipairs(saved.List()) do
        local report = saved.Report(record)
        for _, private in ipairs({ "PRIVATE", "Iris", "Haven", "|", "OtherAddon" }) do
            eq(report:find(private, 1, true), nil)
        end
        eq(record.locals, nil)
    end
    eq(#other.messages, 0)
    local command = other.env.SlashCmdList.EKOSYSTEM
    other.combat = true
    command("errors clear")
    command("debug")
    eq(saved.Debug(), true)
    eq(#saved.List(), 49)
    other.combat = false
    command("errors clear")
    eq(#saved.List(), 0)
    eq(saved.Debug(), true)
    parent.Undo()
    eq(#saved.List(), 49)
    command("reset all")
    eq(#saved.List(), 0)
    eq(saved.Debug(), false)
    parent.Undo()
    eq(#saved.List(), 49)
    eq(saved.Debug(), true)
    command("errors clear")
    saved.Capture("EkoSystem", "test", "OnHide", "PRIVATE", entry.stack)
    saved.Capture("EkoSystem", "more", "OnClick", "bad argument")
    parent.Undo()
    eq(#saved.List(), 50)
    eq(saved.List()[1].feature, "more")
    eq(saved.List()[2].count, 2)
    eq(#other.errors, 0)
    eq(#s.errors, 0)
end
