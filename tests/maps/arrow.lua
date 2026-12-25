local setup = dofile("tests/maps/map.lua")

return function(newClient, eq)
    local s = newClient()
    setup(s)
    local g, E = s.env, s.load(true)
    local facing, reads = 0, 0
    g.GetPlayerFacing = function() return facing end
    local position = g.C_Map.GetPlayerMapPosition
    g.C_Map.GetPlayerMapPosition = function(...)
        reads = reads+1
        return position(...)
    end
    local M = s.loadAddon("EkoMaps")
    s.fire("PLAYER_LOGIN")
    E.Edit(M, "account", "navigation", true)
    local command = g.SlashCmdList.EKOMAPS
    command("50 60")
    local bar = M.route
    eq(bar.point[3], "CENTER")
    eq(bar.point[4], 0)
    eq(bar.point[5] > 0, true)
    eq(bar:GetWidth() < 200 and bar:GetHeight() < 64, true)
    eq(bar:IsMouseEnabled(), false)
    eq(bar.arrow:IsMouseEnabled(), false)
    eq(bar.arrow:IsVisible(), true)
    eq(bar.detail.text, M.L.range:format(100))
    eq(M.events.handlers.OnUpdate, nil)
    -- Check rendered line endpoints, including continuously changing facing
    -- with no movement event or additional map reads.
    local shaft
    for _, child in ipairs(bar.arrow.children) do
        if child.kind == "Line" then shaft = child break end
    end
    local function points(x, y)
        eq(math.abs(shaft.endPoint[3]-11*x) < 0.00001, true)
        eq(math.abs(shaft.endPoint[4]-11*y) < 0.00001, true)
    end
    points(1, 0)
    local before = reads
    local function turn(value)
        facing = value
        bar.handlers.OnUpdate(bar, 0.016)
    end
    turn(math.pi/2)
    points(0, -1)
    turn(math.pi)
    points(-1, 0)
    turn(1.5*math.pi)
    points(0, 1)
    turn(1.75*math.pi)
    points(math.sqrt(0.5), math.sqrt(0.5))
    eq(reads, before)
    local secret = {}
    g.issecretvalue = function(value) return value == secret end
    turn(secret)
    eq(bar.arrow:IsShown(), false)
    eq(bar.detail.text, M.L.distance:format(M.L.compass:match("^%S+ %S+ (%S+)"), 100))
    turn(nil)
    eq(bar.arrow:IsShown(), false)
    turn(0)
    eq(bar.arrow:IsShown(), true)
    points(1, 0)
    command("50 40")
    points(math.sqrt(0.5), math.sqrt(0.5))
    eq(bar.detail.text, M.L.range:format(141))
    s.moving = true
    s.fire("PLAYER_STARTED_MOVING")
    s.player[23] = { 0.5, 0.6 }
    M.events.handlers.OnUpdate(M.events, 0.2)
    points(0, 1)
    s.moving = false
    s.fire("PLAYER_STOPPED_MOVING")
    eq(M.events.handlers.OnUpdate, nil)
    turn(math.pi)
    points(0, -1)
    command("50 60")
    eq(bar.detail.text, M.L.arrived)
    eq(bar.arrow:IsShown(), false)
    eq(bar.handlers.OnUpdate, nil)

    g.UIParent:SetSize(1280, 720)
    E.Edit(M, "account", "position", { x = 0.25, y = 0.75 })
    local long = string.rep("界", 48)
    command("20 10 " .. long)
    eq(bar.title.text, long)
    eq(bar.title.nonSpaceWrap, true)
    eq(bar:GetWidth() <= 256, true)
    eq(bar.point[4], 320)
    eq(bar.point[5], 540)
    g.UIParent:SetSize(1920, 1080)
    s.fire("UI_SCALE_CHANGED")
    eq(bar.point[4], 480)
    eq(bar.point[5], 810)
    command("")
    M.placeRoute()
    eq(M.sample.arrow:IsVisible(), true)
    eq(M.sample.handlers.OnUpdate, nil)
    eq(bar.handlers.OnUpdate, nil)
    M.panel:Hide()
    eq(bar:IsShown(), true)
    eq(type(bar.handlers.OnUpdate), "function")
    -- The arrow keeps turning in combat. A refused heading there is not final.
    local getFacing = g.GetPlayerFacing
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(type(bar.handlers.OnUpdate), "function")
    eq(bar:IsShown(), true)
    g.GetPlayerFacing = function() error("blocked") end
    turn(0)
    eq(bar.handlers.OnUpdate, nil)
    eq(bar.arrow:IsShown(), false)
    g.GetPlayerFacing = getFacing
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(bar.arrow:IsShown(), true)
    eq(type(bar.handlers.OnUpdate), "function")
    command("clear")
    eq(bar.handlers.OnUpdate, nil)
    eq(bar:IsShown(), false)
    command("50 40")
    local failures = 0
    g.GetPlayerFacing = function() failures = failures+1 error("blocked") end
    turn(0)
    eq(bar.handlers.OnUpdate, nil)
    eq(bar.arrow:IsShown(), false)
    E.Refresh()
    eq(failures, 1)
    M:Disable()
    eq(bar:IsVisible(), false)
    eq(#E.Diagnostics.List(), 0)
end
