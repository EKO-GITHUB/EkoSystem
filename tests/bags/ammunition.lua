return function(newClient, eq, forever)
    local s = newClient()
    s.bagFilters()
    local g = s.env
    local host = g.ContainerFrameCombinedBags
    local pack, quiver, pouch, plain = s.addBag(0, 2), s.addBag(1, 2), s.addBag(2, 2), s.addBag(3, 1)
    if not forever then s.addBag(5, 2) end
    s.bagNames[1], s.bagNames[2], s.bagNames[3] = "Hide Quiver", "Ammo Pouch", "Satchel"
    s.bagIcons[1], s.bagIcons[2] = 1001, 1002
    s.contents[2][1] = { itemID = 200 }
    g.Enum.ItemClass.Quiver = 11
    local equipped = { [21] = 101, [22] = 102, [23] = 103 }
    g.C_Container.ContainerIDToInventoryID = function(id)
        assert(id >= 1 and id <= 4)
        return id + 20
    end
    g.GetInventoryItemID = function(unit, slot) assert(unit == "player") return equipped[slot] end
    g.C_Item.GetItemInfoInstant = function(id)
        if id == 101 then return id, nil, nil, nil, nil, 11, 2 end
        if id == 102 then return id, nil, nil, nil, nil, 11, 3 end
        return id, nil, nil, nil, nil, 1, 2
    end
    local core, bags = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    core.Edit(bags, "account", "sort", false)
    core.Edit(bags, "account", "order", "52103")
    core.Edit(bags, "account", "mode", "regular")
    g.OpenAllBags()
    s.tick()
    local view = bags.View.panel
    eq(pack[1].point[4], 18)
    eq(plain[1].point[5], pack[1].point[5])
    eq(view.labels[1].label.text, "Ammo Pouch")
    eq(view.labels[1].icon.texture, 1002)
    eq(view.labels[2].label.text, "Hide Quiver")
    eq(view.labels[2].icon.texture, 1001)
    if not forever then eq(view.labels[3].label.text, bags.L.reagents) end
    eq(pouch[1].point[5] < pack[1].point[5], true)
    eq(quiver[1].point[5] < pouch[1].point[5], true)
    eq(view.count.text, bags.L.free:format(forever and 6 or 8, forever and 7 or 9))
    core.Edit(bags, "account", "empty", "summary")
    s.tick()
    eq(view.summaries[1].number.text, "+3")
    eq(view.summaries[2].number.text, "+1")
    eq(view.summaries[3].number.text, "+2")
    eq(quiver[1]:IsShown(), false)
    s.cursor = "item"
    s.fire("CURSOR_CHANGED")
    s.tick()
    eq(quiver[1]:IsShown(), true)
    eq(quiver[1]:GetBagID(), 1)
    eq(quiver[1]:GetID(), 1)
    s.cursor = nil
    core.Edit(bags, "account", "empty", "slots")
    equipped[22] = 103
    s.fire("BAG_CONTAINER_UPDATE")
    s.tick()
    eq(pouch[1].point[5], pack[1].point[5])
    eq(view.labels[1].label.text, "Hide Quiver")
    g.issecretvalue = function(value) return value == 101 end
    s.fire("BAG_CONTAINER_UPDATE")
    s.tick()
    eq(quiver[1].point[5], pack[1].point[5])
    g.issecretvalue = nil
    equipped[22] = 102
    core.Edit(bags, "account", "mode", "all")
    s.tick()
    eq(quiver[1].point[5], pack[1].point[5])
    eq(view.labels[1]:IsVisible(), false)
    core.Edit(bags, "account", "mode", "separate")
    s.tick()
    eq(view.labels[1].label.text, forever and "Ammo Pouch" or bags.L.reagents)
    eq(view.labels[forever and 4 or 5].label.text, "Satchel")
    for _, label in ipairs(view.labels) do
        eq(label.assign ~= nil, label.label.text == "Satchel")
    end
    g.GetInventoryItemID = nil
    core.Edit(bags, "account", "mode", "regular")
    s.tick()
    eq(quiver[1].point[5], pack[1].point[5])
    eq(s.sorts, 0)
    eq(#s.errors, 0)
end
