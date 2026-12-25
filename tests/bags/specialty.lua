return function(newClient, eq, forever)
    local s = newClient()
    local g, host = s.env, s.env.ContainerFrameCombinedBags
    local pack, soul, herbs = s.addBag(0, 2), s.addBag(1, 3), s.addBag(2, 2)
    local spare, plain = s.addBag(3, 1), s.addBag(4, 2)
    if not forever then s.addBag(5, 1) end
    s.bagNames = { "Soul Pouch", "Herb Bag", "Spare Soul Pouch", "Satchel" }
    s.bagIcons[1], s.bagIcons[3] = 1001, 1003
    s.contents[2][1], s.contents[3][1] = { itemID = 101 }, { itemID = 102 }
    local families = { 4, 32, 4, 0 }
    local free = { 3, 1, 0, 2 }
    g.C_Container.GetContainerNumFreeSlots = function(id)
        return free[id], families[id]
    end
    local core, bags = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    core.Edit(bags, "account", "sort", false)
    core.Edit(bags, "account", "order", "532104")
    core.Edit(bags, "account", "mode", "regular")
    g.OpenAllBags()
    s.tick()
    local view = bags.View.panel
    eq(plain[1].point[5], pack[1].point[5])
    eq(spare[1].point[5] < plain[1].point[5], true)
    eq(herbs[1].point[5] < spare[1].point[5], true)
    eq(soul[1].point[5] < herbs[1].point[5], true)
    eq(view.labels[1].icon.texture, 1003)
    eq(view.labels[2].label.text, "Herb Bag")
    eq(view.labels[3].icon.texture, 1001)
    if not forever then eq(view.labels[4].label.text, bags.L.reagents) end

    -- The two soul bags are separate, even when one is full and the other empty.
    core.Edit(bags, "account", "empty", "summary")
    s.tick()
    local tiles = view.summaries
    eq(tiles[1].number.text, "+4")
    eq(tiles[2].number.text, "+1")
    eq(tiles[2].point[5], herbs[1].point[5])
    eq(tiles[3].number.text, "+3")
    eq(#tiles, forever and 3 or 4)
    eq(view.labels[1].label.text, "Spare Soul Pouch")
    eq(view.labels[3].label.text, "Soul Pouch")
    s.cursor = "item"
    s.fire("CURSOR_CHANGED")
    s.tick()
    eq(soul[1]:IsVisible(), true)
    eq(soul[1]:GetBagID(), 1)
    eq(tiles[3]:IsShown(), false)
    s.cursor = nil

    -- A replacement bag and a restricted family must not inherit stale sections.
    families[1], families[2] = 0, 8192
    g.issecretvalue = function(value) return value == 8192 end
    s.fire("BAG_CONTAINER_UPDATE")
    s.tick()
    eq(tiles[1].number.text, "+8")
    eq(view.labels[1].label.text, "Spare Soul Pouch")
    eq(view.labels[3]:IsVisible(), false)

    -- The family is optional. Classify equipped bags without relying on names.
    g.issecretvalue = nil
    families = {}
    g.Enum.ItemClass.Container = 1
    g.Enum.ItemContainerSubclass = { Bag = 0, Soul = 1, Herb = 2 }
    g.C_Container.ContainerIDToInventoryID = function(id) return id + 20 end
    g.GetInventoryItemID = function(_, slot) return slot + 100 end
    local types = { [121] = 1, [122] = 2, [123] = 1, [124] = 0 }
    g.C_Item.GetItemInfoInstant = function(id)
        return id, nil, nil, nil, nil, 1, types[id]
    end
    s.fire("BAG_CONTAINER_UPDATE")
    s.tick()
    eq(tiles[1].number.text, "+4")
    eq(tiles[3].number.text, "+3")
    types[122] = 87654
    g.issecretvalue = function(value) return value == 87654 end
    s.fire("BAG_CONTAINER_UPDATE")
    s.tick()
    eq(tiles[1].number.text, "+5")
    eq(view.labels[2].label.text, "Soul Pouch")
    g.issecretvalue = nil
    g.C_Container.GetContainerNumFreeSlots = function() error("unavailable") end
    s.fire("BAG_CONTAINER_UPDATE")
    s.tick()
    eq(tiles[1].number.text, "+8")
    eq(bags.active, true)
    core.Edit(bags, "account", "mode", "all")
    s.tick()
    eq(tiles[1].number.text, forever and "+8" or "+9")
    eq(view.labels[1]:IsVisible(), false)
    eq(s.sorts, 0)
    eq(#s.errors, 0)
end
