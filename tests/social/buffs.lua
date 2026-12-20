local fixture = dofile("tests/social/client.lua")
return function(newClient, eq, forever)
    local s = newClient()
    local x, g = fixture(s), s.env
    local E, S = x.load("buffs")
    local aura = { isHelpful = true, name = "Kings", spellId = 20217, auraInstanceID = 91 }
    s.fire("UNIT_AURA", "target", { addedAuras = { aura } })
    s.fire("UNIT_AURA", "player", { isFullUpdate = true, addedAuras = { aura } })
    s.fire("UNIT_AURA", "player", { updatedAuraInstanceIDs = { 91 } })
    x.hidden = { aura }
    s.fire("UNIT_AURA", "player", { addedAuras = x.hidden })
    x.buff(99999)
    x.buff(25898) -- Greater blessing
    for _, id in ipairs({ "Player-1", "Creature-2", "Pet-3", "Player-4" }) do x.caster = id x.buff() end
    x.caster = "Player-2"
    for _, group in ipairs(x.groups) do
        group[x.caster] = true
        x.buff()
        group[x.caster] = nil
    end
    for _, secret in ipairs({ "Player-2", 20217, "player", "Aldric", "Dawn", 91, "Blessing of Kings" }) do
        x.secret = secret
        x.buff()
    end
    x.secret = nil
    s.combat = true
    x.buff()
    s.combat, s.chatLocked = false, true
    x.buff()
    s.chatLocked = false
    eq(S.pending, nil)
    eq(#E.Diagnostics.List(), 0)
    x.buff()
    local name = forever and "Aldric Dawn" or "Aldric-Dawn"
    eq(S.pending.message, "casts Blessing of Gratitude on " .. (forever and name or "Aldric") .. ".")
    s.fire("UNIT_SPELLCAST_SENT", "player", "Thalion", "Cast-1", 1243)
    s.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", 1243)
    s.fire("UNIT_SPELLCAST_SENT", "player", name, "Cast-2", 2061)
    s.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-2", 2061)
    s.fire("UNIT_SPELLCAST_SENT", "player", name, "Cast-3", 1243)
    s.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-4", 1243)
    eq(S.pending ~= nil, true)
    s.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-3", 1243)
    eq(S.pending, nil)
    x.advance(600)
    x.buff()
    s.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-3", 1243)
    eq(S.pending ~= nil, true)
    x.units.mouseover = "Player-2"
    s.fire("UNIT_SPELLCAST_SENT", "player", "mouseover", "Cast-5", 1243)
    x.units.mouseover = "Player-3"
    s.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-5", 1243)
    eq(S.pending, nil)
    x.caster = "Player-3"
    x.buff()
    eq(S.pending, nil) -- global cooldown
    x.advance(15)
    x.buff()
    x.groups[2][x.caster] = true
    s.fire("GROUP_ROSTER_UPDATE")
    eq(S.pending, nil)
    x.groups[2][x.caster] = nil
    x.advance(600)
    x.buff()
    x.groups[1][x.caster] = true
    s.clickButton(g.EkoSocialPrompt.send)
    eq(#x.messages, 0)
    x.groups[1][x.caster] = nil
    for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_LEAVING_WORLD", "PLAYER_DEAD" }) do
        x.advance(600)
        x.buff()
        s.fire(event)
        eq(S.pending, nil)
        eq(next(x.timers), nil)
    end
    x.advance(600)
    x.buff()
    x.advance(8)
    eq(S.pending, nil)
    eq(g.EkoSocialPrompt:IsVisible(), false)
    x.advance(600)
    x.buff()
    E.Edit(S, "character", "buffs", false)
    eq(S.pending, nil)
    eq(next(x.timers), nil)
    E.Undo()
    x.advance(600)
    x.buff()
    g.C_ChatInfo.SendChatMessage = function() error("blocked") end
    s.clickButton(g.EkoSocialPrompt.send)
    E.Refresh()
    eq(S.blocked, true)
    eq(g.EkoSocialPrompt:IsVisible(), false)
    eq(S.pending, nil)
    eq(next(x.timers), nil)
    eq(S.buffs.active, false)
    eq(next(S.buffs.frame.events), nil)
    eq(#x.messages, 0)
    eq(#s.errors, 0)

    s = newClient()
    x, g = fixture(s), s.env
    g.C_UnitAuras = nil
    E, S = x.load("buffs")
    E.Edit(S, "account", "gifts", true)
    eq(S.buffs.active, false)
    eq(S.gifts.active, true)
    s.fire("ADDON_ACTION_BLOCKED", "Other", "SendChatMessage()")
    eq(S.gifts.active, true)
    s.fire("ADDON_ACTION_FORBIDDEN", "EkoSocial", "SendChatMessage()")
    eq(S.gifts.active, false)
    eq(S.blocked, true)
end
