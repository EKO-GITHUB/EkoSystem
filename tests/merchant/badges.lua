local junkBadge = dofile("tests/merchant/fixtures/junk_badge.lua")

return function(s, eq, E, M, buttons, extra)
    local g, R = s.env, M.Rules
    local host, button = g.ContainerFrameCombinedBags, buttons[1]
    local item, other = s.slots[1], s.slots[2]
    s.key("J")
    eq(s.messages[1]:find(item.hyperlink .. " was set as junk", 1, true) ~= nil, true)
    eq(R.get(200), "sell")
    local badge = junkBadge(button)
    eq(badge:IsVisible(), true)
    item.hyperlink = "|cffa335ee|Hitem:200:0:0:0|h[Charm]|h|r"
    s.prices[item.hyperlink] = 7
    item.isFiltered = true
    host:UpdateSearchResults()
    eq(badge:IsVisible(), false)
    s.key("J")
    eq(R.get(200), "sell")
    item.isFiltered = false
    host:UpdateSearchResults()
    eq(badge:IsVisible(), true)
    s.key("J")
    eq(R.get(200), nil)
    eq(s.messages[2]:find(item.hyperlink .. " was set as NOT junk", 1, true) ~= nil, true)
    eq(badge:IsVisible(), false)

    -- Bag data can change before Blizzard repaints the button.
    s.slots[1] = other
    s.key("J")
    s.fire("BAG_UPDATE_DELAYED")
    eq(badge:IsVisible(), true)
    s.key("J")
    eq(R.get(201), nil)
    host:UpdateItems()
    s.key("J")
    eq(R.get(201), "keep")
    eq(badge:IsVisible(), false)
    eq(junkBadge(buttons[2]):IsVisible(), false)
    if extra then eq(junkBadge(extra):IsVisible(), false) end
    E.Undo()
    eq(badge:IsVisible(), true)
    local id = button.GetID
    button.GetID = function() return 2 end
    s.key("J")
    eq(R.get(201), nil)
    button.GetID = id
    table.remove(host.buttons, 1)
    s.key("J")
    eq(R.get(201), nil)
    host:UpdateItemSlots()
    eq(badge:IsVisible(), false)
    table.insert(host.buttons, 1, button)
    s.slots[1] = item
    host:UpdateItems()
    eq(badge:IsVisible(), false)
    for quality = 1, 8 do
        item.quality = quality
        s.key("J")
        eq(R.get(200), "sell")
        eq(junkBadge(button), badge)
        s.key("J")
        eq(R.get(200), nil)
    end
    if extra then
        s.mouseFocus = extra
        s.key("J")
        eq(R.get(201), "keep")
        E.Undo()
    end
end
