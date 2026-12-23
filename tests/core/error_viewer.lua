return function(newClient, eq)
    local s = newClient()
    local g, E = s.env, s.load(true)
    s.fire("PLAYER_LOGIN")
    local D, L, command = E.Diagnostics, E.L, g.SlashCmdList.EKOSYSTEM
    E.Toggle()
    local settings = g.EkoSystemOptions
    eq(settings.empty:IsVisible(), true)
    eq(settings.diagnosticHint:IsVisible(), false)
    settings.fontLarger.handlers.OnClick(settings.fontLarger)
    eq(settings.diagnostics:IsEnabled(), false)
    settings.fontCancel.handlers.OnClick(settings.fontCancel)
    eq(settings.diagnostics:IsEnabled(), true)
    for _, phrase in ipairs({ L.diagnostics, L.helpErrors, L.debug, L.copyReport, "/eko errors" }) do
        settings.search:SetText(phrase)
        eq(settings.results[1].result.key, "diagnostics")
        settings.search.handlers.OnEnterPressed(settings.search)
        eq(settings.diagnostics.selected, true)
        eq(g.EkoSystemDiagnostics, nil)
    end
    s.click(L.diagnostics)
    local f = g.EkoSystemDiagnostics
    eq(f:IsVisible(), true)
    eq(f.empty:IsVisible(), true)
    eq(f.empty:GetText(), L.errorsEmpty)
    eq(f.report:IsVisible(), false)
    eq(f.copy:IsEnabled(), false)
    eq(f.clear:IsEnabled(), false)
    eq(f.debug.value, false)
    eq(f.prev:IsEnabled(), false)
    eq(f.next:IsEnabled(), false)
    eq(f.hint:GetText(), L.errorPrivacy)
    eq(g.UISpecialFrames[#g.UISpecialFrames], "EkoSystemDiagnostics")

    f.debug.handlers.OnClick(f.debug)
    eq(f.debug.value, true)
    E.Undo()
    eq(f.debug.value, false)
    command("debug")
    eq(f.debug.value, true)
    local trace = {}
    for i = 1, 16 do trace[i] = "Interface/AddOns/EkoSystem/EkoUI/Core.lua:" .. i end
    local function capture(feature)
        D.Capture("EkoSystem", feature, "OnShow", "attempt to index a nil value", table.concat(trace, "\n"))
    end
    capture("settings")
    capture("settings")
    eq(f.summary:GetText():find(L.occurrences:format(2), 1, true) ~= nil, true)
    eq(f.page:GetText(), "1 / 1")
    eq(f.empty:IsVisible(), false)
    eq(f.report:IsVisible(), true)
    eq(f.clear:IsEnabled(), true)
    eq(f.copy:IsEnabled(), true)
    local box = f.report.box
    local report = D.Report(D.List()[1])
    eq(box:GetText(), report)
    eq(box.multiline, true)
    eq(s.typing, nil)
    eq(report:find("Core.lua:16", 1, true) ~= nil, true)
    local focus = box.SetFocus
    box.SetFocus = function() error("unavailable") end
    s.click(L.copyReport)
    eq(f.hint:GetText(), L.unavailable)
    eq(s.typing, nil)
    box.SetFocus = focus
    s.click(L.copyReport)
    eq(s.typing, box)
    eq(box.selectedText, report)
    eq(f.report.focus:IsVisible(), true)
    eq(f.hint:GetText(), L.copyHint)
    -- Typing or pasting cannot modify the report or enter the saved data.
    box.text = "private pasted input"
    box.handlers.OnTextChanged(box, true)
    eq(box:GetText(), report)
    eq(D.Report(D.List()[1]), report)
    local scroll = box:GetParent()
    scroll.handlers.OnScrollRangeChanged(scroll, 0, 49)
    eq(f.report.slider:IsVisible(), true)
    f.report.handlers.OnMouseWheel(f.report, -1)
    eq(scroll.offset, 24)
    f.report.slider:SetValue(100)
    eq(scroll.offset, 49)

    -- New arrivals leave the reader on the same error.
    capture("launcher")
    eq(f.page:GetText(), "2 / 2")
    eq(box:GetText(), report)
    eq(scroll.offset, 49)
    eq(f.prev:IsEnabled(), true)
    eq(f.next:IsEnabled(), false)
    f.prev.handlers.OnClick(f.prev)
    eq(f.page:GetText(), "1 / 2")
    eq(scroll.offset, 0)
    eq(box:GetText(), D.Report(D.List()[1]))
    eq(s.typing, nil)
    eq(f.report.focus:IsVisible(), false)
    eq(f.hint:GetText(), L.errorPrivacy)
    scroll.handlers.OnScrollRangeChanged(scroll, 0, 0)
    eq(f.report.slider:IsVisible(), false)
    f.next.handlers.OnClick(f.next)
    eq(box:GetText(), report)
    s.click(L.copyReport)
    box.handlers.OnEscapePressed(box)
    eq(f:IsShown(), false)
    eq(s.typing, nil)
    eq(box:GetText(), "")
    eq(next(f.events), nil)
    command("errors")
    eq(f.page:GetText(), "1 / 2")
    eq(f:IsVisible(), true)
    s.click(L.clearErrors)
    eq(f.empty:IsVisible(), true)
    eq(f.report:IsVisible(), false)
    eq(f.debug.value, true)
    E.Undo()
    eq(f.page:GetText(), "1 / 2")
    eq(f.copy:IsEnabled(), true)
    E.Widgets.ApplyFont(nil, 20)
    for _, size in ipairs({ {1280,720}, {1920,1080} }) do
        for _, scale in ipairs({ 1, 1.25 }) do
            g.UIParent:SetSize(size[1]/scale, size[2]/scale)
            s.fire("DISPLAY_SIZE_CHANGED")
            eq(f:GetScale()*f:GetWidth() <= g.UIParent:GetWidth()-32, true)
            eq(f:GetScale()*f:GetHeight() <= g.UIParent:GetHeight()-32, true)
        end
    end
    for _, label in ipairs({ f.title, f.summary, f.page, f.hint, f.copy.label, f.clear.label, settings.diagnostics.label }) do
        eq(label:GetStringHeight() <= label:GetHeight(), true)
    end
    s.click(L.copyReport)
    local cursor = box.SetCursorPosition
    box.SetCursorPosition = function() error("cursor changed during combat") end
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(f:IsVisible(), false)
    eq(s.typing, nil)
    eq(settings.diagnostics:IsEnabled(), false)
    command("errors")
    eq(f:IsVisible(), false)
    box.SetCursorPosition = cursor
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(settings.diagnostics:IsEnabled(), true)
    command("errors")
    -- Every localized line of a blocked action is shown and copied as text.
    s.item(2, 8952, 5, 10)
    s.mouseFocus, s.cursor = s.addBag(0, 4)[2], "item"
    g.ContainerFrameCombinedBags:Show()
    g.SpellIsTargeting = function() return true end
    g.debugstack = function() return "[C]: in function 'UseContainerItem'" end
    D.Call("EkoSystem", "test", "OnShow", function() end)
    s.fire("ADDON_ACTION_FORBIDDEN", "EkoSystem", "UNKNOWN()")
    f.selected = D.List()[1]
    D.Refresh()
    report = box:GetText()
    for _, line in ipairs({ L.reportBlocked:format("EkoSystem"), L.reportFunction:format("UseContainerItem"),
        L.reportItem:format(8952), L.reportTargeting, L.reportCursor, L.reportOpen:format("Bags"), L.reportNoCombat,
        L.occurrences:format(1), L.reportDetails, L.reportActivity, "EkoSystem / UseContainerItem / ADDON_ACTION_FORBIDDEN" }) do
        eq(report:find(line, 1, true) ~= nil, true)
    end
    eq(report:find("%%[ds]"), nil)
    s.click(L.copyReport)
    eq(box.selectedText, report)
    command("errors clear")
    eq(f.empty:IsVisible(), true)
    eq(#s.errors, 0)
end
