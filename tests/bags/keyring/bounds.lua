local keyringClient = dofile("tests/bags/fixtures/keyring.lua")

return function(newClient, eq)
    local s, ring, keys, reopen = keyringClient(newClient, eq)
    local g = s.env
    local key = { itemID = 101, guid = "Key" }
    keys[3], s.sizes[-1] = key, 1
    local getItem = g.C_Container.GetContainerItemInfo
    g.C_Container.GetContainerItemInfo = function(bag, slot)
        assert(bag >= 0 or (bag == -1 and slot >= 1 and slot <= 4))
        return getItem(bag, slot)
    end
    s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    reopen(1)
    keys[4], keys[3] = key, nil
    reopen(2)
    s.showKeys = false
    keys[3], keys[4] = key, nil
    reopen(3)
    eq(ring:IsShown(), false)
    -- Repeated events, changes to appearance and untrusted intermediate
    -- reads must leave the last confirmed layout intact.
    local hidden = {}
    g.issecretvalue = function(value) return value == hidden end
    key.isFiltered, key.iconFileID = true, 123
    s.fire("BAG_UPDATE", -1)
    s.fire("BAG_UPDATE_DELAYED")
    s.cursor, keys[3] = "item", nil
    s.fire("CURSOR_CHANGED")
    s.fire("BAG_UPDATE", -1)
    s.cursor, keys[3] = nil, key
    s.fire("CURSOR_CHANGED")
    s.fire("BAG_UPDATE_DELAYED")
    reopen(3)
    keys[4], keys[3] = key, nil
    s.fire("BAG_UPDATE", hidden)
    s.fire("BAG_UPDATE", -2)
    key.isLocked = true
    s.fire("BAG_UPDATE", -1)
    key.isLocked, key.guid = false, hidden
    s.fire("BAG_UPDATE_DELAYED")
    key.guid = "Key"
    local size = g.GetKeyRingSize
    g.GetKeyRingSize = function() return hidden end
    reopen(3)
    g.GetKeyRingSize = size
    keys[3], keys[4] = key, nil
    s.fire("ITEM_LOCK_CHANGED", -1, 3)
    reopen(3)
    eq(#s.errors, 0)
end
