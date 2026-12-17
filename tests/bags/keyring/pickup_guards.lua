local packingClient = dofile("tests/bags/fixtures/packing.lua")

return function(newClient, eq)
    local hidden = {}
    for _, interrupt in ipairs({
        function(s, keys) keys[1] = { itemID = 800, guid = "Other" } end,
        function(s, keys) keys[3].guid = "Replacement" end,
        function(s, keys) keys[4].isLocked = true end,
        function(s, keys) keys[1] = hidden end,
        function(s) s.env.TradeFrame:Show() end,
        function(s) s.merchant = true end,
        function(s) s.combat = true end,
        function(s) s.keysEnabled = false end,
        function(s) s.env.ContainerFrameCombinedBags:Hide() end,
        function(s) s.fire("ADDON_ACTION_FORBIDDEN", "EkoBags", "PickupContainerItem()") end,
        function() error("blocked pickup") end,
    }) do
        local s, keys, reopen = packingClient(newClient, eq, { 3, 4 })
        s.env.issecretvalue = function(value) return value == hidden end
        s.onPickup = function() interrupt(s, keys) end
        reopen(1)
        eq(table.concat(s.moves, ","), "3")
        eq(s.clears, 1)
        eq(s.env.GetCursorInfo(), nil)
        eq(keys[4].guid, "Key2")
        eq(#s.errors, 0)
    end
    -- Don't drop or cancel an unknown cursor, including the same ID from an ordinary bag.
    for _, replace in ipairs({
        function(g) g.GetCursorInfo = function() return "item", 999 end end,
        function(g) g.GetCursorInfo = function() return "item", hidden end end,
        function(g) g.GetCursorInfo = function() return "item", 102, "item:999" end end,
        function(g) g.C_Cursor.GetCursorItem = function() return nil end end,
        function(g) g.C_Cursor.GetCursorItem = function() return { GetBagAndSlot = function() return 0, 3 end } end end,
    }) do
        local s, keys, reopen = packingClient(newClient, eq, { 3, 4 })
        s.env.issecretvalue = function(value) return value == hidden end
        s.onPickup = function() replace(s.env) end
        reopen(1)
        eq(#s.moves, 1)
        eq(s.clears, 0)
        eq(keys[1], nil)
        eq(#s.errors, 0)
    end
    local s, keys, reopen = packingClient(newClient, eq, { 2, 4 })
    s.onDrop = function()
        s.fire("ADDON_ACTION_BLOCKED", "EkoBags", "C_Container.PickupContainerItem()")
        return true
    end
    reopen(1)
    eq(s.clears, 1)
    eq(keys[2].guid, "Key1")
    keys[4].guid = "Other"
    reopen(2) -- The blocked pickup stays off while ordinary sorts still work.
    eq(#s.moves, 2)
    eq(#s.errors, 0)

    -- Returning normally with an empty cursor and no inventory change
    -- does not authorize the next key or a retry in the same opening.
    s, keys, reopen = packingClient(newClient, eq, { 2, 4 })
    s.onDrop = function() s.env.ClearCursor() return true end
    reopen(1)
    for i = 1, 3 do
        s.fire("ITEM_UNLOCKED", -1, 2)
        s.fire("BAG_UPDATE_DELAYED")
    end
    s.tick()
    eq(#s.moves, 2)
    eq(keys[2].guid, "Key1")
    eq(keys[4].guid, "Key2")
    eq(#s.errors, 0)
end
