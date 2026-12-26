local shop = dofile("tests/merchant/fixtures/restock.lua")

return function(newClient, eq)
    local s, g, E, M = shop(newClient, eq, { settings = {}, vendor = {
        { id = 1, name = "Rune of Teleportation", price = 1000, stack = 200, bundle = 20 },
        { id = 2, name = "Rough Arrow", price = 9999, stack = 200, bundle = 200 },
        { id = 3, name = "Bread", price = 100 }, { id = 4, name = "Water", left = 0 },
        { id = 5, name = "Badge", offer = { isPurchasable = false } }, { id = 6, name = "Gray", quality = 0 },
        { id = 7, name = "Salt" }, { id = 8, name = "Milk", bundle = 5 },
    } })
    local L, R, W = M.L, s.R, E.Widgets

    -- The first page keeps its rows and headings. Restock has its own page.
    E.OpenModule(M)
    W.ApplyFont(nil, 20)
    local f = g.EkoSystemOptions
    local first, second = f.pageTabs[1], f.pageTabs[2]
    local function fits(label, limit)
        eq(label:GetUnboundedStringWidth() <= (limit or label:GetWidth()), true)
        eq(label.fontSize >= 12, true)
    end
    eq(#f.rows.EkoMerchants, 9)
    eq(f.scopeLabel:IsVisible(), false)
    eq(first.selected, true)
    for _, size in ipairs({ 12, 15, 20 }) do
        W.ApplyFont(nil, size)
        for i, tab in ipairs({ first, second }) do
            eq(tab:IsVisible(), true)
            eq(tab.label:GetText(), i == 1 and L.merchantPage or L.restockPage)
            fits(tab.label)
        end
    end
    s.clickButton(second)
    local rows = f.rows[M.subpage]
    eq(#rows, 2)
    eq(f.rows.EkoMerchants[1]:IsVisible(), false)
    eq(rows[1].section.label:GetText(), L.restockPage)
    eq(f.hint:GetText(), L.restockHint)
    for _, row in ipairs(rows) do
        fits(row.title)
        eq(row:IsVisible(), true)
    end
    for _, text in ipairs({ L.restockHint, L.restockListHint, L.conflict:format("OneForAll", L.restock) }) do
        f.hint:SetText(text)
        eq(f.hint:GetStringHeight() <= f.hint:GetHeight(), true)
    end
    -- The list needs the switch, on either scope and for this character.
    local edit = rows[2].action
    eq(rows[2].child ~= nil, true)
    eq(edit.label:GetText(), L.restockEdit)
    fits(edit.label)
    eq(rows[1].value, false)
    eq(edit:IsEnabled(), false)
    s.clickButton(rows[1].toggle)
    eq(M.settings.restock, true)
    eq(edit:IsEnabled(), true)
    s.click(E.L.character)
    s.clickButton(rows[1].toggle)
    eq(M.settings.restock, false)
    eq(rows[1].path:IsVisible(), true)
    eq(edit:IsEnabled(), false)
    s.clickButton(rows[1].reset)
    eq(M.settings.restock, true)
    -- Search finds both rows on the second page and the old ones on the first.
    for key, label in pairs({ restock = L.restock, restockList = L.restockEdit }) do
        f.search:SetText("EkoMerchants " .. label)
        local found
        for _, button in ipairs(f.results) do
            if button:IsVisible() and button.result.key == key then found = button end
        end
        eq(found.result.subpage, M.subpage)
        eq(found.label:GetText():find(L.restockPage, 1, true) ~= nil, true)
        s.clickButton(found)
        eq(second.selected, true)
        eq(rows[key == "restock" and 1 or 2].focus:IsVisible(), true)
        eq(g.EkoMerchantsRestock, nil)
    end
    f.search:SetText("EkoMerchants " .. L.known)
    f.search.handlers.OnEnterPressed(f.search)
    eq(first.selected, true)
    eq(f.rows.EkoMerchants[9].focus:IsVisible(), true)
    s.clickButton(f.close)

    -- Fill the window with every kind of result, the longest amounts first.
    for id, amount in ipairs({ 9980, 9999, 20, 20, 20, 20, 20, 24 }) do
        eq(R.set(id, amount, s.stock[id].name), true)
    end
    R.set(9, 9999, string.rep("Ünverkäuflich ", 8))
    s.money = 999999999
    s.bag(1, 200)
    for i = 1, 5 do s.put(1, i, 7, 4) end
    s.put(1, 6, 8, 20)
    s.open()
    s.clickButton(R.open)
    local panel = g.EkoMerchantsRestock
    local function inside(region, parent)
        eq(region.point[2] >= 0 and region.point[2]+region:GetWidth() <= parent:GetWidth(), true)
        eq(-region.point[3]+region:GetHeight() <= parent:GetHeight(), true)
    end
    local function captions()
        eq(R.button.label:GetStringHeight() <= R.button:GetHeight(), true)
        eq(R.button.label:IsVisible(), true)
    end
    for _, size in ipairs({ 12, 15, 20 }) do
        W.ApplyFont(nil, size)
        fits(panel.title)
        eq(panel.title.point[2]+panel.title:GetWidth() < panel.total.point[2], true)
        fits(panel.total)
        for _, tab in ipairs({ panel.shop, panel.list }) do
            s.clickButton(tab)
            fits(tab.label)
            for _, region in ipairs({ panel.total, panel.view, panel.note, panel.list, panel.shop }) do inside(region, panel) end
            eq(-panel.view.point[3]+panel.view:GetHeight() < -panel.note.point[3], true)
            for _, heading in ipairs({ panel.carried, panel.amount, panel.result }) do
                if heading:IsVisible() then fits(heading) end
            end
            for _, text in ipairs({ L.restockNote, L.restockShopNote, L.restockLimit, L.restocking:format(999, 999), E.L.unavailable }) do
                panel.note:SetText(text)
                eq(panel.note:GetStringHeight() <= panel.note:GetHeight(), true)
            end
            for _, text in ipairs({ L.restockEmpty, L.restockAway, L.restockNone }) do
                panel.empty:SetText(text)
                eq(panel.empty:GetStringHeight() <= panel.empty:GetHeight(), true)
            end
            for offset = 0, panel.scroll.max do
                panel.scroll:SetValue(offset)
                for _, row in ipairs(panel.rows) do
                    if row:IsVisible() then
                        local list = panel.list.selected
                        local right = row.itemName.point[2]+row.itemName:GetWidth()
                        for _, region in ipairs(list and { row.carried, row.amount, row.result, row.action } or { row.result, row.action }) do
                            eq(region:IsVisible(), true)
                            eq(region.point[2] >= right, true)
                            right = region.point[2]+region:GetWidth()
                        end
                        eq(right < panel.view:GetWidth()-panel.scroll:GetWidth()-2, true)
                        fits(row.result)
                        fits(row.action.label)
                        if list then
                            fits(row.carried)
                            eq(row.amount:GetUnboundedStringWidth()+20 <= row.amount:GetWidth(), true)
                        end
                        eq(row.itemName.wordWrap, false)
                    end
                end
            end
            panel.scroll:SetValue(0)
        end
        -- Each state of the button fits its two lines, with the full total.
        fits(R.open.label)
        eq(R.open.label:GetText(), L.restockList)
        eq(R.evaluate().state, "ready")
        captions()
        eq(s.text():find(tostring(R.evaluate().total), 1, true) ~= nil, true)
        s.money = 0
        s.fire("PLAYER_MONEY")
        captions()
        s.money, s.sizes[0], s.sizes[1] = 999999999, 1, 6
        s.fire("PLAYER_MONEY")
        eq(R.evaluate().state, "room")
        captions()
        s.sizes[0], s.sizes[1] = 24, 200
        s.popup = "CONFIRM_HIGH_COST_ITEM"
        s.fire("PLAYER_MONEY")
        eq(s.text(), L.restockBusy)
        captions()
        s.popup = nil
        for _, text in ipairs({ L.restockOne:format("9999999"), L.restockMany:format(40, "9999999"), L.restockDone,
            L.restockIdle, L.restockPending, L.restockLoading, L.restocking:format(999, 999), E.L.unavailable }) do
            R.button.label:SetText(text)
            captions()
        end
        s.fire("PLAYER_MONEY")
    end
    -- A long name shows in full on hover.
    panel.scroll:SetValue(99)
    local last = panel.rows[8]
    last.handlers.OnEnter(last)
    eq(g.GameTooltip.text, last.item.name)
    s.clickButton(panel.close)

    -- Buy what the button says and nothing else, in every language.
    local plan = R.evaluate()
    s.buy()
    s.run(#plan.requests)
    local _, total = s.log()
    eq(total, plan.total)
    eq(s.messages[#s.messages]:find(L.restockCheck:format(tostring(total)), 1, true) ~= nil, true)
    for _, row in ipairs(s.requests) do eq(row.id <= 3, true) end
    s.arrive()
    eq(s.carried(1), 9980)
    eq(s.carried(2), 9800)
    eq(s.carried(3), 20)
    eq(#s.errors, 0)
    eq(#E.Diagnostics.List(), 0)
end
