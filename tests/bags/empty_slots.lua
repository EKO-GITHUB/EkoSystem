return function(s, eq, core, bags, grid)
    local g, view, box = s.env, grid.view, grid.box
    local host = g.ContainerFrameCombinedBags
    local a, b, reagents = grid.backpack, grid.bag, grid.reagents

    s.click(bags.L.regular)
    s.tick()
    if reagents then
        eq(view.labels[1].label.text, bags.L.reagents)
        eq(reagents[1].point[5] < a[1].point[5], true)
    end
    s.click(bags.L.summary)
    s.tick()
    local tiles = view.summaries
    local tile = tiles[1]
    eq(tile.kind, "Frame")
    eq(tile:GetWidth(), 37)
    eq(tile:GetHeight(), 37)
    eq(tile.handlers.OnClick, nil)
    eq(tile.handlers.OnReceiveDrag, nil)
    eq(tile.point[4], 102)
    eq(tile.point[5], a[1].point[5])
    eq(tile.number.text, "+3")
    eq(tile.number.point[1], "CENTER")
    eq(tile.number.point[2], 0)
    eq(tile.number.point[3], 0)
    eq(tile.number.wordWrap, false)
    for _, child in ipairs(tile.children) do
        if child.kind == "FontString" then eq(child, tile.number) end
    end
    tile.handlers.OnEnter(tile)
    eq(g.GameTooltip.text, bags.L.openSlots:format(3))
    tile.handlers.OnLeave(tile)
    if reagents then
        eq(tiles[2].number.text, "+1")
        eq(tiles[2].point[5], reagents[1].point[5])
    end
    s.click(bags.L.all)
    s.tick()
    eq(tiles[1], tile)
    eq(tile.number.text, reagents and "+4" or "+3")
    if reagents then eq(tiles[2]:IsShown(), false) end

    s.click(bags.L.separate)
    s.tick()
    local first = view.labels[1]
    eq(first.label.text, "Red Mageweave Bag")
    eq(first.icon.texture, 101)
    eq(first.icon:IsVisible(), true)
    eq(first:GetWidth(), host:GetWidth()-32)
    eq(view.labels[2].icon.texture, "backpack")
    if reagents then eq(view.labels[3].icon.texture, 505) end
    s.bagNames[1], s.bagIcons[1] = "Silk Pack", 102
    s.fire("BAG_CONTAINER_UPDATE")
    s.tick()
    eq(first.label.text, "Silk Pack")
    eq(first.icon.texture, 102)
    s.bagIcons[1] = nil
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(first.icon:IsVisible(), false)
    eq(first.label.point[2], 0)
    s.bagIcons[1] = 102
    s.fire("ITEM_DATA_LOAD_RESULT")
    s.tick()
    eq(first.icon:IsVisible(), true)
    eq(first.icon.texture, 102)
    eq(tile.number.text, "+1")
    eq(tiles[2].number.text, "+2")
    eq(tile.point[5], b[2].point[5])
    eq(tiles[2].point[5], a[1].point[5])
    if reagents then eq(tiles[3].number.text, "+1") end
    core.Widgets.ApplyFont("test.ttf", 20)
    eq(tile.number:GetUnboundedStringWidth() <= tile:GetWidth()-2, true)
    eq(tile.number.fontPath, "test.ttf")
    core.Undo()
    s.click(bags.L.regular)
    s.tick()
    eq(tile.number.text, "+3")
    eq(view.labels[2]:IsVisible(), false)
    eq(view.labels[2].icon:IsVisible(), false)
    if reagents then eq(first.icon.texture, 505) else eq(first:IsVisible(), false) end
    eq(a[2]:IsShown(), false)
    eq(a[1]:IsShown(), true)
    eq(b[2]:IsShown(), true)
    eq(view.count:IsShown(), false)

    s.cursor = "item"
    s.fire("CURSOR_CHANGED")
    s.tick()
    eq(a[2]:IsShown(), true)
    for _, t in ipairs(tiles) do eq(t:IsShown(), false) end
    s.cursor = nil
    s.fire("CURSOR_CHANGED")
    s.tick()
    s.click(bags.L.nothing)
    s.tick()
    eq(a[2]:IsShown(), false)
    for _, t in ipairs(tiles) do eq(t:IsShown(), false) end
    s.item(2, 401, 1, 15)
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(a[2]:IsShown(), true)
    eq(a[2].icon:IsShown(), true)
    eq(a[2].children[5]:IsShown(), false)
    core.Edit(bags, "account", "empty", "slots")
    s.tick()
    eq(a[3].icon:IsShown(), false)
    core.Edit(bags, "account", "hideUpgrade", false)
    s.tick()
    eq(host.AddSlotsButton:IsShown(), true)
    eq(box:GetWidth(), host:GetWidth()-88)
    eq(a[4]:IsShown(), true)
end
