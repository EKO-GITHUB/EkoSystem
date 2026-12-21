local fixture = dofile("tests/social/client.lua")
return function(newClient, eq, forever)
    local s = newClient()
    local x, g = fixture(s), s.env
    local recipient = forever and "Aldric Dawn" or "Aldric-Dawn"
    -- Upgrading a saved On keeps the preview. Character Off still wins.
    g.EkoUIDB = { values = {
        account = { account = { EkoSocial = { buffs = true, gifts = "automatic", levels = "unknown" } } },
        character = { ["Player-1"] = { EkoSocial = { gifts = false } } },
    } }
    local E, S = x.load()
    eq(S.gifts.active, false)
    eq(S.levels.active, false)
    x.buff()
    eq(S.pending.source, S.buffs)
    E.Edit(S, "account", "mode", "automatic")
    eq(S.pending, nil)
    eq(next(x.timers), nil)
    s.clickButton(g.EkoSocialPrompt.send)
    x.buff()
    eq(#x.messages, 0)
    eq(#x.emotes, 0)
    x.advance(600)
    x.units.target = "Player-3"
    x.buff()
    eq(x.emotes[1][1], "THANK")
    eq(x.emotes[1][2], recipient)
    eq(g.EkoSocialPrompt:IsVisible(), false)
    eq(x.units.target, "Player-3")
    eq(next(x.timers), nil)
    E.Edit(S, "character", "gifts", nil)
    E.Edit(S, "account", "levels", true)
    x.level = 21
    s.fire("UNIT_LEVEL", "target")
    eq(#x.emotes, 1)
    x.advance(15)
    x.level = 22
    s.fire("UNIT_LEVEL", "target")
    eq(x.emotes[2][1], "CONGRATULATE")
    eq(x.emotes[2][2], "Thalion")
    x.advance(15)
    local function gift()
        x.money = 10
        s.fire("TRADE_SHOW")
        s.fire("TRADE_ACCEPT_UPDATE", 1, 0)
        s.fire("TRADE_CLOSED")
    end
    local function complete() s.fire("UI_INFO_MESSAGE", 0, g.ERR_TRADE_COMPLETE) end
    gift()
    complete()
    eq(#x.emotes, 2) -- Per-player cooldown is shared across sources.
    x.advance(600)
    E.Edit(S, "account", "mode", "ask")
    gift()
    E.Edit(S, "account", "mode", "automatic")
    complete()
    eq(#x.emotes, 2)
    eq(next(x.timers), nil)
    gift()
    E.Refresh()
    complete()
    eq(x.emotes[3][1], "THANK")
    eq(x.emotes[3][2], recipient)

    x.advance(600)
    E.Edit(S, "account", "resurrection", true)
    E.Edit(S, "account", "mode", "ask")
    local function accept()
        x.dead = true
        s.fire("RESURRECT_REQUEST", x.inviter)
        g.AcceptResurrect()
        x.dead = false
    end
    accept()
    E.Edit(S, "account", "mode", "automatic")
    s.fire("PLAYER_ALIVE")
    eq(#x.emotes, 3)
    accept()
    s.fire("PLAYER_ALIVE")
    eq(x.emotes[4][1], "THANK")
    eq(x.emotes[4][2], x.inviter) -- A named solo request with no unit.
    eq(#x.messages, 0)
    eq(S.pending, nil)
    eq(next(x.timers), nil)
    eq(#E.Diagnostics.List(), 0)
    eq(#s.errors, 0)

    -- The same recipient can be identified by GUID or just by full name.
    -- A preview also starts the cooldown, even if it is dismissed.
    for _, first in ipairs({ "buffs", "resurrection" }) do
        s = newClient()
        x, g = fixture(s), s.env
        x.inviter = recipient
        E, S = x.load("buffs")
        E.Edit(S, "account", "resurrection", true)
        E.Edit(S, "account", "mode", "automatic")
        if first == "buffs" then x.buff() else accept() s.fire("PLAYER_ALIVE") end
        x.advance(20)
        if first == "buffs" then accept() s.fire("PLAYER_ALIVE") else x.buff() end
        eq(#x.emotes, 1)
        E.Edit(S, "account", "mode", "ask")
        accept()
        s.fire("PLAYER_ALIVE")
        eq(S.pending, nil)
        x.advance(580)
        accept()
        s.fire("PLAYER_ALIVE")
        s.clickButton(g.EkoSocialPrompt.close)
        E.Edit(S, "account", "mode", "automatic")
        x.advance(20)
        x.buff()
        eq(#x.emotes, 1)
        if not forever then
            x.caster = "Player-3"
            g.UnitNameFromGUID = function() return "Aldric", "Dusk" end
            x.buff()
            eq(x.emotes[2][2], "Aldric-Dusk")
        end
    end

    -- If the shared mode is unavailable, no source may fall back to another mode.
    s = newClient()
    x, g = fixture(s), s.env
    local perform = g.C_ChatInfo.PerformEmote
    g.C_ChatInfo.PerformEmote = nil
    E, S = x.load("gifts")
    E.Edit(S, "account", "buffs", true)
    eq(S.gifts.active, true)
    eq(S.buffs.active, true)
    E.Edit(S, "account", "mode", "automatic")
    eq(S.buffs.active, false)
    eq(S.gifts.active, false)
    eq(S:Hint(), S.L.buffs .. "   /   " .. E.L.unavailable)
    x.buff()
    g.C_ChatInfo.PerformEmote, g.C_ChatInfo.SendChatMessage = perform, nil
    E.Edit(S, "account", "mode", "ask")
    eq(S.gifts.active, false)
    eq(S.buffs.active, false)
    E.Edit(S, "account", "mode", "automatic")
    eq(S.gifts.active, true)
    eq(S.buffs.active, true)
    for _, group in ipairs(x.groups) do
        group[x.caster] = true
        x.buff()
        group[x.caster] = nil
    end
    for _, field in ipairs({ "combat", "chatLocked" }) do
        s[field] = true
        x.buff()
        s[field] = false
    end
    x.dead = true
    x.buff()
    x.dead, x.canSend = false, false
    x.buff()
    x.canSend, x.secret = true, "Dawn"
    x.buff()
    x.secret = nil
    eq(#x.emotes, 0)
    x.buff()
    eq(#x.emotes, 1)
    eq(g.EkoSocialPrompt, nil)
    eq(#x.messages, 0)
    eq(#E.Diagnostics.List(), 0)

    for _, event in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "error" }) do
        s = newClient()
        x, g = fixture(s), s.env
        E, S = x.load("buffs")
        E.Edit(S, "account", "mode", "automatic")
        local attempts = 0
        g.C_ChatInfo.PerformEmote = function(token, target)
            attempts = attempts + 1
            if attempts > 1 then return end
            x.buff() -- Reentrant events cannot repeat the request.
            if event == "error" then error(target) end
            s.fire(event, "EkoSocial", "C_ChatInfo.PerformEmote(" .. token .. ", " .. target .. ")")
            return true
        end
        x.buff()
        eq(S.blocked, true)
        eq(S.buffs.active, false)
        x.advance(600)
        E.Refresh()
        x.buff()
        eq(attempts, 1)
        eq(#x.messages, 0)
        eq(g.EkoSocialPrompt, nil)
        local record = E.Diagnostics.List()[1]
        if event ~= "error" then eq(record.feature, "PerformEmote") end
        eq(E.Diagnostics.Report(record):find("Aldric", 1, true), nil)
        eq(#s.errors, 0)
    end
end
