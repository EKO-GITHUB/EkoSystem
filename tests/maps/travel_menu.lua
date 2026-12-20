local setup = dofile("tests/maps/map.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local map, scroll = setup(s)
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local function child(parent, name)
        parent[name] = g.CreateFrame("Frame", nil, parent)
        return parent[name]
    end
    local border = child(map, "BorderFrame")
    child(border, "TitleContainer")
    child(border, "NineSlice")
    child(border, "PortraitContainer")
    child(map, "TitleCanvasSpacerFrame")
    map.id = forever and 1437 or 56
    g.Enum.UIMapType = { Continent = 2, Zone = 3 }
    g.C_Map.GetMapInfo = function() return { mapType = 3, name = "Wetlands" } end
    g.C_Map.GetAreaInfo = function(id) return "Area " .. id end
    s.fire("PLAYER_LOGIN")
    E.Widgets.ApplyFont(nil, 20)
    map:Show()
    eq(M.view, nil)
    g.SlashCmdList.EKOMAPS("")
    local settings = g.EkoSystemOptions
    settings.search:SetText("EkoMaps " .. M.L.boat)
    eq(settings.results[1].result.key, "boat")
    eq(settings.results[1].icon.texture, E.Widgets.travelSheet)
    eq(settings.results[1].icon.coords[1], 0.5)
    s.clickButton(settings.results[1])
    local rows = settings.rows[M.subpage]
    s.clickButton(rows[3].toggle)
    local v = M.view
    local button, menu = v.travelButton, v.travelButton.menu
    local function dismissed()
        eq(menu:IsVisible(), false)
        eq(menu:IsShown(), false)
        eq(next(menu.events), nil)
        eq(button.selected, false)
    end
    local function open()
        eq(button:IsVisible(), true)
        eq(button.point[2], v.gear)
        eq(button.point[3], "TOPLEFT")
        eq(button:GetHeight(), v.gear:GetHeight())
        eq(v.skin.gearInset+v.gear:GetWidth()+button:GetWidth()-button.point[4] <= -v.numbers.point[4], true)
        s.clickButton(button)
        eq(menu:IsVisible(), true)
        eq(button.selected, true)
        eq(menu.events.GLOBAL_MOUSE_DOWN, true)
    end
    local function get(scope, key)
        return E.Profiles.get(E.db, E.context, M.name, scope, key)
    end
    open()
    eq(g.EkoMapsTravelMenu, menu)
    eq(menu:GetFrameStrata(), "DIALOG")
    eq(#menu.rows, forever and 5 or 4)
    eq(#rows, #menu.rows)
    eq(rows[1].section.label.text, M.L.travel)
    if forever then
        local row, item = rows[5], menu.rows[5]
        eq(row.section.label.text, M.L.collectibles)
        eq(item.label.text, M.L.book)
        eq(item.label:GetUnboundedStringWidth() <= item.label:GetWidth(), true)
        eq(item.check:IsVisible(), false)
        eq(menu.rows[4].point[3]-item.point[3] >= 36+36, true)
        for _, glyph in ipairs({ row.icon, item.glyph }) do
            eq(glyph.texture, E.Widgets.travelSheet)
            eq(glyph.coords[1], 0)
            eq(glyph.coords[3], 0.5)
        end
        s.clickButton(item)
        eq(get("account", "book"), true)
        eq(row.value, true)
        eq(item.check:IsVisible(), true)
        eq(menu.rows[3].check:IsVisible(), true)
        E.Edit(M, "character", "book", false)
        eq(item.check:IsVisible(), false)
        s.clickButton(item)
        eq(get("character", "book"), true)
        E.Undo()
        eq(get("character", "book"), false)
        eq(get("account", "book"), true)
        eq(item.check:IsVisible(), false)
    end
    for i, key in ipairs({ "flight", "portal", "boat", "crossing" }) do
        local row, item = rows[i], menu.rows[i]
        for _, glyph in ipairs({ row.icon, item.glyph }) do
            eq(glyph.texture, E.Widgets.travelSheet)
            eq(glyph.coords[1], (i-1)/4)
        end
        eq(row.title:GetWidth(), 334)
        eq(item.label:GetText(), M.L[key])
        eq(item.label:GetUnboundedStringWidth() <= item.label:GetWidth(), true)
        eq(item.check:IsVisible(), i == 3)
        eq(item.selected, i == 3)
        item.handlers.OnEnter(item)
        item.handlers.OnLeave(item)
    end
    -- Change from one travel-only category to another without losing the menu.
    s.clickButton(menu.rows[3])
    eq(get("account", "boat"), false)
    eq(rows[3].value, false)
    eq(M.travel, nil)
    eq(menu:IsVisible(), true)
    eq(menu.rows[3].check:IsVisible(), false)
    s.clickButton(menu.rows[4])
    eq(get("account", "crossing"), true)
    eq(rows[4].value, true)
    eq(#v.travel > 0, true)
    E.Edit(M, "character", "crossing", false)
    eq(rows[4].path:IsVisible(), true)
    eq(menu.rows[4].check:IsVisible(), false)
    s.clickButton(menu.rows[4])
    eq(get("character", "crossing"), true)
    eq(menu.rows[4].check:IsVisible(), true)
    E.Undo()
    eq(get("character", "crossing"), false)
    eq(get("account", "crossing"), true)
    eq(menu.rows[4].check:IsVisible(), false)
    s.mouseDown(scroll)
    dismissed()
    eq(M.world, false)
    eq(next(M.events.events), nil)
    eq(v.root:IsVisible(), false)
    eq(border.NineSlice:GetAlpha(), 1)
    menu.rows[1].handlers.OnClick(menu.rows[1])
    eq(get("account", "flight"), nil)

    -- If combat interrupts the empty selection, defer native restoration
    -- until unlock and release both the menu and the module listeners.
    E.Edit(M, "account", "boat", true)
    open()
    s.clickButton(menu.rows[3])
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    dismissed()
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(M.world, false)
    eq(next(M.events.events), nil)
    eq(border.NineSlice:GetAlpha(), 1)

    E.Edit(M, "account", "coords", true)
    settings:Hide()
    map.full = true
    map:SetSize(1280, 720)
    open()
    for i, key in ipairs({ "flight", "portal", "boat" }) do
        s.clickButton(menu.rows[i])
        eq(get("account", key), true)
        eq(menu.rows[i].check:IsVisible(), true)
    end
    s.clickButton(button)
    dismissed()
    open()
    map:Hide()
    dismissed()
    map:Show()
    open()
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    dismissed()
    eq(button:IsVisible(), false)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    open()
    child(map, "GamepadMapTrimTexture")
    s.fire("INPUT_DEVICE_INTERFACE_TRANSITION")
    dismissed()
    eq(button:IsVisible(), false)
    map.GamepadMapTrimTexture:Hide()
    s.fire("INPUT_DEVICE_INTERFACE_TRANSITION")
    open()
    M:Disable()
    dismissed()
    eq(M.world, false)
    eq(next(M.events.events), nil)
    eq(#E.Diagnostics.List(), 0)
end
