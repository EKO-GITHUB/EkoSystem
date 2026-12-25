local keyringClient = dofile("tests/bags/fixtures/keyring.lua")

return function(newClient, eq)
    local s, ring, keys, reopen = keyringClient(newClient, eq)
    keys[1] = { itemID = 101, stackCount = 1, guid = "Key" }
    s.item(1, 102, 2, 10).guid = "First"
    s.item(2, 102, 2, 10).guid = "Second"
    local sort = s.env.C_Container.SortBags
    s.env.C_Container.SortBags = function()
        sort()
        if s.sorts == 2 then keys[2], keys[4] = keys[4], nil end
    end
    s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    reopen(1)
    -- A drop can arrive before result tracking expires without a cursor event.
    keys[4], keys[1] = keys[1], nil
    s.fire("BAG_UPDATE", -1)
    s.fire("BAG_UPDATE_DELAYED")
    eq(s.sorts, 1)
    reopen(2)
    -- Accept the synchronous key move and a later ordinary stack merge.
    eq(keys[2].guid, "Key")
    s.slots[1].stackCount, s.slots[2] = 4, nil
    s.fire("BAG_UPDATE_DELAYED")
    reopen(2)
    -- Empty expansion and visibility alone are ignored. Both destinations
    -- below are beyond the four displayed buttons, after tracking expires.
    s.showKeys, s.sizes[-1] = false, 12
    reopen(2)
    eq(ring:IsShown(), false)
    keys[9], keys[2] = keys[2], nil
    reopen(3)
    s.tick()
    keys[12], keys[9] = keys[9], nil
    reopen(4)
    reopen(4)
    eq(#s.errors, 0)
end
