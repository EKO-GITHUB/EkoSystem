local setup = dofile("tests/maps/map.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local map = setup(s)
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local L, W = M.L, E.Widgets
    local function child(parent, name)
        parent[name] = g.CreateFrame("Frame", nil, parent)
        return parent[name]
    end
    local border = child(map, "BorderFrame")
    child(border, "TitleContainer")
    child(border, "NineSlice")
    child(border, "PortraitContainer")
    child(map, "TitleCanvasSpacerFrame")
    g.Enum.UIMapType = { Continent = 2, Zone = 3 }
    g.C_Map.GetMapInfo = function() return { mapType = 3, name = "Ironforge" } end
    g.UnitFactionGroup = function() return "Alliance" end
    map.id = 1455
    s.fire("PLAYER_LOGIN")
    map:Show()
    W.ApplyFont(nil, 20)
    g.SlashCmdList.EKOMAPS("")
    local f = g.EkoSystemOptions
    if not forever then
        -- Retail keeps two plain pages and a menu without group tabs.
        eq(M.services, nil)
        eq(M.subpage.groups, nil)
        eq(#E.Pages(M), 2)
        s.clickButton(f.pageTabs[2])
        eq(next(f.groupTabs), nil)
        E.Edit(M, "account", "mailbox", true)
        eq(M.travel, nil)
        E.Edit(M, "account", "boat", true)
        eq(M.view.travelButton.menu.tabs, nil)
        return
    end

    local groups = M.subpage.groups
    eq(#E.Pages(M), 5)
    eq(groups[1], M.subpage)
    eq(#M.serviceKinds, 18)
    for _, kind in ipairs(M.serviceKinds) do eq(kind ~= "knownProfessions", true) end
    for i, keys in ipairs({
        "flight portal boat crossing dungeon book hideCollected minimapIcons iconSize",
        "innkeeper mailbox banker auctioneer repair stable battlemaster spirithealer meetingstone",
        "classtrainer professiontrainer knownProfessions weaponmaster station",
        "reagents food ammo tradegoods supplies",
    }) do
        local list = {}
        for _, option in ipairs(groups[i].options) do list[#list+1] = option.key end
        eq(table.concat(list, " "), keys)
    end
    eq(#groups, 4)
    s.clickButton(f.pageTabs[2])
    local tabs = f.groupTabs.EkoMaps
    local function shown(index)
        eq(tabs:IsVisible(), true)
        eq(f.pageTabs[1].selected, false)
        eq(f.pageTabs[2].selected, true)
        for i, page in ipairs(groups) do
            eq(tabs.buttons[i].selected, i == index)
            for _, row in ipairs(f.rows[page] or {}) do eq(row:IsVisible(), i == index) end
        end
    end
    shown(1)
    for i, page in ipairs(groups) do
        local b = tabs.buttons[i]
        eq(b.label:GetText(), page.groupLabel)
        eq(b.label:GetUnboundedStringWidth() <= b.label:GetWidth(), true)
        s.clickButton(b)
        shown(i)
        local rows, sections = f.rows[page], 0
        eq(#rows <= 9, true)
        for _, row in ipairs(rows) do
            eq(row.value ~= nil, true)
            eq(row.title:GetUnboundedStringWidth() <= row.title:GetWidth(), true)
            if row.section then
                sections = sections+1
                local label = row.section.label
                -- The first heading shares its line with the group tabs.
                if sections == 1 then
                    eq(row.section.point[2]+label.point[2]+label:GetUnboundedStringWidth() <= tabs.point[2], true)
                end
            end
        end
        eq(sections, ({ 3, 1, 2, 1 })[i])
        local last = rows[#rows]
        eq(-last.point[3]+last:GetHeight() <= 636, true)
        eq(f.hint:GetStringHeight() <= f.hint:GetHeight(), true)
    end
    -- The first page holds nine rows in three sections, the most that fit.
    local size = f.rows[groups[1]][9]
    eq(size.slider:IsVisible(), false)
    eq(f.rows[groups[1]][8].section.label.text, L.display)
    eq(size.section, nil)
    -- Four labels stay readable beside the first heading at either size.
    for _, size in ipairs({ 12, 20 }) do
        W.ApplyFont(nil, size)
        for i, b in ipairs(tabs.buttons) do
            eq(b.label:GetUnboundedStringWidth() <= b.label:GetWidth(), true)
            eq(select(2, b.label:GetFont()) >= math.min(size, 12), true)
            eq(tabs.buttons[i+1] == nil or b.point[2]+b:GetWidth() < tabs.buttons[i+1].point[2], true)
            local heading = f.rows[groups[i]][1].section
            eq(heading.point[2]+heading.label.point[2]+heading.label:GetUnboundedStringWidth() <= tabs.point[2], true)
        end
    end
    -- Leaving the page and returning starts over. The other tab hides the groups.
    s.clickButton(f.pageTabs[2])
    shown(4)
    s.clickButton(f.pageTabs[1])
    eq(tabs:IsVisible(), false)
    s.clickButton(f.pageTabs[2])
    shown(1)

    -- Search lands on the right group and highlights the row.
    for index = 2, 4 do
        for i, option in ipairs(groups[index].options) do
            eq(option.label ~= nil and option.help ~= nil, true)
            f.search:SetText("EkoMaps " .. option.label)
            local found
            for _, result in ipairs(f.results) do
                if result:IsVisible() and result.result and result.result.key == option.key then found = result end
            end
            eq(found.result.subpage, groups[index])
            eq(found.icon.texture == W.serviceSheet or option.key == "banker" or option.key == "repair", true)
            s.clickButton(found)
            shown(index)
            eq(f.rows[groups[index]][i].focus:IsVisible(), true)
            eq(f.hint.text, option.help)
        end
    end

    -- Enable from settings and read the marker back on the map.
    f.search:SetText("EkoMaps " .. L.mailbox)
    s.clickButton(f.results[1])
    s.clickButton(f.rows[groups[2]][2].toggle)
    local v = M.view
    eq(#v.travel > 0, true)
    for _, p in ipairs(v.travel) do eq(p.kind, "mailbox") end
    local first = v.pool[1]
    eq(first.glyph.texture, W.serviceSheet)
    eq(first.glyph.coords[1], 0.25)
    eq(first:GetFrameLevel(), map.flightLevel-1)
    eq(first:IsMouseEnabled(), false)
    map.x, map.y = first.position.x, first.position.y
    v.root.handlers.OnUpdate(v.root, 0.2)
    eq(v.info.label.text, W.GlyphText("mailbox") .. " · " .. L.mailbox .. " · " .. M.pair(first.position))

    -- The compass menu offers the same groups in one column.
    local button = v.travelButton
    local menu = button.menu
    s.clickButton(button)
    for i, page in ipairs(groups) do
        local tab = menu.tabs.buttons[i]
        tab.handlers.OnEnter(tab)
        tab.handlers.OnLeave(tab)
        s.clickButton(tab)
        eq(menu:IsVisible(), true)
        eq(tab.selected, true)
        -- The first group's size slider stays in settings.
        eq(#menu.rows, #page.options - (i == 1 and 1 or 0))
        eq(menu:GetHeight() <= 700, true)
        for j, row in ipairs(menu.rows) do
            eq(row:IsVisible(), true)
            eq(row.label:GetText(), page.options[j].label)
            eq(row.label:GetUnboundedStringWidth() <= row.label:GetWidth(), true)
            eq(-row.point[3]+row:GetHeight() <= menu:GetHeight(), true)
        end
    end
    -- The child switch follows its parent on both pages and keeps its value.
    s.clickButton(tabs.buttons[3])
    s.clickButton(button)
    s.clickButton(menu.tabs.buttons[3])
    local function get(scope, key) return E.Profiles.get(E.db, E.context, M.name, scope, key) end
    local parent, child = menu.rows[2], menu.rows[3]
    local row = f.rows[groups[3]][3]
    eq(child.point[2]-parent.point[2], 20)
    eq(row.icon.point[2]-f.rows[groups[3]][2].icon.point[2], 20)
    eq(f.rows[groups[3]][2].child, nil)
    eq(row.child.point[2], row.icon)
    eq(child.child, nil) -- The menu only indents.
    eq(child:IsEnabled(), false)
    eq(child.check:IsVisible(), true)
    eq(row.toggle:IsEnabled(), false)
    eq(row.value, true)
    s.clickButton(parent)
    eq(get("account", "professiontrainer"), true)
    eq(child:IsEnabled(), true)
    eq(row.toggle:IsEnabled(), true)
    s.clickButton(child)
    eq(get("account", "knownProfessions"), false)
    eq(child.check:IsVisible(), false)
    eq(row.value, false)
    eq(M.knownProfessions, false)
    E.Edit(M, "account", "professiontrainer", false)
    eq(row.toggle:IsEnabled(), false)
    eq(row.value, false)
    eq(get("account", "knownProfessions"), false)
    E.Undo()
    E.Edit(M, "character", "knownProfessions", true)
    eq(row.path:IsVisible(), true)
    eq(M.knownProfessions, true)
    s.clickButton(child)
    eq(get("character", "knownProfessions"), false)
    eq(get("account", "knownProfessions"), false)
    s.clickButton(f.scopes[2])
    s.clickButton(row.reset)
    eq(get("character", "knownProfessions"), nil)
    s.clickButton(f.scopes[1])
    s.clickButton(row.reset)
    eq(get("account", "knownProfessions"), nil)
    eq(M.knownProfessions, true)
    eq(menu:IsVisible(), false)
    s.clickButton(button)
    eq(child.check:IsVisible(), true)
    E.Edit(M, "account", "professiontrainer", false)
    s.clickButton(menu.tabs.buttons[2])
    eq(menu.rows[2].check:IsVisible(), true)
    s.clickButton(menu.rows[1])
    eq(E.Profiles.get(E.db, E.context, M.name, "account", "innkeeper"), true)
    eq(menu.rows[1].check:IsVisible(), true)
    -- Toggling keeps the group. A second opening does too.
    s.clickButton(button)
    s.clickButton(button)
    eq(menu.tabs.buttons[2].selected, true)
    eq(menu.rows[1]:IsVisible(), true)
    s.clickButton(button)

    E.Edit(M, "character", "mailbox", false)
    eq(M.travel.mailbox, nil)
    eq(M.travel.innkeeper, true)
    E.Undo()
    eq(M.travel.mailbox, true)
    E.Edit(M, "account", "mailbox", false)
    E.Edit(M, "account", "innkeeper", false)
    eq(M.travel, nil)
    eq(first:IsVisible(), false)
    eq(next(M.events.events), nil)
    eq(#E.Diagnostics.List(), 0)
end
