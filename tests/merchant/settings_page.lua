-- The merchant settings are one scrolling page with four sections.
local shop = dofile("tests/merchant/fixtures/restock.lua")

return function(newClient, eq)
    local s, g, E, M = shop(newClient, eq, { settings = {} })
    local W, L = E.Widgets, M.L
    E.OpenModule(M)
    local f = g.EkoSystemOptions
    local rows, view = f.rows.EkoMerchants, f.view

    -- The top and bottom edge within the window.
    local function edges(frame)
        local _, y, _, h = frame:GetRect()
        local _, base, _, height = f:GetRect()
        local function round(n) return math.floor(n*100+0.5)/100 end
        return round(base+height-y-h), round(base+height-y)
    end
    local function at(offset) eq(edges(view)-edges(view.content), offset) end
    local function shown(frame)
        local top, bottom = edges(frame)
        return frame:IsVisible() and top >= 152 and bottom <= 634
    end
    local function wheel(count, delta) for _ = 1, count do s.wheel(rows[1], delta) end end
    local function fits(label)
        eq(label:GetUnboundedStringWidth() <= label:GetWidth(), true)
        eq(label.fontSize >= 12, true)
    end

    -- One page without tabs. The module name is its heading.
    eq(M.subpage, nil)
    eq(M.pageLabel, nil)
    eq(L.merchantPage, nil)
    eq(#E.Pages(M), 1)
    eq(#rows, 11)
    local order = { { 1, L.trash }, { 8, L.repairs }, { 9, L.shop }, { 10, L.restockPage } }
    for _, size in ipairs({ 12, 15, 20 }) do
        W.ApplyFont(nil, size)
        for _, tab in ipairs(f.pageTabs) do eq(tab:IsVisible(), false) end
        eq(f.scopeLabel:IsVisible(), true)
        eq(f.scopeLabel:GetText(), M.name)
        fits(f.scopeLabel)
        -- The fixed heading names the section of the first row still in view.
        local reached, count = {}, 0
        for step, offset in ipairs({ 0, 44, 88, 128, 128 }) do
            at(offset)
            local first = 1
            while select(2, edges(rows[first])) <= 152 do first = first+1 end
            local section
            for _, entry in ipairs(order) do if entry[1] <= first then section = entry[2] end end
            eq(f.pinned.label:GetText(), section)
            fits(f.pinned.label)
            for i, row in ipairs(rows) do
                if shown(row) and (not row.section or shown(row.section)) then reached[i] = true end
            end
            if step < 5 then wheel(1, -1) end
        end
        for i, row in ipairs(rows) do
            eq(reached[i], true)
            eq(row.title:GetStringHeight() <= row.title:GetHeight(), true)
            if row.child then fits(row.title) end
            if row.action then fits(row.action.label) end
            if row.section then
                count = count+1
                eq(i, order[count+1][1])
                eq(row.section.label:GetText(), order[count+1][2])
                fits(row.section.label)
            end
            f.hint:SetText(M.options[i].help)
            eq(f.hint:GetStringHeight() <= f.hint:GetHeight(), true)
        end
        eq(count, 3)
        eq(select(2, edges(rows[11])), 634)
        f.hint:SetText(L.conflict:format("OneForAll", L.restock))
        eq(f.hint:GetStringHeight() <= f.hint:GetHeight(), true)
        wheel(3, 1)
        at(0)
    end

    -- The list needs the switch, on either scope and for this character.
    -- Edits, reset, scope changes and Undo keep the position.
    local toggle, edit = rows[10].toggle, rows[11].action
    eq(rows[10].child, nil)
    eq(rows[11].child ~= nil, true)
    eq(edit.label:GetText(), L.restockEdit)
    local function state(value, enabled)
        eq(toggle.value, value)
        eq(edit:IsEnabled(), enabled)
        eq(M.settings.restock, enabled)
        at(128)
    end
    wheel(3, -1)
    state(false, false)
    s.clickButton(toggle)
    state(true, true)
    s.clickButton(rows[10].reset)
    state(false, false)
    E.Undo()
    state(true, true)
    s.click(E.L.character)
    state(true, true)
    s.clickButton(toggle)
    state(false, false)
    eq(rows[10].path:IsVisible(), true)
    s.click(E.L.account)
    state(true, false)
    s.click(E.L.character)
    s.clickButton(rows[10].reset)
    state(true, true)
    s.clickButton(f.undo)
    state(false, false)
    s.clickButton(rows[10].reset)
    g.SlashCmdList.EKOSYSTEM("reset all")
    state(false, false)
    E.Undo()
    state(true, true)

    -- Search finds each row by its label or section and brings it into view.
    local function jump(text, key)
        s.click(E.L.general)
        f.search:SetText(text)
        local found
        for _, button in ipairs(f.results) do
            if button:IsVisible() and button.result.key == key then found = button end
        end
        local row, option
        for i, item in ipairs(M.options) do if item.key == key then row, option = rows[i], item end end
        eq(found.result.subpage, nil)
        eq(found.label:GetText(), M.name .. "   /   " .. option.label)
        s.clickButton(found)
        eq(row.focus:IsVisible(), true)
        eq(shown(row), true)
        eq(f.hint:GetText(), option.help)
        return row
    end
    for _, text in ipairs({ M.name .. " " .. L.restock, L.restockPage .. " " .. L.restock }) do
        eq(shown(jump(text, "restock").section), true)
        at(88)
    end
    for _, text in ipairs({ M.name .. " " .. L.restockEdit, L.restockPage .. " " .. L.restockList }) do
        jump(text, "restockList")
        eq(shown(rows[10]) and shown(rows[10].section), true)
        at(128)
        eq(g.EkoMerchantsRestock, nil)
    end
    jump(M.name .. " " .. L.known, "known")
    at(0)
    jump(M.name .. " " .. L.restockEdit, "restockList")
    s.clickButton(edit)
    eq(g.EkoMerchantsRestock:IsVisible(), true)
    at(128)
    eq(#s.errors, 0)
    eq(#E.Diagnostics.List(), 0)

    -- A profile from the page with tabs keeps its values, an explicit Off and
    -- its list.
    s = newClient()
    s.env.EkoUIDB = { values = {
        account = { account = { EkoMerchants = { restock = true } } },
        character = { ["Player-1"] = { EkoMerchants = { restock = false,
            restockItems = { { id = 1, amount = 20, name = "Bread" } } } } },
    } }
    local _
    E, _, M = s.load(false, "EkoBags")
    s.fire("PLAYER_LOGIN")
    E.OpenModule(M)
    f = s.env.EkoSystemOptions
    rows = f.rows.EkoMerchants
    local saved = E.db.values.character["Player-1"].EkoMerchants
    local function check(value, enabled)
        eq(rows[10].value, value)
        eq(M.settings.restock, enabled)
        eq(rows[11].action:IsEnabled(), enabled)
        eq(M.Restock.items()[1].amount, 20)
    end
    check(true, false)
    eq(rows[10].path:IsVisible(), true)
    s.click(E.L.character)
    check(false, false)
    s.clickButton(rows[10].reset)
    check(true, true)
    E.Undo()
    check(false, false)
    eq(saved.restock, false)
    s.click(E.L.account)
    s.clickButton(rows[10].toggle)
    check(false, false)
    s.click(E.L.character)
    s.clickButton(rows[10].toggle)
    check(true, true)
    eq(#s.errors, 0)
    eq(#E.Diagnostics.List(), 0)
end
