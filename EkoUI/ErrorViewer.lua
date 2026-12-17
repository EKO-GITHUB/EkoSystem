local addon, E = ...
local D, W, L = E.Diagnostics, E.Widgets, E.L
local panel

-- Follow the selected record across arrivals and duplicate reordering.
-- Reopening the window always starts at the most recent report.
function D.Refresh()
    local f = panel
    if not f or not f:IsShown() then return end
    if InCombatLockdown() then f:Hide() return end
    local list = D.List()
    local index = 1
    for i, record in ipairs(list) do
        if record == f.selected then index = i break end
    end
    local record = list[index]
    f.index, f.selected = index, record
    f.debug:SetValue(D.Debug(), true)
    f.empty:SetShown(not record)
    f.report:SetShown(record ~= nil)
    f.summary:SetText(record and (record.module .. "    ·    " .. L.occurrences:format(record.count)) or "")
    f.page:SetText((record and index or 0) .. " / " .. #list)
    f.prev:SetState(false, index > 1)
    f.next:SetState(false, index < #list)
    f.clear:SetState(false, record ~= nil)
    f.copy:SetState(record ~= nil, record ~= nil)
    f.report:SetReport(record and D.Report(record) or "")
end

local function build()
    local f = W.Panel("EkoSystemDiagnostics", 824, 618, L.diagnostics)
    W.Block(f, 16, 58, 792, 76, W.panel)
    W.Glyph(f, 32, 84, 24, "sliders")
    W.Label(f, 72, 60, 574, 26):SetText(L.debug)
    W.Label(f, 72, 86, 574, 46, W.font.small, W.muted):SetText(L.helpDebug)
    f.debug = W.Switch(f, 668, 80, D.ToggleDebug)

    f.summary = W.Label(f, 16, 142, 548, 40, nil, W.accent)
    local function step(delta)
        local target = D.List()[f.index+delta]
        if target then f.selected = target D.Refresh() end
    end
    f.prev = W.Action(f, 568, 144, 56, 36, "prev", nil, function() step(-1) end)
    f.page = W.Label(f, 624, 144, 128, 36, nil, W.white, "CENTER")
    f.next = W.Action(f, 752, 144, 56, 36, "next", nil, function() step(1) end)

    W.Block(f, 16, 190, 792, 316, W.panel)
    f.empty = W.Label(f, 32, 294, 760, 108, nil, W.muted, "CENTER")
    f.empty:SetText(L.errorsEmpty)
    f.report = W.ReportBox(f, 32, 202, 768, 12)
    f.hint = W.Label(f, 16, 512, 792, 48, W.font.small, W.muted, "CENTER")
    f.hint:SetText(L.errorPrivacy)
    f.report.box:SetScript("OnEditFocusLost", function() f.hint:SetText(L.errorPrivacy) end)
    f.clear = W.Action(f, 16, 564, 264, 38, "reset", L.clearErrors, function(self)
        if self:IsEnabled() and self:IsVisible() and not InCombatLockdown() then D.Clear() end
    end)
    f.copy = W.Button(f, 544, 564, 264, 38, L.copyReport, function(self)
        if not self:IsEnabled() or not self:IsVisible() or InCombatLockdown() then return end
        local ok = pcall(f.report.SelectReport, f.report)
        f.hint:SetText(ok and L.copyHint or L.unavailable)
    end)
    f:HookScript("OnShow", function(self) E.Listen(self, "PLAYER_REGEN_DISABLED") end)
    f:HookScript("OnEvent", function(self, event)
        if event == "PLAYER_REGEN_DISABLED" then self:Hide() end
    end)
    f.onClose = function()
        f.selected = nil
        -- During lockdown release keyboard focus but leave the hidden field's
        -- scroll position and cursor alone until the next open.
        if InCombatLockdown() then
            f.report.text = nil
            f.report.box:ClearFocus()
        else
            f.report:SetReport("")
        end
    end
    return f
end

function D.Open()
    if InCombatLockdown() then W.Message(addon, L.locked) return end
    if not panel then panel = build() end
    panel:Show()
    W.FocusWindow(panel)
    D.Refresh()
end
