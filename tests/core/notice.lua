return function(newClient, eq)
    local s = newClient()
    local E = s.load(true)
    s.fire("PLAYER_LOGIN")
    local W, g = E.Widgets, s.env
    local delays, after = {}, g.C_Timer.After
    g.C_Timer.After = function(delay, fn)
        delays[#delays+1] = delay
        after(delay, fn)
    end
    local panel = g.CreateFrame("Frame", nil, g.UIParent)
    local notice = W.Notice(panel, 16, 42)
    eq(notice:IsShown(), false)
    eq(notice:IsMouseEnabled(), false)
    eq(notice.points.TOPLEFT[2], 16)
    eq(notice.points.TOPLEFT[3], -42)
    eq(notice.points.BOTTOMRIGHT[3], "TOPRIGHT")
    eq(notice.points.BOTTOMRIGHT[4], -16)
    eq(notice.points.BOTTOMRIGHT[5], -86)
    eq(notice.label.wordWrap, true)
    eq(notice.label.nonSpaceWrap, true)
    eq(notice.glyph.texture, W.sheet)
    for i = 1, 4 do
        eq(notice.label.fg[i], W.warning[i])
        eq(notice.glyph.vertex[i], W.warning[i])
    end

    -- One timer per message, without a frame script or a sound.
    notice:Display("First")
    eq(notice:IsVisible(), true)
    eq(notice.label.text, "First")
    eq(#delays, 1)
    eq(delays[1], 4)
    eq(notice.handlers.OnUpdate, nil)
    s.tick()
    eq(notice:IsShown(), false)

    -- A newer message restarts the time. The older timer does nothing.
    notice:Display("First")
    notice:Display("Second")
    local first, second = s.timers[1], s.timers[2]
    s.timers = {}
    first()
    eq(notice:IsVisible(), true)
    eq(notice.label.text, "Second")
    second()
    eq(notice:IsShown(), false)

    -- Closing the panel ends the message, and it never returns by itself.
    notice:Display("First")
    panel:Hide()
    eq(notice:IsShown(), false)
    panel:Show()
    eq(notice:IsVisible(), false)
    notice:Display("Second")
    s.timers[1]()
    eq(notice:IsVisible(), true)
    notice:Hide()
    s.tick()
    eq(notice:IsShown(), false)

    -- A panel can still be opening. The time runs from the request.
    panel:Hide()
    notice:Display("First")
    eq(notice:IsVisible(), false)
    panel:Show()
    eq(notice:IsVisible(), true)
    s.tick()
    eq(notice:IsShown(), false)

    -- Two lines fit the strip at every size the player can choose.
    for size = 12, 20 do
        W.ApplyFont(nil, size)
        eq(notice.label.fontSize, math.max(12, math.min(17, size-1)))
        eq(2*notice.label:GetLineHeight() <= 44, true)
    end
    eq(#s.errors, 0)
end
