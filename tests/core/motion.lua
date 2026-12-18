local flights = dofile("tests/tools/flights.lua")

return function(newClient, eq)
    local s = newClient()
    local E = s.load(true)
    s.fire("PLAYER_LOGIN")
    E.Toggle()
    local W, f = E.Widgets, s.env.EkoSystemOptions
    local map, toggle = f.mapToggle, f.motion.toggle
    local function click(button) button.handlers.OnClick(button, "LeftButton") end
    local function clock()
        local driver
        for _, frame in ipairs(s.frames) do
            if frame.handlers.OnUpdate then
                eq(driver, nil)
                driver = frame
            end
        end
        return driver
    end
    local function step(fraction)
        local driver = assert(clock())
        driver.handlers.OnUpdate(driver, W.motion.feedback * fraction)
    end
    local function x(button) return button.thumb.point[2] end
    local left, right = x(toggle), x(map)
    eq(left < right, true)
    click(map)
    eq(x(map), left)
    eq(clock(), nil)
    E.Undo()
    eq(x(map), right)
    click(toggle)
    eq(E.db.animateSwitches, true)
    eq(toggle.label.text, E.L.yes)
    step(1)
    eq(x(toggle), right)
    eq(clock(), nil)

    -- On/Off and the launcher update synchronously. An unrelated redraw
    -- doesn't restart the slide. Reversals start at the last drawn offset.
    for _, fraction in ipairs({ 0.3, 0.7 }) do
        click(map)
        eq(map.label.text, E.L.no)
        eq(E.mapButton:IsShown(), false)
        eq(x(map), right)
        step(fraction)
        local middle = x(map)
        eq(left < middle and middle < right, true)
        E.Redraw()
        eq(x(map), middle)
        click(map)
        eq(x(map), middle)
        eq(E.mapButton:IsShown(), true)
        step(0.5)
        eq(middle < x(map) and x(map) < right, true)
        step(1)
        eq(x(map), right)
        eq(clock(), nil)
    end

    -- Independent transitions share a clock and all finish on opt-out.
    click(map)
    click(f.updateToggle)
    step(0.5)
    eq(x(map), x(f.updateToggle))
    click(toggle)
    eq(clock(), nil)
    eq(x(map), left)
    eq(x(f.updateToggle), left)
    eq(E.db.animateSwitches, false)
    E.Undo()
    eq(E.db.animateSwitches, true)
    eq(clock(), nil)

    click(map)
    step(0.5)
    E.Toggle()
    eq(x(map), right)
    eq(clock(), nil)
    E.Toggle()
    click(map)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(clock(), nil)
    eq(x(map), left)
    eq(toggle:IsEnabled(), false)
    click(toggle)
    eq(E.db.animateSwitches, true)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    click(map)
    s.env.SlashCmdList.EKOSYSTEM("reset all")
    eq(toggle.value, false)
    eq(clock(), nil)
    E.Undo()
    eq(toggle.value, true)
    eq(clock(), nil)
    eq(#E.Diagnostics.List(), 0)

    -- A failed renderer must release the clock, even without another edit.
    local move = W.Transition(f, W.motion.feedback, function(n)
        if n > 0 then error("failed drawing") end
    end)
    move(0)
    move(1, true)
    step(0.5)
    eq(clock(), nil)
    eq(E.Diagnostics.List()[1].feature, "motion")

    -- Repeat after reload with just EkoTools. Keyboard navigation and Undo
    -- stay immediate even when the pointer animation is enabled.
    s = newClient()
    s.env.EkoUIDB = E.db
    local tools
    E, tools = flights(s).load()
    E.Toggle()
    f = s.env.EkoSystemOptions
    eq(f.motion.toggle.value, true)
    f.search:SetText(tools.L.paths)
    f.search.handlers.OnEnterPressed(f.search)
    eq(clock(), nil)
    local paths = f.rows.EkoTools[1].toggle
    click(paths)
    eq(tools.active, true)
    step(0.5)
    eq(left < x(paths) and x(paths) < right, true)
    E.Undo()
    eq(tools.active, false)
    eq(x(paths), left)
    eq(clock(), nil)
end
