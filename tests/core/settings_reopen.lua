-- Closing the settings clears the row mark and its help on every page.
return function(newClient, eq)
    local s = newClient()
    local g, E = s.env, s.load(true)
    local W, L = E.Widgets, E.L
    s.fire("PLAYER_LOGIN")

    local function page(prefix, count)
        local options = {}
        for i = 1, count do
            options[i] = { key = prefix .. i, label = prefix .. " option " .. i, help = prefix .. " help " .. i, default = false }
        end
        options[1].section, options[1].symbol = prefix .. " section", "sliders"
        options[2].help = nil
        return options
    end
    local function register(name, options, extra)
        local module = { name = name, scopes = { "account", "character" }, options = options,
            Apply = function() end, Disable = function() end }
        function module:Hint() return self.guidance end
        for key, value in pairs(extra or {}) do module[key] = value end
        E.Register(module)
        return module
    end
    local plain = register("Plain", page("plain", 3), { guidance = "Plain guidance" })
    local bare = register("Bare", page("bare", 3))
    local long = register("Long", page("long", 16), { guidance = "Long guidance" })
    local second = { pageLabel = "More", guidance = "More guidance", options = page("more", 3) }
    local tabbed = register("Tabbed", page("main", 3), { guidance = "Main guidance", pageLabel = "Main", subpage = second })
    local hint, overlap
    local noted = register("Noted", page("noted", 3), { guidance = "Noted guidance" })
    function noted:Hint() return hint or self.guidance, overlap end

    E.Toggle()
    local f = g.EkoSystemOptions
    local routes = {
        function() s.clickButton(f.close) eq(f:IsShown(), false) E.Toggle() end,
        function() E.Toggle() eq(f:IsShown(), false) E.Toggle() end,
        function() g.SlashCmdList.EKOSYSTEM("") eq(f:IsShown(), false) g.SlashCmdList.EKOSYSTEM("") end,
        -- Escape hides every listed window.
        function()
            for _, name in ipairs(g.UISpecialFrames) do if g[name] then g[name]:Hide() end end
            eq(f:IsShown(), false)
            E.Toggle()
        end,
        -- Hiding the whole interface leaves the window open. The empty search
        -- field must not be what redraws it.
        function()
            local changed = f.search.handlers.OnTextChanged
            f.search.handlers.OnTextChanged = nil
            g.UIParent:Hide()
            eq(f:IsShown() and not f:IsVisible(), true)
            f.search.handlers.OnTextChanged = changed
            g.UIParent:Show()
        end,
    }

    local reference = W.Glyph(f, 0, 0, 20, "info")
    local function strip(text, symbol)
        eq(f.hint:GetText(), text or "")
        eq(f.hintIcon:IsVisible(), text ~= nil)
        W.SetGlyph(reference, symbol or "info", symbol and W.warning or W.muted)
        for i = 1, 4 do
            eq(f.hintIcon.coords[i], reference.coords[i])
            eq(f.hintIcon.vertex[i], reference.vertex[i])
        end
    end
    local function marked(rows, index)
        for i, row in ipairs(rows) do eq(row.focus:IsVisible(), i == index) end
    end
    local function edit(rows, index)
        s.clickButton(rows[index].toggle)
        marked(rows, index)
    end

    for _, reopen in ipairs(routes) do
        -- An edited row keeps its mark and help until the window closes.
        for _, module in ipairs({ plain, bare, long }) do
            E.OpenModule(module)
            local rows = f.rows[module.name]
            strip(module.guidance)
            edit(rows, 3)
            strip(module.options[3].help)
            E.Redraw()
            marked(rows, 3)
            strip(module.options[3].help)
            reopen()
            eq(f.content:IsVisible() and rows[1]:IsVisible(), true)
            marked(rows)
            strip(module.guidance)
            -- Without help text the row is marked beside the page's guidance.
            edit(rows, 2)
            strip(module.guidance)
            reopen()
            marked(rows)
            strip(module.guidance)
        end

        -- A search result on a scrolling page.
        f.search:SetText("long option 16")
        s.clickButton(f.results[1])
        local rows = f.rows.Long
        marked(rows, 16)
        strip("long help 16")
        eq(f.view.slider:GetValue() > 0, true)
        reopen()
        marked(rows)
        strip("Long guidance")
        eq(f.view.slider:GetValue(), 0)

        -- Tabs start on the first page.
        E.OpenModule(tabbed)
        edit(f.rows.Tabbed, 3)
        strip("main help 3")
        reopen()
        marked(f.rows.Tabbed)
        strip("Main guidance")
        E.OpenModule(tabbed, second)
        edit(f.rows[second], 3)
        strip("more help 3")
        reopen()
        eq(f.rows[second][1]:IsVisible(), false)
        eq(f.rows.Tabbed[1]:IsVisible(), true)
        eq(f.pageTabs[1].selected, true)
        marked(f.rows.Tabbed)
        strip("Main guidance")

        -- A warning or an overlap comes back without the old help.
        E.OpenModule(noted)
        for _, case in ipairs({ { "Cannot work" }, { "Another addon", true } }) do
            edit(f.rows.Noted, 3)
            strip("noted help 3")
            hint, overlap = unpack(case)
            reopen()
            marked(f.rows.Noted)
            strip(hint, "warning")
            hint, overlap = nil, nil
            E.Redraw()
            strip("Noted guidance")
        end

        -- General marks the rows and the button found by a search.
        local general = { f.map, f.updates, f.motion }
        for i, label in ipairs({ L.minimap, L.updates, L.motion, L.diagnostics }) do
            f.search:SetText(L.general .. "   /   " .. label)
            f.search.handlers.OnEnterPressed(f.search)
            marked(general, i)
            eq(f.diagnostics.selected, i == 4)
            reopen()
            eq(f.general:IsVisible(), true)
            marked(general)
            eq(f.diagnostics.selected, false)
        end

        -- A target still opens directly after a close.
        E.Toggle()
        E.OpenModule(tabbed, second)
        eq(f.rows[second][1]:IsVisible(), true)
        marked(f.rows[second])
        strip("More guidance")
        E.Toggle()
        E.Toggle()
        f.search:SetText("plain option 3")
        s.clickButton(f.results[1])
        marked(f.rows.Plain, 3)
        strip("plain help 3")
    end
    eq(#s.errors, 0)
    eq(#E.Diagnostics.List(), 0)
end
