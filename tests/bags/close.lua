return function(newClient, eq, forever)
    local s = newClient()
    local g, ring = s.env, s.keyring()
    local host = g.ContainerFrameCombinedBags
    s.keysEnabled, s.showKeys = true, true
    local keys = s.addBag(-1, 4)
    s.contents[-1][1] = { itemID = 800 }
    s.addBag(0, 4)
    if not forever then s.addBag(5, 2) end
    local _, bags = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    g.OpenAllBags()
    g.ToggleBag(-1)
    s.tick()
    local flashes = 0
    for _, frame in ipairs({ host, ring, g.ContainerFrame6 }) do
        frame.Bg:HookScript("OnShow", function() flashes = flashes + 1 end)
    end
    host:Hide()
    -- Blizzard is still counting open containers until ToggleAllBags returns.
    eq(ring:IsShown(), true)
    eq(ring.Bg:IsVisible(), false)
    eq(keys[1]:IsVisible(), false)
    if not forever then eq(g.ContainerFrame6.Bg:IsVisible(), false) end
    eq(host.Bg:IsShown(), false)
    host:Show() -- reopening before the timer cancels the close
    s.tick()
    eq(keys[1]:IsVisible(), true)
    eq(ring:IsShown(), true)
    eq(flashes, 0)
    host:Hide()
    s.tick()
    eq(ring:IsShown(), false)
    eq(ring.Bg:IsShown(), true)
    eq(host.Bg:IsShown(), true)
    eq(flashes, 0)
    g.OpenAllBags()
    g.ToggleBag(-1)
    s.tick()
    flashes = 0
    bags.View.panel.close.handlers.OnClick(bags.View.panel.close)
    eq(ring.Bg:IsVisible(), false)
    s.tick()
    eq(ring:IsShown(), false)
    eq(flashes, 0)
    eq(#s.errors, 0)
end
