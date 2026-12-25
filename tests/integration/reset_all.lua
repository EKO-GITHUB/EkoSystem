return function(newClient, eq)
    -- The parent owns both databases, even when neither feature is loaded.
    local s = newClient()
    local g = s.env
    g.EkoUIDB = {
        mapX = 1, mapY = 0, mapHidden = true, shareVersions = false,
        typeface = "AddOns/Aurora.ttf", fontSize = 18,
        bagMoney = { alt = { name = "Alt", copper = 900 } },
        values = { character = { alt = { EkoBags = { junk = true }, EkoMerchants = { quick = true } } } },
    }
    g.EkoBagsDB = { version = 1, keep = { [30] = "item:30" }, sell = { [40] = "item:40" } }
    s.guild = true
    local E = s.load(true)
    s.fire("PLAYER_LOGIN")
    local P, ctx = E.Profiles, E.context
    for _, scope in ipairs(P.order) do P.set(E.db, ctx, "sample", scope, "enabled", false) end
    P.bind(E.db, ctx, "sample", "TANK")
    E.Edit({ name = "EkoBags" }, "account", "sort", false)
    local undo = E.undo
    local command = g.SlashCmdList.EKOSYSTEM
    for _, wrong in ipairs({ "reset", "reset all now", "resetall", "reset al" }) do command(wrong) end
    eq(E.undo, undo)
    eq(E.db.mapHidden, true)
    eq(g.EkoBagsDB.keep[30], "item:30")
    s.combat = true
    command("reset all")
    eq(s.messages[#s.messages]:find(E.L.locked, 1, true) ~= nil, true)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    s.tick()
    eq(E.undo, undo)
    eq(E.db.bagMoney.alt.copper, 900)
    eq(g.EkoBagsDB.keep[30], "item:30")

    E.Toggle()
    local f = g.EkoSystemOptions
    f.fontLarger.handlers.OnClick(f.fontLarger)
    f.face.handlers.OnClick(f.face)
    eq(f.sample.fontSize, 19)
    eq(f.fontMenu:IsVisible(), true)
    eq(#s.sent, 0)
    command("  ReSeT  \t ALL ")
    eq(s.messages[#s.messages]:find(E.L.resetAllDone:format(E.L.undo), 1, true) ~= nil, true)
    eq(E.db, g.EkoUIDB)
    eq(E.db.version, 1)
    eq(next(E.db.values), nil)
    eq(next(E.db.roles), nil)
    eq(E.db.bagMoney, nil)
    eq(g.EkoBagsDB, nil)
    eq(f.draft, nil)
    eq(f.fontMenu:IsVisible(), false)
    eq(f.mapToggle.label.fontPath, "mock")
    eq(f.sample.fontSize, 15)
    eq(E.mapButton:IsVisible(), true)
    eq(E.mapButton.point[4], -80)
    eq(E.mapButton.point[5], -60)
    eq(f.updateToggle.value, true)
    eq(#s.sent, 1)
    eq(f.undo:IsEnabled(), true)

    -- Loading the features later must not resurrect old profiles or migration data.
    local reload = newClient()
    reload.env.EkoUIDB, reload.env.EkoBagsDB = g.EkoUIDB, g.EkoBagsDB
    local restored, bags, merchant = reload.load()
    reload.fire("PLAYER_LOGIN")
    eq(bags.settings.sort, true)
    eq(merchant.Merchant.active, false)
    eq(restored.db.bagMoney.alt, nil)
    eq(reload.env.EkoBagsDB, nil)
    eq(restored.undo, nil)

    s.combat = true
    E.Undo()
    eq(E.db.mapHidden, nil)
    s.combat = false
    f.undo.handlers.OnClick(f.undo)
    eq(E.undo, nil)
    eq(E.db, g.EkoUIDB)
    eq(f.undo:IsEnabled(), false)
    eq(E.mapButton:IsVisible(), false)
    eq(E.mapButton.point[4], 100)
    eq(f.mapToggle.label.fontPath, "AddOns/Aurora.ttf")
    eq(f.sample.fontSize, 18)
    eq(f.updateToggle.value, false)
    s.fire("CHAT_MSG_ADDON", s.prefix, "9.0.0", "GUILD")
    eq(E.db.newerVersion, nil)
    eq(P.binding(E.db, ctx, "sample"), "TANK")
    eq(E.db.values.build[ctx.keys.build].sample.enabled, false)
    eq(E.db.values.character.alt.EkoMerchants.quick, true)
    eq(E.db.values.account.account.EkoBags.sort, false)
    eq(E.db.bagMoney.alt.copper, 900)
    eq(g.EkoBagsDB.keep[30], "item:30")
    eq(g.EkoBagsDB.sell[40], "item:40")
    eq(#s.errors, 0)
end
