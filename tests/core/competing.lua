-- The shared check for other addons, and where its notice ranks in the footer.
return function(newClient, eq)
    local s = newClient()
    local g, E = s.env, s.load(true)
    local function named(list) return table.concat(E.Competing(list), "|") end
    local list = { "Plain", { "Some_Folder", "Readable" }, { "Shared", "Ours", "Exact Title" }, "Last" }
    eq(named(list), "")
    s.loaded.Last, s.loaded.Some_Folder, s.loaded.Plain, s.loaded.Unlisted = true, true, true, true
    eq(named(list), "Plain|Readable|Last")
    -- Another addon in the same folder has another title.
    s.loaded.Shared = true
    eq(named(list), "Plain|Readable|Last")
    for _, title in ipairs({ "Exact Title 2", "exact title", "|cffffffffExact Title|r" }) do
        s.titles.Shared = title
        eq(named(list), "Plain|Readable|Last")
    end
    s.titles.Shared = "Exact Title"
    eq(named(list), "Plain|Readable|Ours|Last")
    s.loaded.Shared = false
    eq(named(list), "Plain|Readable|Last")
    s.loaded.Shared = true

    -- Missing, failing and restricted answers name nothing.
    local api = g.C_AddOns
    local loaded, metadata = api.IsAddOnLoaded, api.GetAddOnMetadata
    local secret = {}
    g.issecretvalue = function(value) return value == secret end
    for _, broken in ipairs({ false, function() error("simulated") end, function() return secret end }) do
        api.GetAddOnMetadata = broken or nil
        eq(named(list), "Plain|Readable|Last")
        api.GetAddOnMetadata = metadata
        api.IsAddOnLoaded = broken or nil
        eq(named(list), "")
        api.IsAddOnLoaded = function(name)
            if name ~= "Plain" then return loaded(name) end
            return broken and broken()
        end
        eq(named(list), "Readable|Ours|Last")
        api.IsAddOnLoaded = loaded
    end
    g.C_AddOns = nil
    eq(named(list), "")
    g.C_AddOns, g.issecretvalue = api, nil
    eq(named(list), "Plain|Readable|Ours|Last")

    eq(E.NameList({ "A" }), "A")
    eq(E.NameList({ "A", "B", "C" }), "A, B, C")
    eq(E.NameList({ "A", "B", "C", "D" }), "A, B, C +1")
    eq(E.NameList({ "A", "B", "C", "D", "E" }), "A, B, C +2")

    -- Footer: a stopped feature, then help, then an overlap, then guidance.
    local text, overlap = "Guidance", nil
    local module = { name = "Sample", scopes = { "account", "character" }, guidance = "Guidance", pageLabel = "Main",
        options = { { key = "one", label = "One", default = false, help = "Help" }, { key = "two", label = "Two", default = false } },
        subpage = { pageLabel = "More", guidance = "More guidance",
            options = { { key = "three", label = "Three", default = false, help = "More help" } } },
        Apply = function() end, Disable = function() end }
    function module:Hint() return text, overlap end
    s.fire("PLAYER_LOGIN")
    E.Register(module)
    E.OpenModule(module)
    local f, W = g.EkoSystemOptions, E.Widgets
    local shapes = {}
    for _, name in ipairs({ "warning", "info" }) do
        local glyph = W.Glyph(f, 0, 0, 16, name)
        glyph:Hide()
        shapes[name] = glyph.coords
    end
    local function footer(expected, icon)
        eq(f.hint.text, expected)
        eq(f.hintIcon:IsVisible(), true)
        for i = 1, 4 do eq(f.hintIcon.coords[i], shapes[icon][i]) end
        local color = icon == "warning" and W.warning or W.muted
        for i = 1, 3 do eq(f.hintIcon.vertex[i], color[i]) end
    end
    local function state(hint, only)
        text, overlap = hint, only
        E.Redraw()
    end
    for _, page in ipairs({
        { rows = "Sample", guidance = "Guidance", help = "Help" },
        { rows = module.subpage, guidance = "More guidance", help = "More help" },
    }) do
        if page.rows == module.subpage then s.clickButton(f.pageTabs[2]) end
        local row = f.rows[page.rows][1]
        eq(row:IsVisible(), true)
        state("Guidance")
        footer(page.guidance, "info")
        state("Overlap", true)
        footer("Overlap", "warning")
        for _, control in ipairs({ row, row.toggle }) do
            control.handlers.OnEnter(control)
            footer(page.help, "info")
            E.Redraw()
            footer(page.help, "info")
            control.handlers.OnLeave(control)
            footer("Overlap", "warning")
        end
        -- An older hint without a second value stays in front of help.
        for _, only in ipairs({ false, "none" }) do
            state("Stopped", only ~= "none" and only or nil)
            footer("Stopped", "warning")
            row.handlers.OnEnter(row)
            footer("Stopped", "warning")
            row.handlers.OnLeave(row)
        end
        state("Overlap", true)
        s.combat = true
        s.fire("PLAYER_REGEN_DISABLED")
        footer(E.L.locked, "warning")
        row.handlers.OnEnter(row)
        footer(E.L.locked, "warning")
        row.handlers.OnLeave(row)
        s.combat = false
        s.fire("PLAYER_REGEN_ENABLED")
        footer("Overlap", "warning")
        module.failed = true
        E.Redraw()
        row.handlers.OnEnter(row)
        footer(E.L.failed, "warning")
        row.handlers.OnLeave(row)
        module.failed = nil
        state("Guidance")
        footer(page.guidance, "info")
    end

    -- A row without its own help still names its value on hover.
    s.clickButton(f.pageTabs[1])
    state("Overlap", true)
    local plain = f.rows.Sample[2]
    plain.handlers.OnEnter(plain)
    eq(f.hint.text:find("Two", 1, true), 1)
    footer(f.hint.text, "info")
    plain.handlers.OnLeave(plain)

    -- Search indexes the text and lands on a setting. Its help is guidance.
    f.search:SetText("Sample Overlap")
    eq(f.resultTitle.text:find("3", 1, true) ~= nil, true)
    eq(f.results[1].result.module, module)
    f.search.handlers.OnEnterPressed(f.search)
    eq(f.rows.Sample[1].focus:IsVisible(), true)
    footer("Overlap", "warning")
    state("Guidance")
    footer("Help", "info")
    f.search:SetText("Sample true")
    eq(f.resultTitle.text, E.L.noResults)
    f.search:SetText("")

    -- A module without a hint shows nothing.
    module.Hint, module.guidance = nil, nil
    E.OpenModule(module)
    eq(f.hint.text, "")
    eq(f.hintIcon:IsShown(), false)
    eq(#E.Diagnostics.List(), 0)
end
