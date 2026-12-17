return function(s, eq, slider, host, slots, bags)
    local g = s.env
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(slider:IsEnabled(), false)
    slider.handlers.OnMouseWheel(slider, -1)
    eq(bags.settings.slotSize, 150)

    -- A protected number blocks the layout, and secret scales are never read
    -- for offsets or overwritten. The next safe refresh repairs the slot.
    slots[1].Count.protected = true
    slots[1]:SetPoint("BOTTOMRIGHT", 0, 0)
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(slots[1].point[1], "BOTTOMRIGHT")
    slots[1].Count.protected = false
    local token = {}
    slots[1].Count.scale = token
    g.issecretvalue = function(value) return value == token end
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(slots[1].point[1], "BOTTOMRIGHT")
    eq(slots[1].Count.scale, token)
    slots[1].Count.scale = 0.9
    g.issecretvalue = nil
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(slots[1].point[1], "TOPLEFT")
    eq(slots[1].Count:GetScale(), 0.9/1.5)

    local removed = table.remove(host.buttons)
    removed.protected = true
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(removed:GetScale(), 1.5)
    s.combat, removed.protected = false, false
    s.fire("PLAYER_REGEN_ENABLED")
    s.tick()
    eq(removed:GetScale(), 1)
    eq(removed.Count:GetScale(), 1)
end
