local keyringClient = dofile("tests/bags/fixtures/keyring.lua")

return function(newClient, eq)
    local s, ring, keys, reopen = keyringClient(newClient, eq)
    local g = s.env
    local key = { itemID = 101, stackCount = 1, hyperlink = "item:101" }
    keys[3] = key
    local E, B = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    reopen(1)
    -- SortBags returned with the key still in slot 3. A later update shows
    -- slot 1, then the player puts it back in 3 before the next opening.
    for pass = 1, 2 do
        keys[1], keys[3] = key, nil
        if pass == 1 then
            s.fire("BAG_UPDATE", -1)
        else
            -- Only the delayed event sees the move, while an ordinary stack is locked.
            s.item(1, 102, 1, 10).isLocked = true
        end
        s.fire("BAG_UPDATE_DELAYED")
        s.slots[1] = nil
        s.tick()
        s.cursor = "item"
        s.fire("CURSOR_CHANGED")
        keys[3], keys[1] = key, nil
        s.cursor = nil
        s.fire("CURSOR_CHANGED")
        s.fire("BAG_UPDATE", -1)
        s.fire("BAG_UPDATE_DELAYED")
        s.tick()
        eq(s.sorts, pass)
        reopen(pass+1)
    end
    reopen(3)

    -- Two keyring updates can be coalesced into one delayed event. Even with
    -- bags closed and ordinary items locked, the intermediate move matters.
    g.ContainerFrameCombinedBags:Hide()
    s.tick()
    s.showKeys = false
    local ordinary = s.item(1, 102, 1, 10)
    ordinary.isLocked = true
    keys[1], keys[3] = key, nil
    s.fire("BAG_UPDATE", -1)
    keys[3], keys[1] = key, nil
    s.fire("BAG_UPDATE", -1)
    s.fire("BAG_UPDATE_DELAYED")
    reopen(3)
    s.slots[1] = nil
    g.MerchantFrame:Show()
    reopen(3)
    g.MerchantFrame:Hide()
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    reopen(3)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    s.tick()
    eq(s.sorts, 3)
    reopen(4)
    eq(ring:IsShown(), false)

    -- Delayed updates alone also work after a pickup cancels result tracking.
    s.cursor = "item"
    s.fire("CURSOR_CHANGED")
    s.cursor = nil
    keys[2], keys[3] = key, nil
    s.fire("BAG_UPDATE_DELAYED")
    keys[3], keys[2] = key, nil
    s.fire("BAG_UPDATE_DELAYED")
    reopen(5)
    -- If the key was locked on update, observe its position on unlock.
    key.isLocked = true
    keys[2], keys[3] = key, nil
    s.fire("BAG_UPDATE", -1)
    s.fire("BAG_UPDATE_DELAYED")
    key.isLocked = false
    s.fire("ITEM_LOCK_CHANGED", -1, 2)
    keys[3], keys[2] = key, nil
    s.fire("BAG_UPDATE", -1)
    reopen(6)
    reopen(6)

    -- A manual sort consumes the move too.
    keys[1], keys[3] = key, nil
    s.fire("BAG_UPDATE", -1)
    keys[3], keys[1] = key, nil
    E.Edit(B, "account", "sort", false)
    reopen(6)
    local button = B.View.panel.sort
    button.handlers.OnClick(button)
    eq(s.sorts, 7)
    E.Edit(B, "account", "sort", true)
    reopen(7)
    eq(#s.errors, 0)
end
