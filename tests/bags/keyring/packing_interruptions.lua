local packingClient = dofile("tests/bags/fixtures/packing.lua")

return function(newClient, eq)
    for _, interrupt in ipairs({
        function(s) s.env.ContainerFrameCombinedBags:Hide() end,
        function(s, E, B) B:Disable() end,
        function(s) s.env.SlashCmdList.EKOSYSTEM("reset all") end,
        function(s, E, B) E.Edit(B, "account", "sort", false) end,
        function(s) s.fire("GLOBAL_MOUSE_DOWN", "LeftButton") end,
        function(s) s.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 5) end,
        function(s) s.fire("LOOT_OPENED") end,
        function(s) s.fire("BAG_CONTAINER_UPDATE") end,
        function(s) s.fire("PLAYER_REGEN_DISABLED") end,
        function(s) s.fire("ADDON_ACTION_BLOCKED", "EkoBags", "C_Container.PickupContainerItem()") end,
        function(s) s.cursor = "item" s.fire("CURSOR_CHANGED") s.cursor = nil end,
        function(s) s.env.InputUtil = { IsGamepadUIEnabled = function() return true end } end,
        function(s) s.merchant = true end,
        function(s) s.keysEnabled = false end,
        function(s) s.contents[-1][4].guid = "Replacement" end,
        function(s) s.tick() end, -- The observation timeout only stops work.
    }) do
        local s, keys, reopen, E, B = packingClient(newClient, eq, { 2, 4 })
        s.delayed = true
        reopen(1)
        eq(#s.moves, 2)
        interrupt(s, E, B)
        s.finish()
        s.fire("ITEM_UNLOCKED", -1, 2)
        s.fire("BAG_UPDATE_DELAYED")
        s.tick()
        eq(#s.moves, 2)
        eq(keys[2], nil)
        eq(s.sorts, 1)
        eq(#s.errors, 0)
    end
end
