local install = dofile("tests/minimaps/client.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local x = install(s, forever)
    local E, M = x.load()
    local g = s.env
    local cluster, map = g.MinimapCluster, g.Minimap
    local extra = forever and x.dial or x.expansion
    local key = forever and "dial" or "expansion"
    local function alpha(value)
        for _, frame in ipairs(x.header) do eq(frame:GetAlpha(), value) end
    end
    alpha(1)
    eq(cluster.handlers.OnEnter, nil)
    eq(#s.timers, 0)

    x.header[1].alpha = 0.7
    E.Edit(M, "account", "header", true)
    alpha(0)
    eq(extra:GetAlpha(), 1)
    eq(x.mail:GetAlpha(), 1)
    eq(#s.timers, 0) -- No checks while the pointer is elsewhere.
    -- Hooking a frame without mouse input would switch that input on.
    eq(cluster.Tracking.handlers.OnEnter, nil)

    -- Every control reveals the group the moment the pointer reaches it.
    s.combat = true
    for _, frame in ipairs({ map, cluster, cluster.Tracking.Button, x.header[1], g.GameTimeFrame, g.AddonCompartmentFrame }) do
        x.enter(frame)
        eq(x.header[1]:GetAlpha(), 0.7)
        eq(x.header[2]:GetAlpha(), 1)
        s.tick()
        eq(x.header[2]:GetAlpha(), 1)
        x.over[frame] = nil
        s.tick()
        alpha(0)
        eq(#s.timers, 0)
    end
    s.combat = false
    -- An open menu keeps its button on screen.
    x.enter(map)
    x.over[map], x.trackingMenu = nil, true
    s.tick()
    eq(x.header[2]:GetAlpha(), 1)
    x.trackingMenu = nil
    s.tick()
    alpha(0)
    -- So does Blizzard's own hover state, which a gamepad also sets.
    x.header[1].IsOver = function() return x.focus == true end
    x.focus = true
    x.header[1].handlers.OnEnter(x.header[1])
    s.tick()
    eq(x.header[2]:GetAlpha(), 1)
    x.focus = nil
    s.tick()
    alpha(0)

    -- The clock loads on demand and comes back for its alarm.
    local clock = x.loadClock()
    eq(clock:GetAlpha(), 0)
    g.TimeManager_FireAlarm()
    s.tick()
    eq(clock:GetAlpha(), 1)
    eq(x.header[1]:GetAlpha(), 0)
    g.TimeManager_TurnOffAlarm()
    s.tick()
    alpha(0)
    x.invites = 1
    s.fire("CALENDAR_UPDATE_PENDING_INVITES")
    eq(g.GameTimeFrame:GetAlpha(), 1)
    x.invites = 0
    s.fire("CALENDAR_UPDATE_PENDING_INVITES")
    eq(g.GameTimeFrame:GetAlpha(), 0)

    -- The addon menu stays while it holds the player's buttons.
    x.library()
    x.button("Atlas")
    E.Edit(M, "account", "buttons", "menu")
    eq(g.AddonCompartmentFrame:GetAlpha(), 1)
    eq(x.header[1]:GetAlpha(), 0)
    E.Edit(M, "account", "buttons", "show")
    eq(g.AddonCompartmentFrame:GetAlpha(), 0)

    E.Edit(M, "account", key, true)
    eq(extra:GetAlpha(), 0)
    if not forever then
        for _, name in ipairs({ "MinimapLoopPulseAnim", "MinimapAlertAnim" }) do
            extra[name]:play(true)
            s.tick()
            eq(extra:GetAlpha(), 1)
            eq(x.header[1]:GetAlpha(), 0)
            extra[name]:play(false)
            s.tick()
            eq(extra:GetAlpha(), 0)
        end
    end
    x.enter(map)
    eq(extra:GetAlpha(), 1)
    x.over[map] = nil
    s.tick()
    eq(extra:GetAlpha(), 0)

    -- The options are independent. Disabling restores the original values.
    E.Edit(M, "account", "header", false)
    eq(x.header[1]:GetAlpha(), 0.7)
    eq(x.header[2]:GetAlpha(), 1)
    eq(clock:GetAlpha(), 1)
    eq(extra:GetAlpha(), 0)
    E.Edit(M, "account", key, false)
    eq(extra:GetAlpha(), 1)
    x.enter(map)
    eq(#s.timers, 0)
    x.over[map] = nil

    -- Turning it on under the pointer waits for the pointer to leave.
    x.over[map] = true
    E.Edit(M, "account", "header", true)
    eq(x.header[1]:GetAlpha(), 0.7)
    x.over[map] = nil
    s.tick()
    alpha(0)
    -- Blizzard or another addon can take a control back.
    x.header[2]:SetAlpha(0.5)
    x.enter(map)
    x.over[map] = nil
    s.tick()
    eq(x.header[2]:GetAlpha(), 0.5)
    eq(x.header[1]:GetAlpha(), 0)
    -- Reset and Undo go through the same restore.
    g.SlashCmdList.EKOSYSTEM("reset all")
    eq(x.header[1]:GetAlpha(), 0.7)
    eq(x.header[2]:GetAlpha(), 0.5)
    E.Undo()
    eq(x.header[1]:GetAlpha(), 0)
    M:Disable()
    M:Disable()
    eq(x.header[1]:GetAlpha(), 0.7)
    eq(#x.forbidden, 0)
    eq(#E.Diagnostics.List(), 0)

    -- An unreadable pointer never leaves a control hidden.
    s = newClient()
    x = install(s, forever)
    E, M = x.load()
    x.secret = "hidden"
    s.env.MinimapCluster.IsMouseOver = function() return x.secret end
    E.Edit(M, "account", "header", true)
    eq(x.header[1]:GetAlpha(), 1)
    s.env.MinimapCluster.IsMouseOver = function() error("simulated") end
    s.tick()
    eq(x.header[1]:GetAlpha(), 1)

    -- A faulty group gives its controls back and leaves the rest running.
    s = newClient()
    x = install(s, forever)
    E, M = x.load()
    E.Edit(M, "account", "square", true)
    E.Edit(M, "account", "header", true)
    E.Edit(M, "account", key, true)
    x.enter(s.env.Minimap)
    x.over[s.env.Minimap] = nil
    s.env.C_Calendar.GetNumPendingInvites = function() return {} end
    s.tick()
    eq(M.header.failed, true)
    eq(x.header[1]:GetAlpha(), 1)
    extra = forever and x.dial or x.expansion
    eq(extra:GetAlpha(), 0)
    x.enter(s.env.Minimap)
    eq(extra:GetAlpha(), 1)
    eq(M.shape.on, true)
    -- Losing the pointer check itself brings every control back.
    x.over[s.env.Minimap] = nil
    local after = s.env.C_Timer.After
    s.env.MinimapCluster.IsMouseOver = nil
    s.env.Minimap.IsMouseOver = nil
    s.tick()
    eq(extra:GetAlpha(), 1)
    s.env.C_Timer.After = function() error("simulated") end
    s.env.MinimapCluster.IsMouseOver = function() return true end
    x.enter(s.env.Minimap)
    s.env.C_Timer.After = after
    s.tick()
    eq(extra:GetAlpha(), 1)
    eq(M:Hint(), M.L.header .. "   /   " .. E.L.unavailable)

    s = newClient()
    x = install(s, forever)
    s.env.MinimapCluster = nil
    E, M = x.load()
    E.Edit(M, "account", "header", true)
    eq(M:Hint(), M.L.header .. "   /   " .. E.L.unavailable)
    eq(#E.Diagnostics.List(), 0)
end
