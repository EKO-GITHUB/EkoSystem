return function(newClient, eq, forever)
    local s = newClient()
    local g, ring = s.env, s.keyring()
    local host = g.ContainerFrameCombinedBags
    g.UIParent:SetSize(800, 600)
    s.keysEnabled, s.showKeys = true, true
    s.addBag(-1, 4)
    s.contents[-1][1] = { itemID = 200 }
    s.addBag(0, 24)
    for i = 1, 4 do s.addBag(i, 30) end
    if not forever then s.addBag(5, 28) end
    local core, bags = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    core.Edit(bags, "account", "columns", 6)
    g.OpenAllBags()
    g.ToggleBag(-1)
    s.tick()
    eq(host:GetWidth(), 6*42+32)
    eq(host:GetHeight()*host:GetScale() <= 600-85, true)
    eq(ring:GetScale(), host:GetScale())
    if not forever then eq(g.ContainerFrame6:GetScale(), host:GetScale()) end
    core.Edit(bags, "account", "columns", 20)
    s.tick()
    eq(host:GetWidth(), 20*42+32)
    eq(host:GetWidth()*host:GetScale() <= 800-10, true)
    eq(ring:GetScale(), host:GetScale())
    g.UIParent:SetSize(1920, 1080)
    s.fire("UI_SCALE_CHANGED")
    s.tick()
    eq(host:GetScale(), 1)
    eq(ring:GetScale(), 1)
    g.UIParent:SetSize(800, 600)
    g.issecretvalue = function(value) return value == 790 end
    s.fire("DISPLAY_SIZE_CHANGED")
    s.tick()
    eq(host:GetScale(), 1)
    g.issecretvalue = nil
    s.fire("DISPLAY_SIZE_CHANGED")
    s.tick()
    eq(host:GetScale() < 1, true)
    host:Hide()
    s.tick()
    eq(host:GetScale(), 1)
    eq(ring:GetScale(), 1)
    eq(#s.errors, 0)
end
