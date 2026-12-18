local setup = dofile("tests/maps/map.lua")

return function(newClient, eq)
    local s = newClient()
    local map = setup(s)
    local g, E = s.env, s.load()
    s.loadAddon("EkoTools")
    local M = s.loadAddon("EkoMaps")
    s.fire("PLAYER_LOGIN")
    eq(#E.modules, 4)
    local command = g.SlashCmdList.EKOMAPS
    command("10 10")
    eq(M.destination, nil)
    E.Edit(M, "account", "navigation", true)
    eq(M.view.root:IsVisible(), false)
    eq(M.events.handlers.OnUpdate, nil)
    eq(M.mini, nil)
    for _, input in ipairs({ "-1 40", "40.5 103", "0x0 5", "1e2 2", "1 2 3", "text", "NaN 5", "1 2.4.5" }) do
        command(input)
        eq(M.destination, nil)
    end
    command("  50,0   60 ")
    eq(M.destination.id, 23)
    eq(M.route.detail.text, "E   ·   100 yd")
    eq(M.route.arrow:IsShown(), false)
    eq(M.route.title.text, "50.0, 60.0")
    eq(M.route:IsMouseEnabled(), false)
    eq(#M.places(), 0)
    s.moving = true
    s.fire("PLAYER_STARTED_MOVING")
    s.player[23] = { 0.5, 0.4 }
    M.events.handlers.OnUpdate(M.events, 0.2)
    eq(M.route.detail.text, "S   ·   100 yd")
    s.player[23] = { 0.5, 0.6 }
    s.moving = false
    s.fire("PLAYER_STOPPED_MOVING")
    eq(M.route.detail.text, M.L.arrived)
    eq(M.events.handlers.OnUpdate, nil)
    map:Show()
    map.forbidden = true
    command("10 0")
    eq(M.destination.id, 23)
    eq(M.destination.x, 0.5)
    map.forbidden = false
    command("10 0")
    eq(M.destination.id, 12)
    eq(M.route.detail.text, "N   ·   100 yd")
    eq(M.view.pool[1].position, M.destination)
    s.player[12] = nil
    s.fire("PLAYER_MAP_CHANGED", 12, 23)
    eq(M.route.title.text, "10.0, 0.0")
    eq(M.route.detail.text, "Zone 12")
    s.player[12] = { 0, 0.1 }
    g.C_Map.GetMapWorldSize = nil
    E.Refresh()
    eq(M.route.detail.text, "You 0.0, 10.0")
    command("")
    local f = M.panel
    eq(f.save:IsEnabled(), false)
    eq(f.list:IsShown(), false)
    eq(f:GetHeight() < 300, true)
    eq(-f.status.point[3]+f.status:GetHeight() <= f:GetHeight()-8, true)
    f.name:SetText("Lookout")
    f.x:SetText("10")
    f.y:SetText("0")
    f.go.handlers.OnClick(f.go)
    eq(M.destination.name, "Lookout")
    command("")
    f.place.handlers.OnClick(f.place)
    eq(M.sample:IsVisible(), true)
    eq(M.route:IsShown(), false)
    M.sample.handlers.OnDragStart(M.sample)
    M.sample.handlers.OnDragStop(M.sample)
    eq(M.sample:IsShown(), false)
    eq(M.route:IsShown(), true)
    eq(M.route.point[1], "TOP")
    eq(M.route.point[3], "BOTTOMLEFT")
    local oldX = M.route.point[4]
    f.place.handlers.OnClick(f.place)
    M.sample.handlers.OnMouseUp(M.sample, "RightButton")
    eq(M.route.point[3], "CENTER")
    E.Undo()
    eq(M.route.point[4], oldX)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    command("50 50")
    eq(M.destination.x, 0.1)
    eq(f:IsVisible(), false)
    eq(M.route:IsShown(), false)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(M.route:IsShown(), true)
    command("clear")
    eq(M.route:IsShown(), false)
    eq(M.view.pool[1]:IsShown(), false)
    command("15 25")
    E.Edit(M, "character", "navigation", false)
    eq(M.destination, nil)
    eq(M.view.root:IsShown(), false)
    E.Undo()
    eq(M.navigation, true)
    eq(M.destination, nil)
    eq(#E.Diagnostics.List(), 0)

    local partial = newClient()
    local core = partial.load()
    partial.env.C_AddOns.DoesAddOnExist = function(name) return name == "EkoMaps" end
    partial.fire("PLAYER_LOGIN")
    core.Toggle()
    local window = partial.env.EkoSystemOptions
    eq(window.tabs.EkoMaps:IsEnabled(), false)
    eq(window.tabs.EkoMaps.icon.gray, true)
    for _, item in pairs(window.tabs) do
        eq(-item.point[3]+item:GetHeight() <= window:GetHeight()-16, true)
    end
    window.search:SetText("EkoMaps")
    eq(window.results[1]:IsEnabled(), false)
    eq(window.results[1].result.status, core.L.unloaded)
end
