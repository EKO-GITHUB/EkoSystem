local packingClient = dofile("tests/bags/fixtures/packing.lua")

return function(newClient, eq)
    local s, keys, reopen, E, B = packingClient(newClient, eq, { 4 })
    local g = s.env
    s.sizes[-1] = 1 -- The fourth displayed slot still holds the key.
    for i = 1, 3 do
        reopen(i)
        eq(keys[4], nil)
        eq(keys[1].guid, "Key1")
        eq(g.GetCursorInfo(), nil)
        reopen(i)
        keys[4], keys[1] = keys[1], nil
        s.fire("BAG_UPDATE_DELAYED")
        eq(#s.moves, i*2)
    end
    E.Edit(B, "account", "sort", false)
    reopen(3)
    B.View.panel.sort.handlers.OnClick(B.View.panel.sort)
    eq(s.sorts, 4)
    eq(#s.moves, 6)
    eq(keys[4].guid, "Key1")
    E.Edit(B, "account", "sort", true)
    E.Edit(B, "account", "reverse", true)
    eq(#s.moves, 6)
    s.showKeys = false
    reopen(5)
    eq(keys[1].guid, "Key1")
    reopen(5)
    -- The prior sort timeout and the next open can run on the same frame.
    keys[4], keys[1] = keys[1], nil
    g.ContainerFrameCombinedBags:Hide()
    g.ContainerFrameCombinedBags:Show()
    s.tick()
    eq(s.sorts, 6)
    eq(keys[1].guid, "Key1")
    eq(#s.errors, 0)

    s, keys, reopen = packingClient(newClient, eq, { 1, 3, 4, 8 })
    s.sizes[-1] = 8
    keys[3].guid = nil -- The keyring can lack usable GUIDs.
    keys[4].itemID, keys[4].hyperlink = keys[3].itemID, keys[3].hyperlink
    reopen(1)
    eq(table.concat(s.moves, ","), "3,2,4,3,8,4")
    eq(keys[1].guid, "Key1")
    eq(keys[2].guid, nil)
    eq(keys[3].guid, "Key3")
    eq(keys[4].guid, "Key4")
    eq(keys[8], nil)
    reopen(1)
    eq(#s.errors, 0)
end
