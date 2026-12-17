return function(s, eq, E, B)
    local g, I = s.env, B.Inventory
    local bag = g.ContainerFrameCombinedBags
    bag:Show()
    s.tick()
    local manual = B.View.panel.sort
    eq(manual:IsVisible(), false)
    eq(g.BagItemAutoSortButton:IsMouseEnabled(), false)
    manual.handlers.OnClick(manual)
    eq(s.sorts, 1)
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(s.sorts, 1)
    bag:Hide()
    bag:Show()
    bag:Hide()
    s.tick()
    eq(s.sorts, 1)
    for _, frame in ipairs({ g.TradeFrame, g.MerchantFrame, g.BankFrame }) do
        bag:Show()
        frame:Show()
        s.tick()
        eq(I.sort(), false)
        frame:Hide()
        bag:Hide()
    end
    s.cursor = "item"
    eq(I.sort(), false)
    s.cursor = nil
    s.combat = true
    bag:Show()
    s.combat = false
    s.tick()
    eq(s.sorts, 1)
    bag:Hide()

    E.Edit(B, "account", "sort", false)
    bag:Show()
    s.tick()
    eq(s.sorts, 1)
    eq(manual:IsVisible(), true)
    eq(manual.glyph.texture, E.Widgets.sheet)
    eq(-manual.point[3] > -B.View.panel.footerRule.point[3], true)
    manual.handlers.OnEnter(manual)
    eq(g.GameTooltip.text, B.L.sortNow)
    manual.handlers.OnLeave(manual)
    s.cursor = "item"
    manual.handlers.OnClick(manual)
    eq(s.sorts, 1)
    s.cursor = nil
    manual.handlers.OnClick(manual)
    eq(s.sorts, 2)
    E.Edit(B, "character", "sort", true)
    manual.handlers.OnClick(manual) -- old button while the redraw is queued
    s.tick()
    eq(manual:IsVisible(), false)
    eq(s.sorts, 2)
    E.Edit(B, "character", "sort", nil)
    s.tick()
    eq(manual:IsVisible(), true)
end
