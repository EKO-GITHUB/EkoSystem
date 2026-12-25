local stock = dofile("tests/merchant/fixtures/stock.lua")

return function(newClient, eq)
    local s = newClient()
    local g = s.env
    local host = stock(s, eq)
    local target = s.stock[27]
    target.stackCount, target.hasExtendedCost = 5, true
    target.costs = { {201, 2, nil, "Tokens"} }
    local E, _, M = s.load(false, "EkoBags")
    s.fire("PLAYER_LOGIN")
    s.open()
    local f, actions = M.Shop.view, s.actionsTaken
    local row, side = f.cells[1], f.cells[4]
    local split = g.StackSplitFrame
    f.scroll:SetValue(9)
    s.use(side)
    eq(actions[1].index, 22)
    eq(actions[1].action, "RightButton")
    eq(actions[1].link, "item:122")
    -- A press cannot migrate to a different match or price before release.
    s.mouseDown(side, "RightButton")
    f.list.handlers.OnMouseWheel(f.list, -1)
    side.handlers.OnClick(side, "RightButton")
    s.mouseDown(side, "RightButton")
    s.stock[24].price = 50
    side.handlers.OnClick(side, "RightButton")
    s.use(side)
    eq(#actions, 1)
    s.fire("MERCHANT_UPDATE")
    s.modified = "link"
    s.use(side, "LeftButton")
    eq(actions[2].index, 24)
    eq(actions[2].action, "modified")
    s.modified = "split"
    s.use(side, "LeftButton")
    eq(split.owner, side)
    eq(split:IsShown(), true)
    f.search:SetText("Blade 27")
    eq(split:IsShown(), false)
    side.SplitStack(side, 10)
    eq(#actions, 3)
    eq(row:GetID(), 27)
    eq(row.count, 5)
    eq(row.price, 1027)
    eq(row.extendedCost, true)
    s.use(row, "LeftButton")
    eq(split:IsVisible(), true)
    target.costs[1][2] = 4
    split:Hide()
    row.SplitStack(row, 10)
    eq(#actions, 4)
    s.fire("MERCHANT_UPDATE")
    s.use(row, "LeftButton")
    g.MerchantFrame_UpdateMerchantInfo()
    eq(split:IsShown(), true)
    split:Hide()
    row.SplitStack(row, 10)
    eq(actions[6].index, 27)
    eq(actions[6].amount, 10)
    eq(host.itemIndex, 27)
    eq(host.count, 10)
    eq(s.popup, "CONFIRM_PURCHASE_TOKEN_ITEM")
    row.SplitStack(row, 10)
    s.modified = nil
    f.search:SetText("")
    s.use(row)
    eq(#actions, 6)
    eq(host.itemIndex, 27)
    eq(s.popup, "CONFIRM_PURCHASE_TOKEN_ITEM")
    -- A change outside the visible slice invalidates the shared popup index.
    target.costs[1][4] = "Other tokens"
    s.fire("MERCHANT_FILTER_ITEM_UPDATE")
    eq(s.popup, nil)
    target.costs[1][4] = "Tokens"
    f.search:SetText("Blade 27")
    s.dialog = "CONFIRM_PURCHASE_ITEM_DELAYED"
    s.use(row)
    eq(s.popup, s.dialog)
    target.id = 420
    s.fire("MERCHANT_UPDATE")
    eq(s.popup, nil)
    target.hasExtendedCost, target.final = false, true
    s.dialog = "CONFIRM_PURCHASE_NONREFUNDABLE_ITEM"
    s.fire("MERCHANT_UPDATE")
    s.use(row)
    eq(row.showNonrefundablePrompt, true)
    eq(s.popup, s.dialog)
    host.selectedTab = 2
    g.MerchantFrame_UpdateBuybackInfo()
    eq(s.popup, nil)
    host.selectedTab = 1
    s.stock[1].price = 1500000
    g.MerchantFrame_UpdateMerchantInfo()
    s.use(row)
    eq(s.popup, "CONFIRM_HIGH_COST_ITEM")
    eq(host.itemIndex, 1)
    s.stock[1].link = "item:101:1"
    s.fire("MERCHANT_UPDATE")
    eq(s.popup, nil)
    s.stock[2].id, s.stock[2].link, s.stock[2].currencyID = nil, nil, 90
    s.fire("MERCHANT_UPDATE")
    s.mouseDown(f.cells[2], "RightButton")
    s.stock[2].currencyID = 92
    f.cells[2].handlers.OnClick(f.cells[2], "RightButton")
    eq(#actions, 9)
    target.hasExtendedCost = true
    s.fire("MERCHANT_UPDATE")
    f.search:SetText("Blade 27")
    s.mouseDown(row, "LeftButton")
    row.handlers.OnDragStart(row)
    row.handlers.OnClick(row, "LeftButton")
    eq(#actions, 10)
    eq(host.extendedCost, row)
    eq(s.slot, 27)
    f.search:SetText("")
    eq(s.cursor, nil)
    f.search:SetText("Blade 27")
    s.use(row, "LeftButton")
    g.ClearCursor()
    g.MerchantFrame_ConfirmExtendedItemCost(host.extendedCost)
    eq(host.itemIndex, 27)
    eq(s.popup, s.dialog)
    target.price = 77
    s.fire("MERCHANT_UPDATE")
    eq(s.popup, nil)
    -- Reusing any of the twelve cells cancels its pickup and pending press.
    f.search:SetText("")
    s.fire("MERCHANT_UPDATE")
    for i, cell in ipairs(f.cells) do
        f.scroll:SetValue(0)
        s.mouseDown(cell, "LeftButton")
        cell.handlers.OnDragStart(cell)
        eq(actions[11+i].index, i)
        eq(s.cursor, "merchant")
        eq(s.slot, i)
        f.list.handlers.OnMouseWheel(f.list, -1)
        eq(s.cursor, nil)
        eq(cell:GetID(), i+2)
        s.mouseDown(cell, "RightButton")
        f.list.handlers.OnMouseWheel(f.list, -1)
        cell.handlers.OnClick(cell, "RightButton")
        cell.handlers.OnDragStart(cell)
        eq(#actions, 11+i)
    end
    f.search:SetText("Blade 27")
    s.cursor, s.slot = "item", 1
    s.use(row, "LeftButton")
    f.search:SetText("")
    eq(s.cursor, "item")
    g.ClearCursor()
    s.repair = true
    s.use(row)
    s.repair = false
    s.merchant = false
    s.use(row)
    eq(#actions, 23)
    eq(#s.sold, 0)
    eq(#E.Diagnostics.List(), 0)
end
