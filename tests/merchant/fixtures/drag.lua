-- Leave the source in place and locked until the player cancels the pickup.
return function(s)
    local g = s.env
    s.clears = 0
    function s.dropTarget(rule)
        for _, button in ipairs(s.frames) do
            if button.rule == rule and button.handlers.OnReceiveDrag and button:IsVisible() then return button end
        end
        error("Missing bag drop target " .. rule)
    end
    g.GetCursorInfo = function()
        if s.held then return "item", s.held.itemID, s.held.hyperlink end
        return s.cursor
    end
    g.C_Cursor = { GetCursorItem = function()
        if s.held then return { GetBagAndSlot = function() return s.bag, s.slot end } end
    end }
    g.ClearCursor = function()
        assert(s.held and not s.combat)
        s.clears = s.clears + 1
        s.held.isLocked, s.held = false, nil
        s.fire("CURSOR_CHANGED")
        s.fire("ITEM_LOCK_CHANGED", s.bag, s.slot)
        if s.onClear then s.onClear() end
    end
    g.C_Container.PickupContainerItem = function() error("Unexpected pickup") end
    function s.pick(bag, slot)
        assert(not s.held)
        s.bag, s.slot, s.held = bag, slot, s.contents[bag][slot]
        s.held.isLocked = true
        s.fire("CURSOR_CHANGED")
        s.fire("ITEM_LOCK_CHANGED", bag, slot)
    end
end
