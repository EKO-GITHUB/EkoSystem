local packingClient = dofile("tests/bags/fixtures/packing.lua")

return function(newClient, eq)
    local hidden = {}
    for _, unsafe in ipairs({
        function(s, g) s.cursor = "item" end,
        function(s, g) s.cursor = hidden end,
        function(s, g) s.merchant = true end,
        function(s, g) s.combat = true end,
        function(s, g) g.LootFrame = g.CreateFrame("Frame") end,
        function(s, g) g.SpellIsTargeting = function() return true end end,
        function(s, g) g.InputUtil = { IsGamepadUIEnabled = function() return true end } end,
        function(s, g) s.keysEnabled = hidden end,
        function(s, g) g.GetKeyRingSize = function() return hidden end end,
        function(s, g) s.contents[-1][4].isLocked = true end,
        function(s, g) s.contents[-1][4].hyperlink = hidden end,
        function(s, g) s.contents[-1][4].itemID = hidden end,
    }) do
        local s, keys, reopen = packingClient(newClient, eq, { 4 })
        s.env.issecretvalue = function(value) return value == hidden end
        unsafe(s, s.env)
        reopen(0)
        eq(#s.moves, 0)
        eq(keys[1], nil)
        eq(#s.errors, 0)
    end
    for _, unavailable in ipairs({
        function(s, g) g.C_Container.PickupContainerItem = nil end,
        function(s, g) g.ClearCursor = nil end,
        function(s, g) g.C_Cursor = nil end,
        function(s, g) s.keysEnabled = false end,
        function(s, g) g.C_ActionBar = nil end,
        function(s, g) g.C_EventUtils = { IsEventValid = function(event) return event ~= "ITEM_UNLOCKED" end } end,
    }) do
        local s, keys, reopen = packingClient(newClient, eq, { 4 })
        unavailable(s, s.env)
        reopen(1)
        reopen(1)
        eq(#s.moves, 0)
        eq(keys[1], nil)
        eq(#s.errors, 0)
    end
    local s, keys, reopen = packingClient(newClient, eq, { 4 })
    s.env.ContainerFrameCombinedBags:Show()
    s.cursor = "item"
    s.fire("CURSOR_CHANGED")
    s.cursor = nil
    s.fire("CURSOR_CHANGED")
    s.tick()
    eq(s.sorts, 0)
    eq(#s.moves, 0)
    reopen(1)
    eq(keys[1].guid, "Key1")

    -- Inconsistent cursor APIs cannot authorize a pickup or a cancellation.
    s, keys, reopen = packingClient(newClient, eq, { 4 })
    s.env.C_Cursor.GetCursorItem = function() return { GetBagAndSlot = function() return 0, 4 end } end
    reopen(1)
    eq(#s.moves, 0)
    eq(s.clears, 0)
end
