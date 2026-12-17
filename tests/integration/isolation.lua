return function(newClient, eq)
    local core = newClient()
    core.env.Minimap = nil
    local E = core.load(true)
    core.fire("PLAYER_LOGIN")
    core.env.SlashCmdList.EKOSYSTEM()
    eq(#E.modules, 0)
    eq(core.env.EkoSystemOptions.empty:IsVisible(), true)
    eq(core.env.EkoSystemOptions.mapToggle:IsEnabled(), false)

    local full = newClient()
    local suite, bags = full.load()
    full.fire("PLAYER_LOGIN")
    local recovered = false
    suite.Register({ name = "Fault", options = {}, Apply = function() error("simulated failure") end,
        Disable = function() recovered = true end })
    eq(recovered, true)
    eq(#full.errors, 0)
    eq(#suite.Diagnostics.List(), 1)
    eq(suite.Diagnostics.List()[1].module, "Fault")
    eq(suite.Diagnostics.List()[1].event, "Apply")
    eq(bags.active, true)
    full.env.ContainerFrameSettingsManager = nil
    suite.Refresh()
    eq(bags.active, false)
    eq(bags:Hint(), bags.L.unsupported)
end
