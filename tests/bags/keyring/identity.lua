local keyringClient = dofile("tests/bags/fixtures/keyring.lua")

return function(newClient, eq)
    local s, ring, keys, reopen = keyringClient(newClient, eq)
    local g = s.env
    s.showKeys, g.GetKeyRingSize = false, nil
    local key = { itemID = 101, stackCount = 1, hyperlink = "item:101" }
    keys[1] = key
    s.invalid = true
    s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    reopen(1)
    eq(ring:IsShown(), false)
    s.tick()
    keys[2], keys[1] = key, nil
    reopen(2)
    -- A valid location can also lack a GUID. The same key stays unchanged.
    s.invalid = false
    reopen(2)
    keys[3], keys[2] = key, nil
    reopen(3)
    reopen(3)
    -- The exception never applies to ordinary items, even with a link.
    local item = s.item(1, 102, 1, 10)
    reopen(3)
    item.guid = "Ordinary"
    reopen(4)

    -- No fallback for locked or restricted data. Unlocking alone cannot sort.
    keys[4], keys[3] = key, nil
    key.isLocked = true
    reopen(4)
    key.isLocked = false
    key.itemID = nil
    reopen(4)
    key.itemID, key.stackCount = 101, 0
    reopen(4)
    key.stackCount = 1
    local hidden = {}
    g.issecretvalue = function(value) return value == hidden end
    local exists = g.C_Item.DoesItemExist
    g.C_Item.DoesItemExist = function(loc) return loc.bag == -1 and hidden or exists(loc) end
    reopen(4)
    g.C_Item.DoesItemExist = exists
    for _, field in ipairs({ "itemID", "stackCount", "isLocked", "guid", "hyperlink" }) do
        local value = key[field]
        key[field] = hidden
        reopen(4)
        key[field] = value
    end
    s.sizes[-1] = hidden
    reopen(4)
    s.sizes[-1] = 4
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(s.sorts, 4)
    reopen(5)
    reopen(5)
    eq(#s.errors, 0)
end
