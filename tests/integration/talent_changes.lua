return function(s, eq, E, B, M, ctx)
    local g, P = s.env, E.Profiles
    local window, map = g.EkoSystemOptions, E.mapButton
    E.Edit(B, "character", "count", false)
    for _, key in ipairs({ "role", "class", "spec", "slot", "build" }) do
        eq(P.set(E.db, ctx, B.name, key, "count", true), nil)
    end
    E.Bind(B, "DAMAGER")
    eq(B.settings.role, nil)
    eq(B.settings.count, false)
    s.build = "BBB"
    s.fire("PLAYER_TALENT_UPDATE")
    s.tick()
    eq(E.context.keys.slot, ctx.keys.slot)
    eq(B.settings.count, false)

    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(window.mapToggle:IsEnabled(), false)
    map.handlers.OnDragStart(map)
    eq(map.handlers.OnUpdate, nil)
    E.Edit(M, "account", "junk", true)
    eq(M.Merchant.active, false)
    s.group, s.saved = 2, 18
    s.fire("ACTIVE_TALENT_GROUP_CHANGED")
    s.tick()
    eq(B.settings.count, false)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(B.settings.count, false)
    E.Edit(B, "character", "count", nil)
    eq(B.settings.count, true)
    E.Undo()
    eq(B.settings.count, false)
    g.SlashCmdList.EKOSYSTEM()
end
