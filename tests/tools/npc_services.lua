local gossip = dofile("tests/tools/gossip.lua")

return function(newClient, eq)
    local s = newClient()
    local npc, g = gossip(s), s.env
    local native = g.C_GossipInfo.SelectOptionByIndex
    local E, T = npc.load()
    eq(T.servicesActive, false)
    eq(g.C_GossipInfo.SelectOptionByIndex, native)
    eq(#E.modules, 1)
    eq(s.loaded.EkoMerchants, nil)
    eq(s.loaded.EkoBags, nil)
    npc.open()
    s.tick()
    eq(#npc.requests, 0)
    E.OpenModule(T)
    local window = g.EkoSystemOptions
    local row = window.rows.EkoTools[3]
    eq(row.section.label.text, T.L.automation)
    eq(row.value, false)
    E.Widgets.ApplyFont(nil, 20)
    eq(row.title:GetUnboundedStringWidth() <= row.title:GetWidth(), true)
    window.search:SetText(T.L.services)
    eq(window.results[1].result.key, "npcServices")
    window.search:SetText(T.L.serviceKeywords)
    eq(window.results[1].result.key, "npcServices")
    window.search.handlers.OnEnterPressed(window.search)
    eq(row.focus:IsVisible(), true)
    row.handlers.OnEnter(row)
    eq(window.hint.text, T.L.servicesHint)
    eq(window.hint:GetStringHeight() <= window.hint:GetHeight(), true)
    eq(T.servicesActive, false)
    row.toggle.handlers.OnClick(row.toggle)
    eq(T.servicesActive, true)
    eq(T.active, false)
    eq(next(T.events.events), nil)
    local hooked = g.C_GossipInfo.SelectOptionByIndex
    E.Refresh()
    eq(hooked, g.C_GossipInfo.SelectOptionByIndex)
    s.fire("GOSSIP_SHOW")
    s.tick()
    eq(#npc.requests, 0) -- Enabling mid-conversation never submits a request.
    npc.close()

    local windows = { 5, 8, 7, 6 } -- Merchant, Banker, Trainer, TaxiNode
    for i, icon in ipairs({ 132060, 132050, 132058, 132057 }) do
        local option = npc.option(icon, (i-1)*3)
        if i == 1 then
            option.flags = 2 -- Hidden ID and zero orderIndex.
        else
            option.gossipOptionID = 11000 + i
        end
        if i == 2 then npc.force, option.selectOptionWhenOnlyOption = true, true end
        npc.open(option)
        eq(#npc.requests, i-1)
        s.tick()
        eq(npc.requests[i], option.orderIndex)
        s.fire("GOSSIP_SHOW")
        s.tick()
        eq(#npc.requests, i)
        npc.close(true)
        s.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", windows[i])
        s.fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", windows[i])
        npc.force = false
    end
    eq(npc.manual, nil)
    eq(#s.sold, 0)
    eq(s.sorts, 0)

    s.click(E.L.character)
    row.toggle.handlers.OnClick(row.toggle)
    eq(T.servicesActive, false)
    eq(row.path:IsVisible(), true)
    eq(row.reset:IsVisible(), true)
    npc.open()
    s.tick()
    eq(#npc.requests, 4)
    npc.close()
    row.reset.handlers.OnClick(row.reset)
    eq(T.servicesActive, true)
    E.Undo()
    eq(T.servicesActive, false)
    E.Edit(T, "character", "npcServices", nil)
    eq(T.servicesActive, true)
    eq(hooked, g.C_GossipInfo.SelectOptionByIndex)
    s.loaded.AutoGossip = true
    eq(T:Hint(), T.L.serviceConflict:format("AutoGossip", T.L.services))
    eq(s.loaded.AutoGossip, true)
    g.SlashCmdList.EKOSYSTEM("reset all")
    eq(T.servicesActive, false)
    E.Undo()
    eq(T.servicesActive, true)
    npc.open()
    T:Disable()
    s.tick()
    eq(#npc.requests, 4)
    local listening = false
    for _, frame in ipairs(s.frames) do
        if frame.events.GOSSIP_SHOW then listening = true end
    end
    eq(listening, false)
    eq(#s.errors, 0)
    eq(#E.Diagnostics.List(), 0)
end
