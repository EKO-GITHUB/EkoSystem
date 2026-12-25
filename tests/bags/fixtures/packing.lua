local keyringClient = dofile("tests/bags/fixtures/keyring.lua")

-- The native sort deliberately ignores keys. Emulate the client's synchronous
-- cursor events and a locked source that can outlive the drop request.
return function(newClient, eq, slots)
    local s, _, keys, reopen = keyringClient(newClient, eq)
    local g, held, source = s.env
    local calls = {}
    s.clears, s.moves = 0, calls
    for i, slot in ipairs(slots) do
        keys[slot] = { itemID = 101+i, stackCount = 1, hyperlink = "item:" .. (101+i),
            guid = "Key" .. i, isLocked = false }
    end
    g.GetCursorInfo = function()
        if held then return "item", held.itemID, held.hyperlink end
        return s.cursor
    end
    g.C_Cursor = { GetCursorItem = function()
        if held then return { GetBagAndSlot = function() return -1, source end } end
    end }
    g.ClearCursor = function()
        assert(held)
        s.clears = s.clears+1
        held.isLocked = false
        held = nil
        s.fire("CURSOR_CHANGED")
    end
    g.C_Container.PickupContainerItem = function(bag, slot)
        assert(bag == -1 and s.keysEnabled and not s.combat and not s.cursor)
        assert(g.ContainerFrameCombinedBags:IsVisible() and not s.merchant)
        calls[#calls+1] = slot
        if not held then
            assert(keys[slot] and not keys[slot].isLocked)
            held, source = keys[slot], slot
            held.isLocked = true
            s.fire("CURSOR_CHANGED")
            s.fire("ITEM_LOCK_CHANGED", bag, slot)
            if s.onPickup then s.onPickup() end
        else
            assert(not keys[slot] and slot < source and not s.finish)
            if s.onDrop and s.onDrop() then return end
            local key, from = held, source
            held = nil
            s.fire("CURSOR_CHANGED")
            s.finish = function()
                s.finish = nil
                keys[slot], keys[from], key.isLocked = key, nil, false
            end
            if not s.delayed then s.finish() end
        end
    end
    local E, B = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    return s, keys, reopen, E, B
end
