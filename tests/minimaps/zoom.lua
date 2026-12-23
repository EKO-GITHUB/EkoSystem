local install = dofile("tests/minimaps/client.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local x = install(s, forever)
    local E, M = x.load()
    local map = s.env.Minimap
    x.zoom(3)
    x.advance(60)
    eq(map.zoom, 3)
    eq(next(x.timers), nil)

    -- Start from the current view, and restart after every zoom.
    E.Edit(M, "account", "zoom", 5)
    x.advance(4)
    x.zoom(5)
    x.advance(4)
    eq(map.zoom, 5)
    E.Refresh()
    x.advance(1)
    eq(map.zoom, 0)
    -- Blizzard's wheel zoom clicks this button, so it must work again.
    eq(map.ZoomIn:IsEnabled(), true)
    eq(map.ZoomOut:IsEnabled(), false)
    eq(next(x.timers), nil)
    -- Indoor and outdoor views change without a call from Lua.
    s.combat = true
    map.zoom = 2
    s.fire("MINIMAP_UPDATE_ZOOM")
    x.advance(5)
    eq(map.zoom, 0)
    s.combat = false

    E.Edit(M, "account", "zoom", 20)
    x.zoom(1)
    x.advance(10)
    eq(map.zoom, 1)
    E.Undo()
    x.advance(5)
    eq(map.zoom, 0)
    x.zoom(1)
    E.Edit(M, "account", "zoom", 0)
    x.advance(60)
    eq(map.zoom, 1)
    x.zoom(2)
    s.fire("MINIMAP_UPDATE_ZOOM")
    eq(next(x.timers), nil)
    -- An unknown saved value behaves like Off.
    E.Edit(M, "account", "zoom", "soon")
    x.zoom(4)
    eq(next(x.timers), nil)
    eq(#E.Diagnostics.List(), 0)

    local broken = newClient()
    x = install(broken, forever)
    E, M = x.load()
    E.Edit(M, "account", "zoom", 5)
    E.Edit(M, "account", "header", true)
    broken.env.Minimap.SetZoom = function() error("simulated") end
    broken.env.Minimap.zoom = 2
    broken.fire("MINIMAP_UPDATE_ZOOM")
    x.advance(5)
    eq(M.zoom.failed, true)
    eq(M.header.active, true)
    eq(M:Hint(), M.L.zoom .. "   /   " .. E.L.unavailable)

    local missing = newClient()
    x = install(missing, forever)
    missing.env.Minimap.GetZoom = nil
    E, M = x.load()
    E.Edit(M, "account", "zoom", 5)
    eq(M.zoom.delay, nil)
    eq(M:Hint(), M.L.zoom .. "   /   " .. E.L.unavailable)
    eq(#E.Diagnostics.List(), 0)
end
