local setup, world = dofile("tests/maps/map.lua"), dofile("tests/maps/world.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local map = setup(s)
    local w = world(s)
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local L, W = M.L, E.Widgets
    g.UnitFactionGroup = function() return "Alliance" end
    g.C_TradeSkillUI = { GetTradeSkillDisplayName = function(line) return "Skill " .. line end }
    s.fire("PLAYER_LOGIN")
    local function set(key, value) E.Edit(M, "account", key, value) end
    local function near(a, b) eq(math.abs(a-b) < 0.0001, true) end
    if forever then
        for _, kind in ipairs(M.serviceKinds) do M.services[kind] = {} end
        M.services.innkeeper = { [100] = "H50005000", [101] = "A50009000" }
        M.services.mailbox = { [100] = "B50006000" }
        local index = M.travelData()
        for id in pairs(index) do index[id] = nil end
        for id in pairs(w.zones) do index[id] = {} end
    end
    w.node("Tower", 0, 1000)
    set("navigation", true)
    eq(M.travel, nil)
    eq(w.reads+w.taxi, 0)

    -- The search finds the switch by its new caption.
    g.SlashCmdList.EKOMAPS("help")
    M.settings()
    local options = g.EkoSystemOptions
    options.search:SetText("EkoMaps " .. L.nearest)
    eq(options.results[1].result.key, "navigation")
    options:Hide()
    eq(w.reads+w.taxi, 0)

    M.open()
    local f = M.panel
    local finder, buttons = f.finder, f.finder.buttons
    eq(#buttons, forever and 6 or 1)
    eq(finder.label.text, L.nearest)
    local function layout(columns)
        for _, size in ipairs({ 12, 15, 20 }) do
            W.ApplyFont(nil, size)
            eq(finder:IsVisible(), true)
            eq(finder.label:GetUnboundedStringWidth() <= finder.label:GetWidth(), true)
            eq(-f.editor.point[3]+f.editor:GetHeight() <= -finder.point[3], true)
            local below = f.list:IsVisible() and f.search or f.status
            eq(-finder.point[3]+finder:GetHeight()+8 <= -below.point[3], true)
            for i, b in ipairs(buttons) do
                eq(b.label.text, M.targets[i].label)
                eq(b.label:GetUnboundedStringWidth() <= b.label:GetWidth(), true)
                eq(select(2, b.label:GetFont()) >= 11, true)
                eq(b.point[2]+b:GetWidth() <= finder:GetWidth()+0.001, true)
                eq(-b.point[3]+b:GetHeight() <= finder:GetHeight(), true)
                eq(-b.point[3] >= finder.label:GetHeight(), true)
                local column = (i-1)%columns
                eq(column == 0 or b.point[2] >= buttons[i-1].point[2]+buttons[i-1]:GetWidth()+4-0.001, true)
                eq(i <= columns or -b.point[3] >= -buttons[i-columns].point[3]+buttons[i-columns]:GetHeight()+4, true)
            end
            for _, text in ipairs({ L.nearestNone, L.noPosition }) do
                f.status:SetText(text)
                eq(f.status:GetStringHeight() <= f.status:GetHeight(), true)
            end
        end
    end
    -- The dialog scales down on a small screen and keeps its margin.
    local function screen()
        eq(f:GetWidth()*f:GetScale() <= g.UIParent:GetWidth()-32+0.001, true)
        eq(f:GetHeight()*f:GetScale() <= g.UIParent:GetHeight()-32+0.001, true)
        eq(f:GetScale() >= 0.9, true)
    end
    eq(f:GetWidth(), 664)
    layout(3)
    set("pins", true)
    set("explore", true)
    eq(f:GetWidth(), 880)
    layout(3)
    f:Hide()
    g.UIParent:SetSize(1280, 720)
    M.open()
    screen()

    -- A failure explains itself and keeps the draft and the destination.
    f.pair:SetText("12, 34")
    f.name:SetText("Draft")
    M.navigate({ id = 102, x = 0.5, y = 0.5, name = "Kept" }, true)
    screen()
    local kept = M.destination
    local function fails(text)
        s.clickButton(buttons[1])
        eq(f:IsVisible(), true)
        eq(f.status.text, text)
        eq(f.status.fg[1], W.warning[1])
        eq(f.edge:IsVisible(), true)
        eq(M.destination, kept)
        eq(f.pair.text, "12, 34")
        eq(f.name.text, "Draft")
        eq(f.active.label.text, "Kept   ·   South   ·   50.0, 50.0")
    end
    local nodes = w.nodes
    w.nodes = {}
    fails(L.nearestNone)
    w.nodes, s.player[100] = nodes, nil
    fails(L.noPosition)
    s.player[100] = { 0.5, 0.5 }
    f.pair:SetText("12, 35")
    eq(f.status.text, L.startHint)
    eq(f.edge:IsVisible(), false)

    buttons[1].handlers.OnEnter(buttons[1])
    eq(g.GameTooltip.text, L.flightMaster)
    eq(g.GameTooltip.hint, L.nearestHint)

    -- A click starts guidance across the border and closes the dialog.
    s.clickButton(buttons[1])
    eq(f:IsShown(), false)
    eq(g.GameTooltip:IsShown(), false)
    eq(M.destination.id, 103)
    eq(M.destination.name, "Tower · East")
    near(M.destination.x, 250/1500)
    near(M.destination.y, 0.5)
    eq(M.route.title.text, "Tower · East")
    eq(M.route.detail.text, L.distance:format(L.compass:match("^%S+ %S+ (%S+)"), 1000))
    eq(M.travel, nil)
    M.open()
    eq(f.active.label.text, "Tower · East   ·   16.7, 50.0")
    if forever then
        s.clickButton(buttons[2])
        eq(M.destination.id, 101)
        eq(M.destination.name, L.oneInnkeeper .. " · North")
        eq(M.route.detail.text, L.distance:format(L.compass:match("^%S+"), 600))
        M.open()
        s.clickButton(buttons[4])
        eq(M.destination.id, 100)
        eq(M.destination.name, L.oneMailbox)
        for _, p in ipairs({ L.oneInnkeeper, L.oneRepair, L.oneMailbox, L.oneClassTrainer, L.oneProfessionTrainer }) do
            eq(p:find("|", 1, true), nil)
        end
        M.open()
    end

    -- A map pick keeps the short form. Saving the pin returns to the full one.
    map.id = 100
    map:Show()
    s.mouseFocus = map.ScrollContainer
    s.fire("GLOBAL_MOUSE_DOWN", "MiddleButton")
    eq(f.quick, true)
    eq(finder:IsVisible(), false)
    eq(-f.status.point[3], 204)
    s.clickButton(f.save)
    eq(finder:IsVisible(), true)
    set("navigation", false)
    eq(f:IsVisible(), true)
    eq(finder:IsVisible(), false)
    eq(-f.search.point[3], 204)
    eq(M.destination, nil)
    eq(#E.Diagnostics.List(), 0)
end
