local flights = dofile("tests/tools/flights.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local F, g = flights(s), s.env
    local E, T = F.enable()
    local expected = T.L.estimate:format(forever and "4:19" or "3:36")
    local function quiet()
        eq(not T.bar or not T.bar:IsShown(), true)
        eq(T.events.handlers.OnUpdate, nil)
        eq(F.idle(), true)
        eq(E.db.flightTimes, nil)
    end
    local hidden = {}
    g.issecretvalue = function(value) return value == hidden end
    F.open(true)
    eq(F.hover(2, g.UIParent), "Native fare")
    eq(F.hover(2, hidden), "Native fare")
    F.pin.forbidden = true
    eq(F.hover(2), "Native fare")
    F.pin.forbidden = nil
    F.nodes[2].isMapLayerTransition = true
    eq(F.hover(2), "Native fare")
    F.nodes[2].isMapLayerTransition = false
    F.nodes[2].state = hidden
    eq(F.hover(2), "Native fare")
    F.nodes[2].state = 1
    F.nodes[2].name = hidden
    eq(F.hover(2), "Native fare")
    F.nodes[2].name = "East"
    F.stops = { 1, hidden, 2 }
    eq(F.hover(2), "Native fare")
    F.stops = { 1, 3 }
    eq(F.hover(2), "Native fare")
    F.stops = { 1, 2 }
    eq(F.hover(2), expected)
    F.mapID = 13
    F.stops = { 1, 3 }
    eq(F.hover(3), T.L.estimate:format("0:35"))
    F.close()
    s.tick()
    F.stops = { 1, 2 }
    g.TakeTaxiNode(2)
    F.riding = true
    s.fire("PLAYER_CONTROL_LOST")
    quiet()
    F.riding = false

    -- A rejected request expires, and unrelated loss of control never starts
    -- a timer. An early landing cancels the observation immediately.
    F.open()
    eq(F.hover(2), expected)
    g.TakeTaxiNode(2)
    F.advance(5.1)
    F.riding = true
    s.fire("PLAYER_CONTROL_LOST")
    quiet()
    F.riding = false
    F.close()
    F.syncClose = true
    F.open()
    F.hover(2)
    g.TakeTaxiNode(2)
    s.fire("PLAYER_CONTROL_LOST")
    s.fire("PLAYER_MOUNT_DISPLAY_CHANGED")
    eq(T.bar, nil)
    F.advance(0.2)
    eq(T.bar, nil)
    F.riding = true
    F.advance(0.2)
    eq(T.bar:IsShown(), true)
    F.advance(300)
    eq(T.bar.detail.text, T.L.elapsed:format("5:00"))
    eq(T.bar.fill:GetWidth(), T.bar.track:GetWidth())
    g.TaxiRequestEarlyLanding()
    F.land()
    quiet()
    F.syncClose = false
    F.fly()
    F.advance(15)
    F.riding = hidden
    F.advance(0.2)
    quiet()
    F.land()
    for _, event in ipairs({ "PLAYER_DEAD", "PLAYER_LEAVING_WORLD" }) do
        F.fly(true)
        F.advance(34)
        s.fire(event)
        F.land()
        quiet()
    end
    F.fly()
    F.advance(27)
    F.riding = false
    F.advance(0.2)
    eq(T.bar:IsShown(), false)
    F.advance(0.6)
    F.land()
    quiet()
    F.fly()
    E.Edit(T, "character", "flightPaths", false)
    eq(next(T.events.events), nil)
    F.land()
    quiet()
    E.Undo()
    F.open()
    F.hover(2)
    g.TakeTaxiNode(2)
    E.Edit(T, "character", "flightPaths", false)
    quiet()
    F.close()
    E.Undo()
    F.fly(true)
    F.advance(15)
    s.fire("ADDON_ACTION_BLOCKED", "OtherAddon")
    eq(T.bar:IsShown(), true)
    s.fire("ADDON_ACTION_FORBIDDEN", T.name)
    quiet()
    E.Refresh()
    eq(T.active, false)
    eq(next(T.events.events), nil)
    eq(#s.errors, 0)

    -- The native call can clear route access just before the close event.
    local cleared = newClient()
    local empty = flights(cleared)
    local suite, tool = empty.enable()
    empty.open()
    empty.hover(2)
    cleared.env.GetNumRoutes = function() return 0 end
    cleared.env.TakeTaxiNode(2)
    empty.close()
    empty.riding = true
    empty.advance(0.2)
    eq(tool.bar:IsShown(), true)
    suite.OpenModule(tool)
    cleared.click(tool.L.move)
    eq(tool.sample, nil)
    eq(tool.bar:IsShown(), true)
    empty.land()

    local missing = newClient()
    local disabled = flights(missing)
    missing.env.UnitOnTaxi = nil
    local core, module = disabled.enable()
    eq(module.active, false)
    eq(next(module.events.events), nil)
    eq(module:Hint():find(core.L.unavailable, 1, true) ~= nil, true)
    eq(missing.env.GameTooltip.handlers.OnShow, nil)
    eq(#missing.errors, 0)

    local inactive = newClient()
    local base = inactive.load(true)
    inactive.fire("PLAYER_LOGIN")
    base.Toggle()
    local options = inactive.env.EkoSystemOptions
    options.search:SetText("EkoTools")
    eq(options.results[1].result.status, base.L.unloaded)
    eq(options.results[1]:IsEnabled(), false)
    local absent = newClient()
    local parent = absent.load(true)
    local installed = absent.env.C_AddOns.DoesAddOnExist
    absent.env.C_AddOns.DoesAddOnExist = function(name) return name ~= "EkoTools" and installed(name) end
    absent.fire("PLAYER_LOGIN")
    parent.Toggle()
    options = absent.env.EkoSystemOptions
    options.search:SetText("EkoTools")
    eq(options.results[1].result.status, parent.L.absent)
    for _, tab in pairs(options.tabs) do
        local _, bottom = tab:GetRect()
        eq(bottom >= select(2, options:GetRect())+16, true)
    end

    for _, before in ipairs({ false, true }) do
        local other = newClient()
        local trip = flights(other)
        local suite, tool = trip.enable()
        other.loaded.InFlight = true
        eq(tool:Hint():find("InFlight", 1, true) ~= nil, true)
        trip.fly()
        trip.advance(18)
        if before then
            other.fire("PLAYER_CONTROL_GAINED")
            trip.riding = false
            trip.advance(0.2)
        else
            trip.riding = false
            trip.advance(0.2)
            eq(tool.bar:IsShown(), false)
            trip.land()
        end
        eq(suite.db.flightTimes[next(suite.db.flightTimes)], 18)
        eq(trip.idle(), true)
    end
end
