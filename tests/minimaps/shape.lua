local install = dofile("tests/minimaps/client.lua")
local white = [[Interface\Buttons\WHITE8X8]]

return function(newClient, eq, forever)
    local function start(prepare)
        local s = newClient()
        local x = install(s, forever)
        if prepare then prepare(s, x) end
        local E, M = x.load()
        return s, x, E, M
    end

    -- Off by default. Nothing about the map changes.
    local s, x, E, M = start()
    local g = s.env
    local masks = #x.masks
    eq(g.GetMinimapShape, nil)
    eq(x.ring:GetAlpha(), 1)
    eq(M.shape.edge, nil)
    eq(M:Hint(), M.L.guidance)

    x.library()
    local icon = x.button("Clock", nil, { minimapPos = 45 })
    local taken = x.button("Collected")
    taken.parent = g.UIParent
    x.ring.alpha = 0.8
    E.Edit(M, "account", "square", true)
    eq(#x.masks, masks+1)
    eq(x.masks[#x.masks], white)
    eq(g.GetMinimapShape(), "SQUARE")
    eq(x.ring:GetAlpha(), 0)
    if forever then eq(x.under:GetAlpha(), 0) end
    eq(M.shape.edge:IsVisible(), true)
    eq(M.shape.edge:IsMouseEnabled(), false)
    -- The library places its own buttons again. A collected button stays put.
    eq(#x.positions, 1)
    eq(x.positions[1][1], icon)
    eq(x.positions[1][2], 45)
    eq(x.positions[1][3], "SQUARE")
    E.Refresh()
    E.Refresh()
    eq(#x.masks, masks+1)
    eq(#x.positions, 1)

    -- Rotation keeps Blizzard's round map, even when it changes in combat.
    s.combat = true
    x.setRotation(true)
    eq(x.masks[#x.masks], x.generic)
    eq(g.GetMinimapShape, nil)
    eq(x.ring:GetAlpha(), 0.8)
    eq(M.shape.edge:IsVisible(), false)
    eq(M:Hint(), M.L.rotating)
    x.setRotation(false)
    eq(x.masks[#x.masks], white)
    eq(g.GetMinimapShape(), "SQUARE")
    eq(M:Hint(), M.L.guidance)
    s.combat = false
    -- Forever can repeat its own mask without a rotation change.
    if forever then
        g.Minimap:SetMaskTexture(x.generic)
        eq(x.masks[#x.masks], white)
    end

    local hybrid = x.hybrid()
    eq(hybrid.CircleMask.texture, white)
    eq(hybrid.CircleMask.wrap, "CLAMP")
    eq(hybrid.MapCanvas.masked, true)

    E.Undo()
    eq(x.masks[#x.masks], x.generic)
    eq(g.GetMinimapShape, nil)
    eq(x.ring:GetAlpha(), 0.8)
    eq(M.shape.edge:IsVisible(), false)
    eq(hybrid.CircleMask.texture, [[Interface\CharacterFrame\TempPortraitAlphaMask]])
    eq(hybrid.CircleMask.wrap, "CLAMPTOBLACKADDITIVE")
    eq(hybrid.MapCanvas.masked, true)
    eq(x.positions[#x.positions][3], "ROUND")
    local count = #x.masks
    -- Hooks stay behind but do nothing while the option is off.
    x.setRotation(true)
    x.setRotation(false)
    g.Minimap:SetMaskTexture("Other")
    s.tick()
    eq(x.masks[#x.masks], "Other")
    eq(#x.masks, count + (forever and 3 or 1))
    eq(g.GetMinimapShape, nil)

    -- Leave alpha alone once somebody else has changed it.
    E.Edit(M, "account", "square", true)
    x.ring:SetAlpha(0.4)
    E.Refresh()
    eq(x.ring:GetAlpha(), 0.4)
    E.Edit(M, "account", "square", false)
    eq(x.ring:GetAlpha(), 0.4)
    eq(#x.forbidden, 0)
    eq(#E.Diagnostics.List(), 0)

    -- An addon that already describes the shape keeps it and is named.
    local function other() return "CORNER-TOPLEFT" end
    s, x, E, M = start(function(client)
        client.env.GetMinimapShape = other
        client.env.issecurevariable = function(t, key)
            assert(t == client.env and key == "GetMinimapShape")
            return false, "SexyMap"
        end
    end)
    count = #x.masks
    E.Edit(M, "account", "square", true)
    eq(#x.masks, count)
    eq(s.env.GetMinimapShape, other)
    eq(x.ring:GetAlpha(), 1)
    eq(M:Hint(), M.L.shapeConflict:format("SexyMap"))
    s.env.issecurevariable = nil
    eq(M:Hint(), M.L.shapeConflict:format(M.L.other))

    -- The same addon can arrive later, with or without its own mask.
    for _, masked in ipairs({ false, true }) do
        s, x, E, M = start()
        E.Edit(M, "account", "square", true)
        s.env.GetMinimapShape = other
        if masked then s.env.Minimap:SetMaskTexture("Theirs") end
        s.fire("ADDON_LOADED", "Late")
        eq(s.env.GetMinimapShape, other)
        eq(x.masks[#x.masks], masked and "Theirs" or x.generic)
        eq(x.ring:GetAlpha(), 1)
        eq(M.shape.edge:IsVisible(), false)
        eq(M:Hint(), M.L.shapeConflict:format(M.L.other))
        E.Refresh()
        eq(M.shape.on, false)
        E.Edit(M, "account", "square", false)
        eq(s.env.GetMinimapShape, other)
        eq(M:Hint(), M.L.guidance)
    end
    -- A foreign mask alone is enough to step back.
    s, x, E, M = start()
    E.Edit(M, "account", "square", true)
    s.env.Minimap:SetMaskTexture("Theirs")
    eq(x.masks[#x.masks], "Theirs")
    eq(s.env.GetMinimapShape, nil)
    eq(M:Hint(), M.L.shapeConflict:format(M.L.other))

    -- Missing or restricted client data leaves the round map in place.
    for _, case in ipairs({ "mask", "cvar", "secret", "forbidden" }) do
        s, x, E, M = start(function(client, map)
            if case == "mask" then client.env.Minimap.SetMaskTexture = false end
            if case == "cvar" then client.env.C_CVar = nil end
            if case == "secret" then map.rotate, map.secret = "hidden", "hidden" end
            if case == "forbidden" then client.env.Minimap.forbidden = true end
        end)
        count = #x.masks
        E.Edit(M, "account", "square", true)
        eq(#x.masks, count)
        eq(s.env.GetMinimapShape, nil)
        eq(M:Hint(), M.L.square .. "   /   " .. E.L.unavailable)
    end
    -- An unreadable alpha is never overwritten.
    s, x, E, M = start(function(_, map) map.ring.alpha, map.secret = "hidden", "hidden" end)
    E.Edit(M, "account", "square", true)
    eq(x.ring.alpha, "hidden")
    eq(s.env.GetMinimapShape(), "SQUARE")

    -- A failure restores the shape and leaves the other options running.
    s, x, E, M = start()
    E.Edit(M, "account", "header", true)
    s.env.Minimap.SetMaskTexture = function(_, asset) if asset == white then error("simulated") end end
    E.Edit(M, "account", "square", true)
    eq(s.env.GetMinimapShape, nil)
    eq(x.ring:GetAlpha(), 1)
    eq(M.header.active, true)
    eq(x.header[1]:GetAlpha(), 0)
    eq(M:Hint(), M.L.square .. "   /   " .. E.L.unavailable)
    eq(#E.Diagnostics.List(), 1)
    eq(E.Diagnostics.List()[1].module, "EkoMinimaps")
    eq(E.Diagnostics.List()[1].feature, "square")

    -- WoW blaming the module stops all of it for the session.
    s, x, E, M = start()
    E.Edit(M, "account", "square", true)
    E.Edit(M, "account", "header", true)
    s.fire("ADDON_ACTION_BLOCKED", "Other", "Minimap:SetMaskTexture()")
    eq(M.shape.on, true)
    s.fire("ADDON_ACTION_BLOCKED", "EkoMinimaps", "Minimap:SetMaskTexture()")
    eq(M.shape.on, false)
    eq(x.header[1]:GetAlpha(), 1)
    eq(M:Hint(), E.L.unavailable)
    eq(E.Diagnostics.List()[1].feature, "SetMaskTexture")
    E.Refresh()
    eq(s.env.GetMinimapShape, nil)
end
