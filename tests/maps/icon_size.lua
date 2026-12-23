local setup, minimap = dofile("tests/maps/map.lua"), dofile("tests/maps/minimap.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local map, _, canvas = setup(s)
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local t, W = minimap(s, M), E.Widgets
    local function child(parent, name)
        parent[name] = g.CreateFrame("Frame", nil, parent)
        return parent[name]
    end
    local border = child(map, "BorderFrame")
    child(border, "TitleContainer")
    child(border, "NineSlice")
    child(border, "PortraitContainer")
    child(map, "TitleCanvasSpacerFrame")
    local continent = forever and 1415 or 13
    g.Enum.UIMapType = { Continent = 2, Zone = 3 }
    g.Enum.FlightPathFaction = { Neutral = 0, Horde = 1, Alliance = 2 }
    g.UnitFactionGroup = function() return "Alliance" end
    g.C_Map.GetMapInfo = function(id) return { name = "Map", mapType = id == continent and 2 or 3 } end
    g.C_Map.GetAreaInfo = function(id) return "Area " .. id end
    local function site(name, x, y, node)
        return { name = name, position = g.CreateVector2D(x, y), nodeID = node, faction = 0 }
    end
    local nodes = { [23] = { site("Camp", 0.42, 0.6, 9001) }, [continent] = { site("Harbor", 0.2, 0.3, 9002) } }
    g.C_TaxiMap = { GetTaxiNodesForMap = function(id) return nodes[id] or {} end }
    local function set(key, value) E.Edit(M, "account", key, value) end
    local function get(scope) return E.Profiles.get(E.db, E.context, M.name, scope, "iconSize") end
    local function near(a, b) eq(math.abs(a-b) < 0.0001, true) end
    local function size(frame, value)
        near(frame.radius*2, value)
        near(frame:GetWidth(), value+2)
        near(frame:GetHeight(), value+2)
        near(frame.glyph:GetWidth(), value)
        near(frame.glyph:GetHeight(), value)
        for _, texture in ipairs(frame.children) do
            near(texture:GetWidth(), value)
            near(texture:GetHeight(), value)
            -- The ink contour stays one unit wide around the glyph.
            near(math.abs(texture.point[2]-frame.glyph.point[2]) + math.abs(texture.point[3]-frame.glyph.point[3]),
                texture == frame.glyph and 0 or 1)
        end
    end

    -- The size alone leaves Blizzard's map and every listener untouched.
    map.id = 23
    s.fire("PLAYER_LOGIN")
    map:Show()
    eq(M.iconScale, 1)
    eq(get("account"), nil)
    set("iconSize", 200)
    eq(M.iconScale, 2)
    eq(M.worldEnabled, false)
    eq(M.active, false)
    eq(M.view, nil)
    eq(M.travel, nil)
    eq(t.layer(), nil)
    eq(next(M.events.events), nil)
    set("iconSize", nil)

    set("flight", true)
    set("places", { { id = 23, x = 0.7, y = 0.7, name = "Mine" }, { id = continent, x = 0.8, y = 0.8, name = "Far" } })
    set("pins", true)
    set("navigation", true)
    M.navigate({ id = 23, x = 0.9, y = 0.9, name = "Goal" })
    local v = M.view
    local wing, pin, goal = v.pool[1], v.pool[2], v.pool[3]
    eq(wing.kind, "flight")
    eq(goal.active, true)
    size(wing, 16)

    -- Commit from the settings slider with the map open. Frames are reused.
    E.Toggle()
    local settings = g.EkoSystemOptions
    settings.search:SetText("EkoMaps " .. M.L.iconSize)
    eq(settings.results[1].result.key, "iconSize")
    s.clickButton(settings.results[1])
    eq(settings.hint.text, M.L.iconSizeHint)
    local rows = settings.rows[M.subpage]
    local row = rows[#rows]
    local slider = row.slider
    eq(slider.min, 75)
    eq(slider.max, 200)
    eq(slider.step, 5)
    eq(slider.amount.text, "100%")
    eq(row.reset:IsShown(), false)
    -- Forever adds its own flight points on the continent. Fill the pool once.
    map.id = continent
    map:OnMapChanged()
    local pooled = #v.pool
    local function drag(value)
        slider:SetValue(value)
        slider.handlers.OnMouseUp(slider, "LeftButton")
    end
    local function hover(offset)
        local p = wing.position
        map.x, map.y = p.x + offset/(canvas:GetWidth()*canvas:GetScale()), p.y
        v.root.handlers.OnUpdate(v.root, 0.2)
        return v.info:IsShown()
    end
    local function check(factor)
        map.id = 23
        map:OnMapChanged()
        eq(v.pool[1], wing)
        eq(v.pool[2], pin)
        eq(#v.pool, pooled)
        size(wing, 16*factor)
        size(pin, 24)
        size(goal, 24)
        eq(hover(8*factor-0.5), true)
        eq(hover(8*factor+0.5), false)
        -- Zoom keeps the size on screen and the hover area with it.
        canvas:SetScale(2)
        map:OnCanvasScaleChanged()
        eq(wing:GetScale(), 0.5)
        size(wing, 16*factor)
        eq(hover(8*factor-0.5), true)
        eq(hover(8*factor+0.5), false)
        canvas:SetScale(1)
        map:OnCanvasScaleChanged()
        map.id = continent
        map:OnMapChanged()
        size(wing, 12*factor)
        eq(hover(6*factor-0.5), true)
        eq(hover(6*factor+0.5), false)
        for _, frame in ipairs(v.pool) do
            if frame.position then size(frame, frame.kind and 12*factor or 24) end
        end
        map.id = 23
        map:OnMapChanged()
        -- The minimap keeps its own size.
        local count, icons = t.icons()
        eq(count, 1)
        size(icons[1], 12)
    end
    check(1)
    slider:SetValue(200)
    size(wing, 16)
    drag(200)
    eq(get("account"), 200)
    eq(slider.amount.text, "200%")
    eq(wing.kind, "flight")
    size(wing, 32)
    check(2)
    drag(75)
    size(wing, 12)
    check(0.75)
    drag(105)
    size(wing, 16.8)
    E.Undo()
    eq(get("account"), 75)
    size(wing, 12)
    eq(row.reset:IsShown(), true)
    s.clickButton(row.reset)
    eq(get("account"), nil)
    size(wing, 16)

    -- A character can differ, then follow the account again.
    drag(150)
    size(wing, 24)
    size(pin, 24)
    s.clickButton(settings.scopes[2])
    drag(75)
    eq(get("account"), 150)
    eq(get("character"), 75)
    eq(row.path:IsVisible(), true)
    size(wing, 12)
    s.clickButton(row.reset)
    eq(get("character"), nil)
    size(wing, 24)
    settings:Hide()

    -- A damaged value draws the original size.
    for _, value in ipairs({ 0, -100, 74, 201, math.huge, 0/0, "150", true, {} }) do
        set("iconSize", value)
        eq(M.iconScale, 1)
        size(wing, 16)
    end
    set("iconSize", 200)
    size(wing, 32)

    -- The compass menu holds switches only and keeps its rows in step.
    local menu = v.travelButton.menu
    s.clickButton(v.travelButton)
    eq(#menu.rows, #M.subpage.options-1)
    local last = menu.rows[#menu.rows]
    eq(last.label:GetText(), M.L.minimapIcons)
    eq(menu:GetHeight(), -last.point[3]+last:GetHeight()+6)
    for _, item in ipairs(menu.rows) do eq(item.label:GetText() ~= M.L.iconSize, true) end
    s.clickButton(last)
    eq(M.minimapIcons, false)
    eq(last.check:IsVisible(), false)
    s.clickButton(last)
    eq(M.minimapIcons, true)
    eq(get("account"), 200)
    s.clickButton(v.travelButton)

    -- Combat waits. Disable and re-enable draw from the saved value.
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    set("iconSize", 75)
    eq(get("account"), 200)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    size(wing, 32)
    M:Disable()
    eq(M.iconScale, 1)
    eq(M.world, false)
    eq(wing:IsVisible(), false)
    eq(next(M.events.events), nil)
    E.Refresh()
    size(wing, 32)
    eq(#v.pool, pooled)
    set("pins", false)
    set("navigation", false)

    if forever then
        -- A boat stays just clear of a flight point in the same harbor.
        set("boat", true)
        map.id = continent
        for _, percent in ipairs({ 75, 100, 200 }) do
            set("iconSize", percent)
            map:OnMapChanged()
            local gap, moved = 12*percent/100+2, 0
            for _, frame in ipairs(v.pool) do
                if frame.position and frame.kind == "boat" and (frame.shiftX ~= 0 or frame.shiftY ~= 0) then
                    moved = moved+1
                    local closest = math.huge
                    for _, other in ipairs(v.pool) do
                        if other.position and other.kind == "flight" then
                            closest = math.min(closest, math.abs(math.max(
                                math.abs((frame.position.x-other.position.x)*1000+frame.shiftX),
                                math.abs((frame.position.y-other.position.y)*660+frame.shiftY))-gap))
                        end
                    end
                    near(closest, 0)
                end
            end
            eq(moved > 0, true)
        end

        -- Compare every service with a plain search over all earlier markers.
        -- It catches a grid too small for the size, and any wider spread.
        local steps = { {0, 0}, {1, 0}, {-1, 0}, {0, 1}, {0, -1}, {1, 1}, {-1, 1}, {1, -1}, {-1, -1},
            {2, 0}, {-2, 0}, {0, 2}, {0, -2} }
        for _, key in ipairs({ "crossing", "dungeon", "book" }) do set(key, true) end
        for _, key in ipairs(M.serviceKinds) do set(key, true) end
        local function verify(percent, zoom)
            local symbol = 16*percent/100
            local pitch, w, h = symbol+2, 1000*zoom, 660*zoom
            local placed, moved, far = {}, 0, 0
            for _, frame in ipairs(v.pool) do
                local p = frame.position
                if p then
                    size(frame, symbol)
                    local x, y = p.x*w, p.y*h
                    if p.service then
                        local sx, sy = 0, 0
                        for _, step in ipairs(steps) do
                            local px, py = x+step[1]*pitch, y+step[2]*pitch
                            local free = px >= symbol/2 and px <= w-symbol/2 and py >= symbol/2 and py <= h-symbol/2
                            for _, q in ipairs(placed) do
                                if math.abs(q[1]-px) < symbol and math.abs(q[2]-py) < symbol then free = false break end
                            end
                            if free then sx, sy = step[1]*pitch, step[2]*pitch break end
                        end
                        near(frame.shiftX, sx)
                        near(frame.shiftY, sy)
                        local shift = math.max(math.abs(sx), math.abs(sy))
                        if shift > 0 then moved = moved+1 end
                        far = math.max(far, shift)
                    elseif p.kind == "book" or p.kind == "dungeon" then
                        for _, q in ipairs(placed) do
                            eq(math.max(math.abs(q[1]-x-frame.shiftX), math.abs(q[2]-y-frame.shiftY)) >= symbol, true)
                        end
                    end
                    placed[#placed+1] = { x+frame.shiftX, y+frame.shiftY }
                end
            end
            eq(far <= pitch*2, true)
            return moved, #placed
        end
        local crowded = {}
        for _, percent in ipairs({ 75, 100, 200 }) do
            set("iconSize", percent)
            for _, id in ipairs({ 1453, 1455, 1429 }) do
                map.id = id
                map:OnMapChanged()
                for _, zoom in ipairs({ 1, 3 }) do
                    canvas:SetScale(zoom)
                    map:OnCanvasScaleChanged()
                    local moved, count = verify(percent, zoom)
                    if id == 1455 and zoom == 1 then crowded[percent] = moved end
                    eq(count, #v.travel)
                end
                canvas:SetScale(1)
                map:OnCanvasScaleChanged()
            end
        end
        eq(crowded[75] > 0 and crowded[75] < crowded[200], true)
        -- A travel marker still wins over a large service it touches.
        map.id = 1455
        map:OnMapChanged()
        local flight, service = v.pool[1]
        for _, frame in ipairs(v.pool) do
            if frame.position and frame.position.service then service = frame break end
        end
        service.position.x, service.position.y = flight.position.x+15/1000, flight.position.y
        service.shiftX, service.shiftY = 0, 0
        map.x, map.y = flight.position.x+15/1000, flight.position.y
        v.root.handlers.OnUpdate(v.root, 0.2)
        eq(v.info.label.text, flight.position.name)
    end
    eq(#E.Diagnostics.List(), 0)
    eq(#s.errors, 0)
end
