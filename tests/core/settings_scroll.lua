-- A settings page scrolls when its rows end below the help strip or the role
-- buttons. Pages that fit keep their layout and the wheel on sliders.
local symbols = { "sliders", "compass", "eye", "bolt" }

return function(newClient, eq)
    local s = newClient()
    local g, E = s.env, s.load(true)
    local W, L = E.Widgets, E.L
    s.fire("PLAYER_LOGIN")

    -- One page from the number of rows below each heading. Fields replace the
    -- plain switch of a row by its position.
    local function page(prefix, sizes, fields)
        local options = {}
        for section, count in ipairs(sizes) do
            for i = 1, count do
                local n = #options+1
                local opt = { key = prefix .. n, label = prefix .. " option " .. n, default = false }
                if i == 1 then opt.section, opt.symbol = prefix .. " section " .. section, symbols[section] end
                for key, value in pairs(fields and fields[n] or {}) do opt[key] = value end
                options[n] = opt
            end
        end
        return options
    end
    local scopes = { "account", "character" }
    local function register(name, options, extra)
        local module = { name = name, scopes = scopes, options = options, Apply = function() end, Disable = function() end }
        for key, value in pairs(extra or {}) do module[key] = value or nil end
        E.Register(module)
        return module
    end
    local size = { default = 5, slider = { min = 1, max = 9 } }
    local clicks = 0
    local function parts(prefix)
        return {
            [2] = size,
            [3] = { warning = "Risk" },
            [4] = { parent = prefix .. 3 },
            [5] = { default = "a", choices = { { "a", "A" }, { "b", "B" }, { "c", "C" }, { "d", "D" } } },
            [6] = { default = 5, min = 1, max = 9 },
            [7] = { default = "AB", sequence = function(value)
                return { { key = value:sub(1, 1), name = "First" }, { key = value:sub(2, 2), name = "Second" } }
            end },
            [8] = { action = function() clicks = clicks+1 end, button = "Open" },
            [9] = { rowSymbol = "eye" },
        }
    end
    local nine = register("Nine", page("nine", { 3, 3, 3 }, parts("nine")))
    local ten = register("Ten", page("ten", { 5, 5 }, { [2] = size }))
    local tight = register("Tight", page("tight", { 2, 2, 2, 2 }))
    local long = register("Long", page("long", { 4, 3, 3 }, parts("long")))
    local eleven = register("Eleven", page("eleven", { 1, 3, 4, 3 }, parts("eleven")))
    local tall = register("Tall", page("tall", { 6, 6, 6 }, { [14] = { parent = "tall13" }, [18] = { parent = "tall17" } }))
    local plain = register("Plain", page("plain", { 6, 7 }))
    plain.options[1].section = nil
    local second = { pageLabel = "More", groupLabel = "One", groupSymbol = "eye", options = page("one", { 3 }) }
    second.groups = { second,
        { pageLabel = "More", groupLabel = "Two", groupSymbol = "bolt", options = page("two", { 3, 4, 3 }, {
            [2] = size, [8] = { section = "A heading far too long to fit beside the tabs" } }) } }
    local grouped = register("Grouped", page("main", { 2 }), { pageLabel = "Main", subpage = second })
    local eight = register("Eight", page("eight", { 3, 3, 2 }), { scopes = false })
    local roles = register("Roles", page("roles", { 3, 3, 3 }, { [2] = size }), { scopes = false })

    E.Toggle()
    local f = g.EkoSystemOptions
    local view = f.view
    local arrow = view.arrow
    -- The top, bottom, left and right edges within the window.
    local function edges(frame)
        local x, y, w, h = frame:GetRect()
        local left, base, _, height = f:GetRect()
        local function round(n) return math.floor(n*100+0.5)/100 end
        return round(base+height-y-h), round(base+height-y), round(x-left), round(x-left+w)
    end
    local function top(frame) return (edges(frame)) end
    local function bottom(frame) return select(2, edges(frame)) end
    -- At every position, the arrow shows exactly while content is left below.
    local function at(offset)
        eq(view.slider:IsVisible() and top(view)-top(view.content), offset)
        eq(arrow:IsVisible(), bottom(view.content) > bottom(view))
    end
    local function click(row) s.clickButton(row.toggle) end

    -- The heading always names the section of the first row still in view.
    local reference = W.Glyph(f, 0, 0, 20, "info")
    local function named(rows, options)
        local section
        for i, row in ipairs(rows) do
            section = options[i].section and options[i] or section
            if bottom(row) > top(view) then break end
        end
        eq(f.pinned:IsVisible(), true)
        eq(f.pinned.label:GetText(), section.section)
        W.SetGlyph(reference, section.symbol)
        for i = 1, 4 do eq(f.pinned.icon.coords[i], reference.coords[i]) end
        eq(top(f.pinned), 116)
        return section.section
    end

    -- Nine rows with three headings and ten with two fit, as do eight with four.
    for _, case in ipairs({ { nine, 632 }, { ten, 634 }, { tight, 630 }, { eight, 592 } }) do
        local module, last = unpack(case)
        E.OpenModule(module)
        local rows = f.rows[module.name]
        eq(view:IsVisible() or view.slider:IsVisible() or arrow:IsVisible() or f.pinned:IsVisible(), false)
        eq(#rows, #module.options)
        eq(bottom(rows[#rows]), last)
        eq(top(rows[1]), 152)
        for i, row in ipairs(rows) do
            eq(row:GetParent(), f.content)
            eq(row:GetWidth(), 780)
            eq(row.point[2], 236)
            eq(row.reset.point[2], 738)
            eq(row.section ~= nil, module.options[i].section ~= nil)
            if row.section then
                eq(row.section:GetParent(), f.content)
                eq(row.section:GetWidth(), 780)
                eq(row.section:IsVisible(), true)
            end
            if row.slider then
                -- The wheel still changes a slider that needs no scrolling.
                eq(s.wheel(row.slider, 1), row.slider)
                eq(E.Profiles.option(E.db, E.context, module.name, module.options[i]), 6)
                s.clickButton(f.undo)
            end
        end
    end
    local normal = f.rows.Nine

    -- One more heading or row than fits scrolls to an exact end.
    local function check(options, rows, limit, range, stops)
        eq(view:IsVisible() and view.slider:IsVisible(), true)
        eq(top(view), 152)
        eq(bottom(view), limit)
        at(0)
        eq(top(rows[1]), 152)
        eq(rows[1].section, nil)
        eq(bottom(rows[#rows]), limit+range)
        local first = named(rows, options)
        -- The arrow has the scrollbar's column to itself, down to the help
        -- strip or the role buttons.
        local barTop, barBottom, barLeft, barRight = edges(view.slider)
        local arrowTop, arrowBottom, arrowLeft, arrowRight = edges(arrow)
        eq(arrow:IsVisible(), true)
        eq(barTop, 154)
        eq(barBottom, limit-30)
        eq(arrowTop, limit-26)
        eq(arrowBottom, limit-2)
        eq(arrowLeft, barLeft)
        eq(arrowRight, barRight)
        eq(arrowRight <= 1016, true)
        for _, row in ipairs(rows) do
            eq(select(4, edges(row)) <= arrowLeft, true)
            eq(select(4, edges(row.reset)) <= arrowLeft, true)
            if row.slider then eq(select(4, edges(row.slider.amount)) <= arrowLeft, true) end
        end
        for _, below in ipairs({ f.hint, f.role, f.apply, f.cancel }) do
            eq(not below:IsVisible() or arrowBottom <= top(below), true)
        end
        for _, offset in ipairs(stops) do
            s.wheel(rows[3], -1)
            at(offset)
            named(rows, options)
        end
        eq(bottom(rows[#rows]), limit)
        s.wheel(rows[3], -1)
        at(range)
        eq(named(rows, options) ~= first, stops.same == nil)
        eq(arrow:IsVisible(), false)
        eq(select(2, edges(view.slider)), barBottom)
        for _ = 1, #stops do
            s.wheel(rows[3], 1)
            eq(arrow:IsVisible(), true)
            named(rows, options)
        end
        at(0)
        eq(named(rows, options), first)
        s.wheel(rows[3], 1)
        at(0)
        -- A click on the arrow and the wheel over it take the same steps.
        for _, move in ipairs({ function() s.clickButton(arrow) end, function() eq(s.wheel(arrow, -1), view) end }) do
            for _, offset in ipairs(stops) do
                eq(arrow:IsVisible(), true)
                move()
                at(offset)
                named(rows, options)
            end
            eq(arrow:IsVisible(), false)
            for _ = 1, #stops do s.wheel(view, 1) end
        end
        -- The thumb and the wheel share the same steps.
        view.slider:SetValue(#stops)
        at(range)
        eq(arrow:IsVisible(), false)
        view.slider:SetValue(0)
        at(0)
        for i, row in ipairs(rows) do
            eq(row:GetParent(), view.content)
            eq(row:GetHeight(), 44)
            eq(i == 1 or top(row)-bottom(rows[i-1]), i == 1 or options[i].section and 42 or 0)
            if row.section then
                eq(row.section:GetParent(), view.content)
                eq(bottom(row.section), top(row))
            end
        end
    end
    E.OpenModule(long)
    check(long.options, f.rows.Long, 634, 42, { 42, same = true })
    E.OpenModule(eleven)
    check(eleven.options, f.rows.Eleven, 634, 128, { 44, 88, 128 })
    E.OpenModule(tall)
    check(tall.options, f.rows.Tall, 634, 394, { 44, 88, 132, 176, 220, 264, 308, 352, 394 })
    E.OpenModule(roles)
    check(roles.options, f.rows.Roles, 602, 30, { 30, same = true })
    eq(top(f.role), 602)
    eq(f.role:IsVisible(), true)

    -- Without a first heading the rows start on its line.
    E.OpenModule(plain)
    eq(f.pinned:IsVisible(), false)
    eq(top(view), 116)
    eq(top(f.rows.Plain[1]), 116)
    eq(f.rows.Plain[7].section:IsVisible(), true)
    for _ = 1, 9 do s.wheel(f.rows.Plain[1], -1) end
    eq(bottom(f.rows.Plain[13]), 634)
    eq(f.pinned:IsVisible(), false)

    -- Controls keep their place and stay clear of the arrow and the scrollbar.
    local function controls(row)
        local list = { row.toggle, row.warning, row.slider, row.slider and row.slider.amount }
        local found = {}
        for i = 1, 4 do if list[i] then found[#found+1] = list[i] end end
        for _, control in ipairs(row.controls) do found[#found+1] = control end
        return found
    end
    E.OpenModule(long)
    local rows = f.rows.Long
    for _, edit in ipairs({ { 2, 7 }, { 3, true }, { 4, true }, { 5, "d" }, { 6, 7 }, { 7, "BA" }, { 9, true } }) do
        E.Edit(long, "account", "long" .. edit[1], edit[2])
        E.Edit(nine, "account", "nine" .. edit[1], edit[2])
    end
    for i, row in ipairs(rows) do
        local _, _, left, right = edges(row)
        eq(left, 236)
        eq(right-left, 760)
        eq(right <= select(3, edges(view.slider)), true)
        local _, _, arrow, arrowEnd = edges(row.reset)
        eq(arrowEnd-arrow, 32)
        eq(arrowEnd <= right, true)
        eq(row.reset:IsVisible(), row.toggle == nil and i ~= 8 or row.toggle ~= nil and row.toggle.value)
        eq(#controls(row) > 0, true)
        for _, control in ipairs(controls(row)) do eq(select(4, edges(control)) <= arrow, true) end
        local same = normal[i]
        if same then
            eq(row.title.point[2], same.title.point[2])
            eq(row.title:GetWidth(), same.title:GetWidth())
            for n, control in ipairs(controls(row)) do eq(control.point[2], controls(same)[n].point[2]) end
        end
    end
    eq(select(4, edges(view.slider)) <= 1016, true)

    -- Scrolling over a slider moves the page and leaves the value and Undo.
    local slider = rows[2].slider
    local undo, value = E.undo, slider:GetValue()
    eq(slider.wheel, false)
    eq(s.wheel(slider, -1), view)
    at(42)
    eq(slider:GetValue(), value)
    eq(E.undo, undo)
    eq(E.db.values.account.account.Long.long2, 7)
    s.wheel(slider, 1)
    s.clickButton(arrow)
    at(42)
    eq(slider:GetValue(), value)
    eq(E.undo, undo)
    slider:SetValue(3)
    slider.handlers.OnMouseUp(slider)
    eq(E.db.values.account.account.Long.long2, 3)
    s.clickButton(f.undo)
    eq(slider:GetValue(), 7)
    at(42)

    -- Edits, Undo, combat, scopes and refreshes keep the position. Combat
    -- locks editing and still scrolls. So does a stopped module.
    E.OpenModule(eleven)
    rows = f.rows.Eleven
    s.wheel(rows[1], -1)
    s.wheel(rows[1], -1)
    at(88)
    click(rows[10])
    eq(rows[10].toggle.value, true)
    at(88)
    s.clickButton(f.undo)
    eq(rows[10].toggle.value, false)
    at(88)
    s.click(L.character)
    at(88)
    s.click(L.account)
    s.clickButton(rows[8].action)
    eq(clicks, 1)
    s.fire("PLAYER_ENTERING_WORLD")
    s.tick()
    at(88)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(rows[10].toggle:IsEnabled(), false)
    at(88)
    s.wheel(rows[2].slider, -1)
    at(128)
    s.wheel(rows[2].slider, 1)
    eq(arrow:IsEnabled(), true)
    s.clickButton(arrow)
    at(128)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    at(128)
    eleven.failed = true
    E.Redraw()
    eq(rows[10].toggle:IsEnabled(), false)
    s.wheel(rows[1], 1)
    at(88)
    eq(arrow:IsEnabled(), true)
    s.clickButton(arrow)
    at(128)
    s.wheel(rows[1], 1)
    eleven.failed = nil
    E.Redraw()
    f.search:SetText("eleven")
    eq(view:IsVisible() or view.slider:IsVisible() or arrow:IsVisible() or f.pinned:IsVisible(), false)
    s.wheel(view, -1)
    f.search:SetText("")
    at(88)

    -- Another module, General, its own entry and closing start at the top.
    for _, leave in ipairs({
        function() E.OpenModule(nine) E.OpenModule(eleven) end,
        function() E.OpenModule(tall) s.wheel(view, -1) E.OpenModule(eleven) end,
        function()
            s.click(L.general)
            eq(view:IsVisible() or arrow:IsVisible() or f.pinned:IsVisible(), false)
            s.click("Eleven")
        end,
        function() s.click("Eleven") end,
        function() click(rows[10]) s.clickButton(f.close) E.Toggle() end,
    }) do
        -- Leave from the end, where the arrow is hidden.
        for _ = 1, 3 do s.wheel(view, -1) end
        at(128)
        leave()
        at(0)
        eq(arrow:IsVisible(), true)
        named(rows, eleven.options)
    end

    -- Search shows the row with its heading, or with the row it belongs to.
    local function jump(text, list, index)
        f.search:SetText(text)
        s.clickButton(f.results[1])
        local row = list[index]
        eq(row.focus:IsVisible(), true)
        eq(top(row) >= top(view) and bottom(row) <= bottom(view), true)
        if row.section then eq(top(row.section) >= top(view), true) end
        if row.child then eq(top(list[index-1]) >= top(view), true) end
    end
    rows = f.rows.Tall
    jump("tall option 18", rows, 18)
    at(394)
    named(rows, tall.options)
    jump("tall option 14", rows, 14)
    at(220)
    eq(rows[14].child ~= nil, true)
    jump("tall option 13", rows, 13)
    at(176)
    eq(rows[13].section:IsVisible(), true)
    jump("tall option 1", rows, 1)
    at(0)
    -- Only the jump moves the page. Scroll away, then edit.
    jump("tall option 18", rows, 18)
    for _ = 1, 9 do s.wheel(rows[1], 1) end
    click(rows[2])
    at(0)
    s.clickButton(f.undo)
    at(0)
    jump("nine option 9", f.rows.Nine, 9)
    eq(view:IsVisible(), false)
    E.OpenModule(tall)
    at(0)

    -- Group tabs stay in place above a scrolling group.
    E.OpenModule(grouped)
    eq(view:IsVisible() or arrow:IsVisible(), false)
    s.clickButton(f.pageTabs[2])
    local tabs = f.groupTabs.Grouped
    eq(tabs:IsVisible(), true)
    eq(view:IsVisible(), false)
    local place = table.concat({ edges(tabs) }, " ")
    s.clickButton(tabs.buttons[2])
    local two = second.groups[2]
    rows = f.rows[two]
    check(two.options, rows, 634, 42, { 42, same = true })
    s.wheel(rows[2].slider, -1)
    at(42)
    eq(tabs:IsVisible(), true)
    eq(table.concat({ edges(tabs) }, " "), place)
    eq(bottom(tabs) <= top(view), true)
    s.clickButton(tabs.buttons[2])
    at(42)
    s.clickButton(tabs.buttons[1])
    eq(view:IsVisible() or f.pinned:IsVisible() or rows[1]:IsVisible(), false)
    eq(f.rows[second][1].section:IsVisible(), true)
    s.clickButton(tabs.buttons[2])
    at(0)
    s.wheel(view, -1)
    s.clickButton(f.pageTabs[1])
    eq(view:IsVisible(), false)
    s.clickButton(f.pageTabs[2])
    s.clickButton(tabs.buttons[2])
    at(0)
    jump("two option 10", rows, 10)
    at(42)
    eq(tabs.buttons[2].selected, true)
    -- Returning by tab or reopening after a jump starts at the top again.
    s.clickButton(tabs.buttons[1])
    s.clickButton(tabs.buttons[2])
    at(0)
    jump("tall option 18", f.rows.Tall, 18)
    s.clickButton(f.close)
    E.Toggle()
    at(0)
    E.OpenModule(grouped, two)
    at(0)

    -- The fixed heading fits beside the tabs, whatever section it names.
    for _, size in ipairs({ 12, 20 }) do
        W.ApplyFont(nil, size)
        f.sections[1].opt = two.options[8]
        view.slider:SetValue(0)
        local label = f.pinned.label
        eq(label:GetText(), two.options[8].section)
        eq(select(3, edges(label))+label:GetUnboundedStringWidth() < select(3, edges(tabs)), true)
        f.sections[1].opt = two.options[1]
        view.slider:SetValue(1)
    end

    for _, frame in ipairs({ view, view.slider, arrow, view.content, view.content:GetParent() }) do
        eq(frame.handlers.OnUpdate, nil)
    end
    eq(#s.errors, 0)
    eq(#E.Diagnostics.List(), 0)
end
