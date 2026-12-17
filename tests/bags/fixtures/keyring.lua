local trackItemGUIDs = dofile("tests/bags/fixtures/item_guids.lua")

return function(newClient, eq)
    local s = newClient()
    trackItemGUIDs(s)
    local g, ring = s.env, s.keyring()
    s.keysEnabled, s.showKeys = true, true
    s.addBag(0, 3)
    s.addBag(-1, 4)
    local host = g.ContainerFrameCombinedBags
    local function reopen(expected)
        host:Hide()
        s.tick()
        host:Show()
        s.tick()
        eq(s.sorts, expected)
    end
    return s, ring, s.contents[-1], reopen
end
