return function(newClient, eq)
    local s = newClient()
    local host = s.env.ContainerFrameCombinedBags
    local items = s.addBag(0, 11)
    for i = 1, 10 do s.item(i, i, 1, 10) end
    local core, bags = s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    core.Edit(bags, "account", "empty", "summary")
    host:Show()
    s.tick()
    local gear = bags.View.panel.settings
    eq(s.env.EkoSystemOptions, nil)
    gear.handlers.OnClick(gear)
    eq(s.env.EkoSystemOptions.tabs.EkoBags.selected, true)
    local tile = bags.View.panel.summaries[1]
    eq(tile.point[4], 18)
    eq(tile.point[5], items[1].point[5]-42)
    eq(tile.number.text, "+1")
    tile.handlers.OnEnter(tile)
    s.item(11, 11, 1, 10)
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(tile:IsVisible(), false)
    eq(s.env.GameTooltip:IsShown(), false)
    eq(#s.errors, 0)
end
