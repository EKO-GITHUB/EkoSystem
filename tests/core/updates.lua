return function(newClient, eq)
    local function login(version, db, prepare)
        local s = newClient()
        s.guild = true
        s.env.EkoUIDB = db
        s.env.C_AddOns.GetAddOnMetadata = function() return version end
        if prepare then prepare(s) end
        local E = s.load(true)
        s.fire("PLAYER_LOGIN")
        E.Toggle()
        return s, E, s.env.EkoSystemOptions
    end

    local s, E, f = login("0.1.9")
    eq(s.prefix, "EkoSystemVer1")
    eq(f.updateToggle.value, true)
    eq(E.db.shareVersions, true)
    eq(s.sent[1][2], "?0.1.9")
    eq(s.sent[1][3], "GUILD")
    local legacy, saved, settings = login("0.1.9", { version = 1 })
    eq(#legacy.sent, 1)
    settings.updateToggle.handlers.OnClick(settings.updateToggle)
    eq(saved.db.shareVersions, false)
    local quiet, _, disabled = login("0.1.9", saved.db)
    eq(disabled.updateToggle.value, false)
    eq(quiet.prefix, nil)
    quiet.fire("PLAYER_GUILD_UPDATE")
    eq(#quiet.sent, 0)
    disabled.updateToggle.handlers.OnClick(disabled.updateToggle)
    eq(#quiet.sent, 1)
    s.fire("PLAYER_GUILD_UPDATE")
    s.fire("PLAYER_ENTERING_WORLD")
    eq(#s.sent, 1)
    s.party = true
    s.fire("GROUP_ROSTER_UPDATE")
    eq(s.sent[2][3], "PARTY")
    s.raid = true
    s.fire("GROUP_ROSTER_UPDATE")
    s.fire("GROUP_ROSTER_UPDATE")
    eq(#s.sent, 3)
    eq(s.sent[3][3], "RAID")

    local function hear(text, channel, key)
        s.fire("CHAT_MSG_ADDON", key or s.prefix, text, channel or "GUILD", "Other-Realm")
    end
    s.env.issecretvalue = function(value) return value == "9.0.0" end
    for _, bad in ipairs({ "0.1.8", "0.1.9", "0.1.9-beta.100", "9.0.0", "0.1.10-rc.2",
        "0.1.10|Tfile|t", "1.0", "1.1.0\n", "10000000.2.3", {}, "1.0.0-beta.3 junk" }) do hear(bad) end
    hear("2.0.0", "WHISPER")
    hear("2.0.0", "PARTY")
    hear("2.0.0", "GUILD", "Other")
    s.chatLocked = true
    hear("2.0.0")
    s.chatLocked = false
    eq(E.db.newerVersion, nil)
    eq(#s.messages, 0)

    local other = login("0.1.10-beta.2", { shareVersions = true })
    other.fire("CHAT_MSG_ADDON", unpack(s.sent[1]))
    other.fire("CHAT_MSG_ADDON", unpack(s.sent[1]))
    other.tick()
    eq(#other.sent, 2)
    eq(other.sent[2][2], "0.1.10-beta.2")
    s.fire("CHAT_MSG_ADDON", unpack(other.sent[2]))
    eq(E.db.newerVersion, "0.1.10-beta.2")
    eq(#s.messages, 1)
    eq(s.messages[1]:find(E.L.updateAvailable:format("0.1.10-beta.2"), 1, true) ~= nil, true)
    eq(f.updateIcon:IsVisible(), true)
    eq(f.updateIcon.point[2], f.title)
    eq(f.updateIcon.point[3], "RIGHT")
    E.Widgets.ApplyFont(nil, 20)
    eq(f.title:GetWidth(), math.ceil(f.title:GetUnboundedStringWidth()))
    eq(f.client.point[2] > 56+f.title:GetWidth()+30, true)
    hear("0.1.10-alpha.9")
    eq(E.db.newerVersion, "0.1.10-beta.2")
    hear("0.1.10-beta.10", "RAID")
    eq(E.db.newerVersion, "0.1.10-beta.10")
    hear("?0.1.10")
    hear("0.1.10")
    eq(E.db.newerVersion, "0.1.10")
    eq(#s.messages, 1)
    f.updateIcon.handlers.OnEnter(f.updateIcon)
    eq(s.env.GameTooltip.text, E.L.updateAvailable:format("0.1.10"))
    hear("?0.1.8")
    f.updateToggle.handlers.OnClick(f.updateToggle)
    s.tick()
    eq(#s.sent, 3)
    eq(f.updateIcon:IsVisible(), false)
    eq(s.env.GameTooltip:IsShown(), false)
    hear("7.0.0")
    eq(E.db.newerVersion, nil)
    E.Undo()
    eq(E.db.newerVersion, "0.1.10")
    eq(f.updateIcon:IsVisible(), true)
    hear("?0.1.7")
    hear("0.1.9")
    s.tick()
    eq(#s.sent, 3)
    s.combat = true
    s.now = s.now + 86400
    hear("?1.0.0")
    eq(#s.messages, 1)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(#s.messages, 2)

    local reload, _, panel = login("0.1.9", E.db, function(client) client.now = s.now end)
    eq(#reload.messages, 0)
    eq(panel.updateIcon:IsVisible(), true)
    local tomorrow = login("0.1.9", E.db, function(client) client.now = s.now+86400 end)
    eq(#tomorrow.messages, 1)
    local updated, _, clean = login("1.0.0", E.db)
    eq(#updated.messages, 0)
    eq(clean.updateIcon:IsShown(), false)
    eq(E.db.newerVersion, nil)

    for _, reason in ipairs({ "trial", "veteran", "chatLocked", "combat" }) do
        local restricted = login("1.0.0", { shareVersions = true }, function(client) client[reason] = true end)
        eq(#restricted.sent, 0)
    end
    for _, reason in ipairs({ "missing", "registration", "throw", "lockdown", "blocked" }) do
        local client, core = login("1.0.0", { shareVersions = true }, function(c)
            if reason == "missing" then c.env.C_ChatInfo = nil end
            if reason == "registration" then c.registration = 3 end
            if reason == "throw" then c.env.C_ChatInfo.SendAddonMessage = function() error("blocked") end end
            if reason == "lockdown" then c.sendResult = 11 end
        end)
        if reason == "blocked" then client.fire("ADDON_ACTION_BLOCKED", "EkoSystem", "C_ChatInfo.SendAddonMessage()") end
        client.party = true
        client.fire("GROUP_ROSTER_UPDATE")
        eq(#client.sent, (reason == "blocked" or reason == "lockdown") and 1 or 0)
        eq(core.mapButton:IsVisible(), true)
    end
end
