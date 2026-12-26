local shop = dofile("tests/merchant/fixtures/restock.lua")

return function(newClient, eq)
    local vendor, list = {}, {}
    for i = 1, 14 do
        vendor[i] = { id = i, name = ("Item %02d"):format(i), price = i, bundle = i == 3 and 5 or 1, stack = i == 4 and 6 or 20 }
        if i <= 12 then list[i] = { id = i, name = vendor[i].name, amount = 10+i } end
    end
    vendor[4].bundle = 4
    local s, g, E, M = shop(newClient, eq, { vendor = vendor, list = list })
    local R, L = s.R, M.L
    local tip = g.GameTooltip
    local function amount(id)
        for _, entry in ipairs(R.items()) do if entry.id == id then return entry.amount end end
    end
    local function wheel(delta) g.EkoMerchantsRestock.view.handlers.OnMouseWheel(g.EkoMerchantsRestock.view, delta) end

    -- Away from a merchant the list stays editable. Open it from settings.
    E.OpenModule(M, M.subpage)
    local options = g.EkoSystemOptions
    s.clickButton(options.rows[M.subpage][2].action)
    local f = g.EkoMerchantsRestock
    eq(f:IsVisible(), true)
    eq(f.list.selected, true)
    eq(f.total:GetText(), L.restockCount:format(12, 40))
    eq(f.scroll.max, 4)
    local rows = f.rows
    eq(rows[1].itemName:GetText(), "Item 01")
    eq(rows[1].amount:GetText(), "11")
    eq(rows[1].carried:GetText(), "0")
    eq(rows[1].result:GetText(), "")
    eq(rows[1].icon.texture, 1001)
    -- Bag changes update the counts while the window is open.
    s.put(0, 1, 1, 7)
    s.fire("BAG_UPDATE_DELAYED")
    eq(rows[1].carried:GetText(), "7")
    eq(f.empty:IsVisible(), false)
    s.clickButton(f.shop)
    eq(f.empty:IsVisible(), true)
    eq(f.empty:GetText(), L.restockAway)
    eq(f.total:GetText(), L.restockCount:format(12, 40))
    eq(f.note:GetText(), L.restockShopNote)
    s.clickButton(f.list)
    eq(f.note:GetText(), L.restockNote)

    -- Enter and leaving the field save. Escape and invalid text restore.
    local field = rows[2].amount
    local function type(box, text)
        box:SetFocus()
        box:SetText(text)
    end
    type(field, "35")
    eq(amount(2), 12)
    field.handlers.OnEnterPressed(field)
    eq(amount(2), 35)
    eq(s.typing, nil)
    E.Undo()
    eq(amount(2), 12)
    eq(field:GetText(), "12")
    type(field, " 40 ")
    rows[3].amount:SetFocus()
    field:ClearFocus()
    eq(amount(2), 12)
    rows[3].amount:ClearFocus()
    type(field, "40")
    field:ClearFocus()
    eq(amount(2), 40)
    type(field, "41")
    field.handlers.OnEscapePressed(field)
    eq(amount(2), 40)
    eq(field:GetText(), "40")
    eq(s.typing, nil)
    local undo = E.undo
    for _, text in ipairs({ "", "0", "-5", "1.5", "abc", "5x", "40" }) do
        type(field, text)
        field.handlers.OnEnterPressed(field)
        eq(amount(2), 40)
        eq(field:GetText(), "40")
    end
    eq(E.undo, undo)

    -- A refresh leaves the text alone. Scrolling saves it for its own item.
    type(field, "50")
    s.put(0, 2, 2, 3)
    s.fire("BAG_UPDATE_DELAYED")
    eq(field:GetText(), "50")
    eq(rows[2].carried:GetText(), "3")
    eq(s.typing, field)
    wheel(-1)
    eq(s.typing, nil)
    eq(amount(2), 50)
    eq(amount(3), 13)
    eq(rows[2].item.id, 3)
    eq(field:GetText(), "13")
    eq(rows[1].amount:GetText(), "50")
    f.scroll:SetValue(0)
    -- An edit elsewhere can move the row. The text is dropped, not carried on.
    type(field, "77")
    eq(R.set(1), true)
    eq(rows[2].item.id, 3)
    eq(s.typing, nil)
    eq(amount(2), 50)
    eq(amount(3), 13)
    eq(field:GetText(), "13")
    E.Undo()
    eq(rows[2].item.id, 2)
    -- Undo while typing on a row that stays keeps the text there.
    eq(R.set(12, 99), true)
    type(field, "51")
    E.Undo()
    eq(amount(12), 22)
    eq(field:GetText(), "51")
    field.handlers.OnEnterPressed(field)
    eq(amount(2), 51)
    -- Switching tabs and closing leave the field too.
    type(field, "52")
    s.clickButton(f.shop)
    eq(amount(2), 52)
    s.clickButton(f.list)
    type(field, "53")
    s.clickButton(f.close)
    eq(f:IsVisible(), false)
    eq(amount(2), 53)
    M.RestockList.open()
    eq(f.scroll:GetValue(), 0)

    -- Remove acts on the pressed item only. A typed amount is saved first,
    -- so Undo restores the removed item.
    local remove = rows[1].action
    eq(remove.label:GetText(), L.restockRemove)
    s.mouseDown(remove)
    wheel(-1)
    remove.handlers.OnClick(remove, "LeftButton", false)
    eq(#R.items(), 12)
    f.scroll:SetValue(0)
    s.mouseDown(remove)
    remove.handlers.OnLeave(remove)
    remove.handlers.OnClick(remove, "LeftButton", false)
    s.mouseDown(remove, "RightButton")
    remove.handlers.OnClick(remove, "RightButton", false)
    eq(#R.items(), 12)
    s.mouseDown(remove)
    s.fire("BAG_UPDATE_DELAYED")
    type(rows[4].amount, "64")
    remove.handlers.OnClick(remove, "LeftButton", false)
    eq(#R.items(), 11)
    eq(amount(1), nil)
    eq(amount(4), 64)
    E.Undo()
    eq(amount(1), 11)
    eq(amount(4), 64)
    -- The tooltip names the item in full and follows the scroll.
    rows[1].handlers.OnEnter(rows[1])
    eq(tip.text, "Item 01")
    eq(tip.hint, "#1")
    wheel(-1)
    eq(tip.text, "Item 02")
    rows[1].handlers.OnLeave(rows[1])
    f.scroll:SetValue(4)
    eq(rows[8].item.id, 12)
    f.scroll:SetValue(0)

    -- At a merchant each row says what would be bought or why not.
    s.stock[5].numAvailable = 0
    s.stock[6].hasExtendedCost, s.stock[6].costs = true, { { 201, 1, "item:9" } }
    s.goods["item:7"].quality = 0
    table.remove(s.stock, 8)
    s.put(0, 3, 9, 19)
    s.open()
    eq(rows[1].result:GetText(), L.restockBuy:format(4, "4"))
    eq(rows[2].result:GetText(), L.restockBuy:format(50, "100"))
    eq(rows[3].result:GetText(), L.restockBuy:format(10, "6"))
    eq(rows[4].result:GetText(), L.restockBuy:format(64, "64"))
    eq(rows[5].result:GetText(), L.soldOut)
    eq(rows[6].result:GetText(), L.restockSpecial)
    eq(rows[7].result:GetText(), L.restockJunk)
    eq(rows[8].result:GetText(), L.restockAbsent)
    wheel(-1)
    eq(rows[8].item.id, 9)
    eq(rows[8].result:GetText(), L.restockFull)
    rows[8].handlers.OnEnter(rows[8])
    eq(tip.hint, "#9   ·   " .. L.restockFull)
    rows[8].handlers.OnLeave(rows[8])
    f.scroll:SetValue(0)
    type(field, "4")
    field.handlers.OnEnterPressed(field)
    eq(rows[2].result:GetText(), L.restockBuy:format(1, "2"))
    type(rows[3].amount, "4")
    rows[3].amount.handlers.OnEnterPressed(rows[3].amount)
    eq(rows[3].result:GetText(), L.restockBundle:format(5))

    -- One click adds or removes an offer. It starts with one full stack in
    -- whole bundles and at least one bundle.
    s.clickButton(f.shop)
    eq(f.note:GetText(), L.restockShopNote)
    local function offer(id)
        for i, row in ipairs(rows) do if row:IsVisible() and row.item.id == id then return row, i end end
    end
    eq(offer(6), nil)
    eq(offer(7), nil)
    eq(rows[3].result:GetText(), "×5   ·   3")
    eq(rows[1].result:GetText(), "1")
    eq(rows[1].amount:IsVisible(), false)
    eq(rows[1].carried:IsVisible(), false)
    eq(rows[1].icon.texture, 501)
    local row = offer(4)
    eq(row.action.label:GetText(), L.restockRemove)
    s.clickButton(row.action)
    eq(amount(4), nil)
    eq(row.action.label:GetText(), L.restockAdd)
    s.clickButton(row.action)
    eq(amount(4), 4)
    row = offer(3)
    s.clickButton(row.action)
    s.clickButton(row.action)
    eq(amount(3), 20)
    f.scroll:SetValue(99)
    row = offer(14)
    s.clickButton(row.action)
    eq(amount(14), 20)
    eq(f.scroll:GetValue(), f.scroll.max)
    s.stock[13].stackCount = 25
    s.stock[13].max = 100
    s.fire("MERCHANT_UPDATE")
    s.clickButton(row.action)
    s.clickButton(row.action)
    eq(amount(14), 25)
    -- An offer that moves under a pressed button is not added in its place.
    f.scroll:SetValue(0)
    row = rows[1]
    s.clickButton(row.action)
    eq(amount(1), nil)
    s.mouseDown(row.action)
    table.remove(s.stock, 1)
    s.fire("MERCHANT_UPDATE")
    eq(row.item.id, 2)
    row.action.handlers.OnClick(row.action, "LeftButton", false)
    eq(amount(1), nil)
    eq(amount(2), 4)
    -- A full list accepts nothing more and says why.
    for id = 101, 140 do R.set(id, 1, "Item " .. id) end
    eq(#R.items(), 40)
    R.set(2)
    R.set(141, 1, "Item 141")
    eq(f.note:GetText(), L.restockLimit)
    eq(row.action.label:GetText(), L.restockAdd)
    eq(row.action:IsEnabled(), false)
    s.clickButton(row.action)
    eq(amount(2), nil)

    -- The secondary button beside the merchant toggles the window.
    s.clickButton(R.open)
    eq(f:IsVisible(), false)
    s.clickButton(R.open)
    eq(f:IsVisible(), true)
    eq(f.list.selected, true)
    s.close()
    eq(f:IsVisible(), true)
    eq(rows[1].result:GetText(), "")
    -- Combat closes it and nothing opens it until combat ends.
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(f:IsVisible(), false)
    M.RestockList.open()
    eq(f:IsVisible(), false)
    eq(s.messages[#s.messages]:find(E.L.locked, 1, true) ~= nil, true)
    s.combat = false
    M.RestockList.open()
    eq(f:IsVisible(), true)
    E.Edit(M, "account", "restock", false)
    eq(f:IsVisible(), false)
    eq(next(R.events), nil)
    E.Undo()
    -- An empty list starts on the shop's offers.
    E.Edit(M, "character", "restockItems", nil)
    s.open()
    s.clickButton(R.open)
    eq(f.shop.selected, true)
    s.clickButton(f.list)
    eq(f.empty:GetText(), L.restockEmpty)
    s.stock = {}
    s.fire("MERCHANT_UPDATE")
    s.clickButton(f.shop)
    eq(f.empty:GetText(), L.restockNone)
    eq(#s.requests, 0)
    eq(#s.sold, 0)
    eq(#s.errors, 0)
    eq(#E.Diagnostics.List(), 0)
end
