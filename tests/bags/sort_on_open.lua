return function(newClient, eq, forever)
    local s = newClient()
    local g = s.env
    local host = g.ContainerFrameCombinedBags
    s.addBag(0, 4)
    s.addBag(1, 2)
    if not forever then s.addBag(5, 2) end
    s.item(1, 101, 2, 10)
    s.item(2, 102, 1, 10)
    local core, bags = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    local function open(expected)
        host:Show()
        s.tick()
        eq(s.sorts, expected)
    end
    local function close()
        host:Hide()
        s.tick()
    end
    s.cursor = "item"
    open(0)
    s.cursor = nil
    s.fire("CURSOR_CHANGED")
    s.tick()
    eq(s.sorts, 0)
    close()
    s.slots[2].isLocked = true
    open(0)
    close()
    s.slots[2].isLocked = false
    open(1)
    close()
    open(1)
    s.fire("BAG_UPDATE_DELAYED")
    s.fire("BAG_UPDATE_COOLDOWN")
    s.fire("PLAYER_MONEY")
    s.slots[1].isFiltered = true
    core.Edit(bags, "account", "columns", 8)
    core.Edit(bags, "account", "reverse", true)
    close()
    open(1)

    -- Check the physical slots again, including changes with the window shut.
    s.slots[1], s.slots[2] = s.slots[2], s.slots[1]
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(s.sorts, 1)
    close()
    open(2)
    close()
    s.slots[2].stackCount = 3
    g.MerchantFrame:Show()
    open(2)
    g.MerchantFrame:Hide()
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(s.sorts, 2)
    close()
    open(3)
    close()
    s.contents[1][1], s.slots[1] = s.slots[1], nil
    open(4)
    close()
    s.contents[1][1] = nil
    open(5)
    close()
    s.item(4, 103, 1, 10)
    open(6)
    close()
    s.sizes[1] = 3
    open(7)
    close()
    -- Never probe negative bag IDs without an enabled keyring.
    s.contents[-1], s.contents[-2] = { { itemID = 10 } }, { { itemID = 20 } }
    s.fire("BAG_UPDATE_DELAYED")
    open(7)
    close()
    if not forever then
        s.contents[5][1] = { itemID = 200, stackCount = 2 }
        open(8)
        close()
        open(8)
        close()
    end

    local before = s.sorts
    core.Edit(bags, "account", "sort", false)
    open(before)
    local button = bags.View.panel.sort
    button.handlers.OnClick(button)
    button.handlers.OnClick(button)
    eq(s.sorts, before+2)
    s.slots[4] = nil
    button.handlers.OnClick(button)
    close()
    core.Edit(bags, "account", "sort", true)
    open(before+3)
    close()
    eq(#s.errors, 0)

    -- The comparison is session state, even with the same saved profile and items.
    local reload = newClient()
    reload.env.EkoUIDB = core.db
    reload.sizes, reload.contents = s.sizes, s.contents
    reload.load(false, "EkoMerchants")
    reload.fire("PLAYER_LOGIN")
    reload.env.ContainerFrameCombinedBags:Show()
    reload.tick()
    eq(reload.sorts, 1)
    eq(#reload.errors, 0)
end
