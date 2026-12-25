local trackItemGUIDs = dofile("tests/bags/fixtures/item_guids.lua")

return function(newClient, eq)
    local s = newClient()
    local g = s.env
    local host = g.ContainerFrameCombinedBags
    s.addBag(0, 4)
    s.item(1, 101, 2, 10).guid = "First"
    s.item(2, 101, 2, 10).guid = "Second"
    trackItemGUIDs(s)
    local function swap()
        s.slots[1], s.slots[2] = s.slots[2], s.slots[1]
    end
    local sort = g.C_Container.SortBags
    g.C_Container.SortBags = function()
        sort()
        if s.sorts == 1 then swap() end
        if s.sorts == 2 then s.slots[1].isLocked = true end
    end
    local core, bags = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    local function reopen(expected)
        host:Hide()
        host:Show()
        s.tick()
        eq(s.sorts, expected)
    end
    -- Synchronous movement and a delayed merge, even after the panel closes.
    reopen(1)
    eq(s.slots[1].guid, "Second")
    reopen(1)
    swap()
    reopen(2)
    s.fire("BAG_UPDATE_DELAYED")
    host:Hide()
    s.slots[1].isLocked = false
    s.slots[1].stackCount, s.slots[2] = 4, nil
    s.fire("BAG_UPDATE_DELAYED")
    -- One sort can report more than one batch of changes.
    s.slots[1], s.slots[3] = nil, s.slots[1]
    s.fire("BAG_UPDATE_DELAYED")
    reopen(2)
    eq(s.slots[3].stackCount, 4)
    -- A pickup ends result tracking. A change in quantity is never a sort.
    s.slots[1], s.slots[3] = s.slots[3], nil
    s.item(2, 102, 3, 10).guid = "Third"
    reopen(3)
    s.cursor = "item"
    s.fire("CURSOR_CHANGED")
    swap()
    s.cursor = nil
    s.fire("CURSOR_CHANGED")
    s.fire("BAG_UPDATE_DELAYED")
    reopen(4)
    s.slots[2].stackCount = 5
    s.fire("BAG_UPDATE_DELAYED")
    reopen(5)
    -- A replacement with the same item ID and count is still a new item.
    s.slots[2].guid = "Replacement"
    s.fire("BAG_UPDATE_DELAYED")
    reopen(6)
    bags:Disable()
    swap()
    s.fire("BAG_UPDATE_DELAYED")
    core.Refresh()
    reopen(7)

    -- An invalid or restricted item cannot authorize or consume an opening.
    s.slots[1].stackCount = 7
    s.invalid = true
    reopen(7)
    s.invalid = nil
    local hidden = {}
    g.issecretvalue = function(value) return value == hidden end
    for _, field in ipairs({ "itemID", "stackCount", "isLocked", "guid" }) do
        local value = s.slots[1][field]
        s.slots[1][field] = hidden
        reopen(7)
        s.slots[1][field] = value
    end
    g.issecretvalue = nil
    reopen(8)
    reopen(8)
    g.C_Container.SortBags = function()
        sort()
        s.fire("ADDON_ACTION_FORBIDDEN", "EkoBags", "C_Container.SortBags()")
    end
    s.slots[1] = nil
    reopen(9)
    eq(bags.Inventory.sortBlocked, true)
    s.slots[2] = nil
    reopen(9)
    eq(#s.errors, 0)
end
