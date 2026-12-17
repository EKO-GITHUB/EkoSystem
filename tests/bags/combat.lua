return function(newClient, eq, forever)
    local s = newClient()
    local g = s.env
    local host = g.ContainerFrameCombinedBags
    local slots = s.addBag(0, 3)
    local reagents
    if not forever then reagents = s.addBag(5, 2) end
    s.item(1, 100, 1, 20)
    local core, bags = s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    core.Edit(bags, "account", "columns", 6)
    local view = bags.View.panel
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    g.ContainerFrame_GenerateFrame(host)
    eq(view:IsVisible(), true)
    eq(host:GetWidth(), 284)
    s.tick()
    eq(slots[1].point[1], "TOPLEFT")
    eq(slots[2].icon:IsShown(), false)
    eq(s.sorts, 0)
    if reagents then
        eq(g.ContainerFrame6:IsShown(), true)
        eq(s.opens[5], 1)
        eq(reagents[1].point[2], host)
    end
    s.item(2, 101, 1, 30)
    host:UpdateFrameSize()
    host:UpdateItemLayout()
    s.fire("BAG_CONTAINER_UPDATE")
    s.tick()
    eq(host:GetWidth(), 284)
    eq(slots[2].point[4], 60)
    eq(slots[2].icon:IsShown(), true)
    eq(view.count.text, bags.L.free:format(reagents and 3 or 1, reagents and 5 or 3))
    if reagents then
        -- ToggleBackpack_Combined only hides the combined parent. Extra slots
        -- live on another render tree and must not float over the world.
        host:Hide()
        eq(reagents[1]:IsVisible(), false)
        g.ContainerFrame_GenerateFrame(host)
        eq(reagents[1]:IsVisible(), true)
        eq(reagents[1].point[2], host)
        s.tick()
        eq(g.ContainerFrame6:IsVisible(), true)
        host:Hide()
        s.tick()
        eq(reagents[1]:IsVisible(), false)
        s.combat = false
        s.fire("PLAYER_REGEN_ENABLED")
        eq(g.ContainerFrame6:IsShown(), false)
        eq(s.sorts, 0)
        s.combat = true
        s.fire("PLAYER_REGEN_DISABLED")
    end
    g.CloseAllBags()
    host:Show()
    host:UpdateItemLayout()
    s.tick()
    eq(view:IsVisible(), true)
    eq(slots[1].point[1], "TOPLEFT")
    g.CloseAllBags()
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    s.tick()
    eq(host.Bg:IsShown(), true)
    eq(s.sorts, 0)

    -- Lockdown can start and end between the opening and its queued sort.
    host:Show()
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    s.tick()
    eq(s.sorts, 0)
    eq(view:IsVisible(), true)
    g.CloseAllBags()
    for _, block in ipairs({
        function(value) host.protected = value end,
        function(value) slots[2].restricted = value end,
        function(value) g.BagItemSearchBox.protected = value end,
        function(value) g.issecretvalue = value and function(v) return v == false end or nil end,
    }) do
        s.combat = true
        s.fire("PLAYER_REGEN_DISABLED")
        block(true)
        host:Show()
        host:UpdateFrameSize()
        host:UpdateItemLayout()
        s.tick()
        eq(host:GetWidth(), 430)
        eq(host.Bg:IsShown(), true)
        eq(slots[1].point[1], "BOTTOMRIGHT")
        block(false)
        s.combat = false
        s.fire("PLAYER_REGEN_ENABLED")
        s.tick()
        eq(view:IsVisible(), true)
        eq(host:GetWidth(), 284)
        eq(s.sorts, 0)
        g.CloseAllBags()
        s.tick()
    end
    eq(#s.errors, 0)
end
