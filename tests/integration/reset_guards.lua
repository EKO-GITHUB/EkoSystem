return function(newClient, eq)
    for _, key in ipairs({ "EkoUIDB", "EkoBagsDB" }) do
        local s = newClient()
        local g = s.env
        g.EkoUIDB = { mapHidden = true }
        g.EkoBagsDB = { keep = { [30] = "item:30" } }
        g[key].version = 2
        local E = s.load(true)
        s.fire("PLAYER_LOGIN")
        if key == "EkoUIDB" then
            eq(g.SlashCmdList.EKOSYSTEM, nil)
        else
            E.Widgets.ApplyFont(nil, 18)
            local undo = E.undo
            g.SlashCmdList.EKOSYSTEM("reset all")
            eq(E.undo, undo)
            eq(E.db.fontSize, 18)
        end
        eq(s.messages[#s.messages]:find(E.L.versionError, 1, true) ~= nil, true)
        eq(g[key].version, 2)
        eq(g.EkoUIDB.mapHidden, true)
        eq(g.EkoBagsDB.keep[30], "item:30")
    end

    -- A sort queued before the reset must not run under the restored defaults.
    local s = newClient()
    local g = s.env
    g.Minimap, g.C_ChatInfo = nil, nil
    local ring = s.keyring()
    s.keysEnabled, s.showKeys = true, true
    s.addBag(0, 3)
    s.addBag(-1, 2)
    local E = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    ring:Show()
    g.SlashCmdList.EKOSYSTEM("reset all")
    E.Undo()
    s.tick()
    s.tick()
    eq(s.sorts, 0)
    eq(g.ContainerFrameCombinedBags:IsShown(), false)
    ring:Hide()
    g.ContainerFrameCombinedBags:Show()
    g.SlashCmdList.EKOSYSTEM("reset all")
    s.tick()
    eq(s.sorts, 0)
    E.Undo()
    s.tick()
    eq(s.sorts, 0)
    g.ContainerFrameCombinedBags:Hide()
    g.ContainerFrameCombinedBags:Show()
    s.tick()
    eq(s.sorts, 1)
    eq(#s.errors, 0)
end
