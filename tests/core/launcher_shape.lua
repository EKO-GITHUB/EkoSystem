-- The suite E follows any addon's minimap shape without EkoMinimaps.
return function(newClient, eq)
    local s = newClient()
    local g = s.env
    function g.Minimap:SetMaskTexture() end
    g.EkoUIDB = { mapX = 0.8, mapY = 0.6 }
    local E = s.load(true)
    s.fire("PLAYER_LOGIN")
    local map = E.mapButton
    local applied, seen = 0
    E.Register({ name = "Drawing", options = {}, Disable = function() end, Apply = function()
        applied, seen = applied+1, g.GetMinimapShape and g.GetMinimapShape()
    end })
    local function at(x, y)
        eq(math.abs(map.point[4]-x) < 0.001, true)
        eq(math.abs(map.point[5]-y) < 0.001, true)
        eq(E.db.mapX, 0.8)
    end
    at(80, 60)
    local shape
    local function use(name)
        shape = name
        g.Minimap:SetMaskTexture()
        s.tick()
    end
    -- An addon can publish the shape right after setting its mask.
    g.Minimap:SetMaskTexture()
    g.GetMinimapShape = function() return shape end
    shape = "SQUARE"
    s.tick()
    at(100, 75)
    -- Modules that draw on the map hear about a new shape exactly once.
    eq(applied, 2)
    eq(seen, "SQUARE")
    g.Minimap:SetMaskTexture()
    s.tick()
    eq(applied, 2)
    -- The E sits in the top right quarter.
    for name, square in pairs({ ROUND = false, ["CORNER-TOPRIGHT"] = false, ["CORNER-TOPLEFT"] = true,
        ["CORNER-BOTTOMRIGHT"] = true, ["SIDE-RIGHT"] = false, ["SIDE-TOP"] = false, ["SIDE-LEFT"] = true,
        ["SIDE-BOTTOM"] = true, ["TRICORNER-TOPRIGHT"] = false, ["TRICORNER-TOPLEFT"] = false,
        ["TRICORNER-BOTTOMLEFT"] = true, ["TRICORNER-BOTTOMRIGHT"] = false, HEXAGON = false }) do
        use(name)
        if square then at(100, 75) else at(80, 60) end
    end
    use(nil)
    at(80, 60)
    g.GetMinimapShape = function() error("simulated") end
    use("SQUARE")
    at(80, 60)
    -- Late addons are done by the end of the loading screen.
    g.GetMinimapShape = function() return "SQUARE" end
    s.fire("LOADING_SCREEN_DISABLED")
    s.tick()
    at(100, 75)
    map.handlers.OnDragStart(map)
    map.handlers.OnUpdate(map)
    map.handlers.OnDragStop(map)
    eq(map.point[4], 100)
    eq(E.db.mapX, 1)
    eq(E.db.mapY, 0)
    g.GetMinimapShape = nil
    g.Minimap:SetSize(300, 300)
    map:GetParent().handlers.OnSizeChanged(map:GetParent())
    eq(map.point[4], 150)
    eq(#E.Diagnostics.List(), 0)
end
