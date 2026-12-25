return function(newClient, eq, forever)
    local s = newClient()
    local g = s.env
    local host, box = g.ContainerFrameCombinedBags, g.BagItemSearchBox
    local slots = s.addBag(0, 8)
    if not forever then s.addBag(5, 2) end
    s.item(1, 100, 1, 20)
    local core, bags = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    core.Edit(bags, "account", "mode", "separate")
    host:Show()
    s.tick()
    local view = bags.View.panel
    local label = view.labels[1]
    local first, empty, search, footer = slots[1].point, slots[2].point, box.point, view.footerRule.point
    local heading, title = label.point, label.label.point
    local frames = #s.frames
    local enumerations, enumerate = 0, host.EnumerateValidItems
    function host:EnumerateValidItems()
        enumerations = enumerations + 1
        return enumerate(self)
    end
    for _, event in ipairs({ "BAG_UPDATE_COOLDOWN", "ITEM_DATA_LOAD_RESULT", "INVENTORY_SEARCH_UPDATE" }) do
        slots[2].icon:Show()
        s.fire(event)
        s.tick()
        eq(slots[2].icon:IsShown(), false)
        eq(slots[2].point, empty)
    end
    s.cursor = "item"
    s.fire("CURSOR_CHANGED")
    s.tick()
    eq(enumerations, 0)
    s.cursor = nil
    s.fire("CURSOR_CHANGED")
    s.item(2, 101, 1, 30)
    s.fire("BAG_UPDATE_COOLDOWN")
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(slots[2].icon:IsShown(), true)
    s.slots[2], s.slots[1] = s.slots[1], s.slots[2]
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(slots[1].point, first)
    eq(slots[2].point, empty)
    eq(box.point, search)
    eq(view.footerRule.point, footer)
    eq(label.point, heading)
    eq(label.label.point, title)
    eq(#s.frames, frames)
    eq(s.sorts, 1)

    -- The native updater runs its own pass after the bag event. Repair it before paint.
    host:UpdateSearchBox()
    eq(box.point[4], 36)
    eq(box:GetWidth(), host:GetWidth()-52)
    host:UpdateItems()
    eq(slots[3].icon:IsShown(), false)
    eq(slots[1].point, first)
    host:UpdateFrameSize()
    host:UpdateItemLayout()
    g.UpdateContainerFrameAnchors()
    eq(slots[1].point[1], "TOPLEFT")
    eq(host:GetWidth(), 452)
    eq(s.sorts, 1)
    -- If only one anchor was displaced, leave its neighbors untouched.
    first = slots[1].point
    slots[2]:SetPoint("BOTTOMRIGHT", 0, 0)
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(slots[1].point, first)
    eq(slots[2].point[1], "TOPLEFT")
    bags:Disable()
    host:UpdateSearchBox()
    host:UpdateItems()
    g.UpdateContainerFrameAnchors()
    eq(box.point[4], 62)
    eq(slots[3].icon:IsShown(), true)
    eq(slots[1].point[1], "BOTTOMRIGHT")
    eq(#s.errors, 0)
end
