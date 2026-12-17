local packingClient = dofile("tests/bags/fixtures/packing.lua")

return function(newClient, eq)
    local s, keys, reopen = packingClient(newClient, eq, { 2, 3, 4 })
    local g = s.env
    local first = s.item(1, 200, 1, 10)
    first.guid = "Ordinary"
    local sort = g.C_Container.SortBags
    g.C_Container.SortBags = function()
        sort()
        first.isLocked = true
    end
    s.delayed = true
    reopen(1)
    eq(#s.moves, 0)
    s.fire("BAG_UPDATE_DELAYED")
    eq(#s.moves, 0)
    first.isLocked = false
    s.slots[2], s.slots[1] = first, nil
    s.fire("ITEM_UNLOCKED", 0, 1)
    eq(#s.moves, 2)
    -- Neither a lock nor an unchanged, apparently unlocked, layout proves a drop.
    s.fire("BAG_UPDATE_DELAYED")
    keys[2].isLocked = false
    s.fire("ITEM_LOCK_CHANGED", -1, 2)
    eq(#s.moves, 2)
    keys[2] = nil -- An update can clear the source before populating the target.
    s.fire("BAG_UPDATE_DELAYED")
    eq(#s.moves, 2)
    s.finish()
    keys[1].isLocked = true
    s.fire("BAG_UPDATE_DELAYED")
    eq(#s.moves, 2)
    keys[1].isLocked = false
    s.fire("ITEM_LOCK_CHANGED", -1, 1)
    eq(#s.moves, 4)
    s.finish()
    -- This is a confirmation of our drop, not another player move.
    s.fire("BAG_UPDATE", -1)
    eq(#s.moves, 4)
    s.fire("BAG_UPDATE_DELAYED")
    eq(table.concat(s.moves, ","), "2,1,3,2,4,3")
    s.finish()
    s.fire("BAG_UPDATE_DELAYED")
    for i = 1, 3 do eq(keys[i].guid, "Key" .. i) end
    eq(keys[4], nil)
    eq(s.slots[2], first)
    reopen(1)
    eq(#s.errors, 0)

    -- A synchronous native keyring edit invalidates the plan.
    s, keys, reopen = packingClient(newClient, eq, { 3, 4 })
    sort = s.env.C_Container.SortBags
    s.env.C_Container.SortBags = function()
        sort()
        keys[2], keys[3] = keys[3], nil
    end
    reopen(1)
    eq(#s.moves, 0)
    eq(keys[2].guid, "Key1")
    eq(keys[4].guid, "Key2")

    -- Closing cancels later moves but a submitted drop can still settle.
    s, keys, reopen = packingClient(newClient, eq, { 4 })
    s.delayed = true
    reopen(1)
    s.env.ContainerFrameCombinedBags:Hide()
    s.finish()
    s.fire("BAG_UPDATE_DELAYED")
    reopen(1)
    eq(keys[1].guid, "Key1")
    eq(#s.moves, 2)
end
