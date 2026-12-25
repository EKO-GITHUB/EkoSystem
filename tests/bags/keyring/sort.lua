local keyringClient = dofile("tests/bags/fixtures/keyring.lua")

return function(newClient, eq)
    local s, ring, keys, reopen = keyringClient(newClient, eq)
    s.sizes[-1] = 0 -- Fall back to GetKeyRingSize when only it reports slots.
    keys[1] = { itemID = 101, stackCount = 1, guid = "First" }
    local E, B = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    reopen(1)
    eq(ring:IsShown(), false) -- Sorting never needs the keyring to be open.
    keys[1].itemID = 102
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(s.sorts, 1)
    reopen(2)
    reopen(2)
    s.env.ContainerFrameCombinedBags:Hide()
    s.tick()
    keys[1].stackCount = 2
    reopen(3)
    keys[4], keys[1] = keys[1], nil
    reopen(4)
    keys[4] = nil
    reopen(5)
    reopen(5)
    s.showKeys = false
    reopen(5)
    keys[2] = { itemID = 103, isLocked = true, guid = "Second" }
    reopen(5)
    keys[2].isLocked = false
    reopen(6)
    eq(ring:IsShown(), false)
    keys[2].guid = "Replacement"
    reopen(7)
    reopen(7)
    E.Edit(B, "account", "sort", false)
    keys[2] = nil
    reopen(7)
    E.Edit(B, "account", "sort", true)
    reopen(8)
    eq(#s.errors, 0)
end
