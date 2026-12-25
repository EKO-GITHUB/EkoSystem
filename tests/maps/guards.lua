local setup = dofile("tests/maps/map.lua")
local function click(b)
    assert(b:IsVisible() and b:IsEnabled(), b.label:GetText())
    b.handlers.OnClick(b)
end

return function(newClient, eq)
    local s = newClient()
    local g, E = s.env, s.load(true)
    local M = s.loadAddon("EkoMaps")
    s.fire("PLAYER_LOGIN")
    local function change(name, value) E.Edit(M, "account", name, value) end
    change("minimap", true)
    eq(M.mini:IsShown(), false)
    eq(M.view, nil)
    change("minimap", false)
    change("pins", true)
    eq(M.events.events.ADDON_LOADED, true)
    eq(M:Hint(), E.L.unavailable)
    local map, scroll, canvas = setup(s)
    map:SetScale(0.9)
    map:SetAlpha(0.8)
    s.fire("ADDON_LOADED", "Blizzard_WorldMap")
    eq(M.events.events.ADDON_LOADED, nil)
    eq(M.view.root:IsShown(), false)
    change("scale", 120)
    change("opacity", 80)
    change("fade", true)
    map:Show()
    local function near(actual, expected) eq(math.abs(actual-expected)<0.00001, true) end
    eq(M.view.button.label:IsVisible(), true)
    near(map:GetScale(), 1.08)
    near(map:GetAlpha(), 0.64)
    E.Refresh()
    near(map:GetScale(), 1.08)
    near(map:GetAlpha(), 0.64)
    s.fire("PLAYER_STARTED_MOVING")
    near(map:GetAlpha(), 0.36)
    s.fire("PLAYER_STOPPED_MOVING")
    near(map:GetAlpha(), 0.64)
    map.full = true
    map:SetSize(1700, 980)
    eq(M.view.button.label:IsVisible(), false)
    near(map:GetScale(), 0.9)
    near(map:GetAlpha(), 0.8)
    map.full = false
    map:SetSize(800, 560)
    near(map:GetScale(), 1.08)
    map:SetAlpha(0.7)
    map:Hide()
    near(map:GetScale(), 0.9)
    near(map:GetAlpha(), 0.7)
    map.protected = true
    map:Show()
    near(map:GetScale(), 0.9)
    near(map:GetAlpha(), 0.7)
    map:Hide()
    map.protected = false
    map:Show()
    near(map:GetAlpha(), 0.56)
    s.loaded.Leatrix_Maps, s.loaded.TomTom = true, true
    eq(M:Hint():find("Leatrix_Maps", 1, true) ~= nil, true)
    eq(M:Hint():find("TomTom", 1, true) ~= nil, true)
    local secret = {}
    g.issecretvalue = function(value) return value == secret end
    g.issecrettable = function(t) return t.restricted end
    local function pick() s.fire("GLOBAL_MOUSE_DOWN", "MiddleButton") end
    s.cursor = "item"
    pick()
    s.cursor, s.outside = nil, true
    pick()
    s.outside, s.mouseFocus = nil, map
    pick()
    s.mouseFocus, map.x = scroll, secret
    pick()
    map.x, map.id = 0.212345, secret
    pick()
    eq(M.panel, nil)
    map.id = 12
    s.player[12] = { secret, 0.75 }
    eq(M.position(12), nil)
    eq(M.region(M.point(12, 0.5, 0.5)), "Forest")
    g.C_Map.GetPlayerMapPosition = function() return { restricted = true, GetXY = function() error() end } end
    eq(M.position(12), nil)
    g.C_Map.GetAreaInfo = function() error("unavailable") end
    g.C_Map.GetMapInfoAtPosition = function() return { name = secret } end
    eq(M.region(M.point(12, 0.125, 0.25)), nil)
    g.C_AreaPoiInfo.GetAreaPOIForMap = function() return secret end
    g.C_EncounterJournal.GetDungeonEntrancesForMap = function() return { secret, { name = secret } } end
    g.C_Map.GetMapLinksForMap = nil
    eq(#M.guide(12), 0)
    pick()
    local f = M.panel
    eq(f.go:IsEnabled(), false)
    click(f.here)
    eq(f.status.text, E.L.unavailable)
    f.pair:SetText("21.23, 45.67")
    f.name:SetText("Point")
    click(f.save)
    eq(M.places()[1].x, 0.212345)
    eq(M.places()[1].y, 45.67/100)
    click(f.undo)
    eq(#M.places(), 0)
    f.pair:SetText("101, 100")
    f.name:SetText("Unknown")
    eq(f.save:IsEnabled(), false)
    eq(f.status.text, M.L.badPair)
    f.pair:SetText("0,25 100")
    for _, name in ipairs({ "   ", "a|Hitem:10|h", "x\nb", string.rep("ö",49) }) do
        f.name:SetText(name)
        eq(f.save:IsEnabled(), false)
        eq(f.status.text, M.L.badName)
        f.name.handlers.OnEnterPressed(f.name)
        eq(#M.places(), 0)
    end
    f.name:SetText(string.rep("Ö",48))
    click(f.save)
    eq(#M.places(), 1)
    eq(M.places()[1].x, 0.0025)
    eq(M.places()[1].y, 1)
    for i = 1, 7 do M.change(nil, M.point(12, 0.3, 0.8), "Test " .. i) end
    eq(f.scroll:IsVisible(), true)
    f.list.handlers.OnMouseWheel(f.list, -1)
    eq(f.rows[1].pointData, M.places()[2])
    f.scroll:SetValue(2)
    eq(f.rows[6].pointData, M.places()[8])
    f.search:SetText("Test 7")
    eq(f.scroll:GetValue(), 0)
    eq(f.scroll:IsVisible(), false)
    eq(f.rows[2]:IsShown(), false)
    eq(f.rows[1].pointData.name, "Test 7")
    f.pair:SetFocus()
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(f:IsShown(), false)
    eq(s.typing, nil)
    eq(M.view.pool[1]:IsVisible(), true)
    eq(M.events.handlers.OnUpdate, nil)
    pick()
    eq(f:IsShown(), false)
    map:Hide()
    near(map:GetScale(), 0.9)
    near(map:GetAlpha(), 0.7)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    near(map:GetScale(), 0.9)
    near(map:GetAlpha(), 0.7)
    map:Show()
    M:Disable()
    eq(next(M.events.events), nil)
    eq(M.view.root.handlers.OnUpdate, nil)
    eq(M.view.root:IsVisible(), false)
    eq(M.view.pool[1]:IsVisible(), false)
    near(map:GetScale(), 0.9)
    near(map:GetAlpha(), 0.7)
    map:Hide()
    map:Show()
    eq(M.view.root:IsShown(), false)
    eq(#E.Diagnostics.List(), 0)

    -- A protected call can return normally. Respect the separate block signal.
    map.SetScale = function(self)
        self.attempts = (self.attempts or 0)+1
        s.fire("ADDON_ACTION_BLOCKED", M.name, "WorldMapFrame:SetScale()")
    end
    E.Refresh()
    eq(M.blocked.Scale, true)
    E.Refresh()
    map:Hide()
    map:Show()
    eq(map.attempts, 1)
    eq(E.Diagnostics.List()[1].module, M.name)
end
