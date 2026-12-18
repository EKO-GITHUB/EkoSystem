local _, B = ...
local E = EkoSystem
local W, L = E.Widgets, B.L
local Browser = {}
B.BankBrowser = Browser
local panel
local rows, pitch = 9, 36

local function describe(row)
    if row.item and row:IsVisible() then W.ShowTooltip(row, row.item.name, L.bankQuantity:format(row.item.count)) end
end

local function draw()
    local offset = panel.scroll:GetValue()
    for i, row in ipairs(panel.rows) do
        local item = panel.matches[offset+i]
        row.item = item
        W.SetIcon(row.icon, item and item.icon)
        row.name:SetText(item and item.name or "")
        row.count:SetText(item and tostring(item.count) or "")
        row:SetShown(item ~= nil)
        if GameTooltip and GameTooltip:IsShown() and GameTooltip:IsOwned(row) then
            if item then describe(row) else W.HideTooltip(row) end
        end
    end
end

local function filter(query, offset)
    local f = panel
    if not f or not f:IsShown() then return end
    local saved = f.saved
    f.matches = {}
    for _, item in ipairs(saved and saved.items or {}) do
        if query == "" or E.Matches(item.name, query) then f.matches[#f.matches+1] = item end
    end
    local total = saved and #saved.items or 0
    f.empty:SetShown(#f.matches == 0)
    f.empty:SetText(not saved and L.bankFirst or total == 0 and L.bankEmpty or L.bankNoMatch)
    f.number:SetText(total > 0 and L.bankStacks:format(#f.matches, total) or "")
    f.scroll:Configure(#f.matches, offset or 0)
    draw()
end

function Browser.refresh()
    if not panel or not panel:IsVisible() then return end
    panel.saved = B.BankHistory.saved()
    local saved = panel.saved
    panel.stamp:SetText(saved and L.bankSaved:format(E.Diagnostics.Time(saved.time)) or "")
    local searchable = saved and #saved.items > 0
    if not searchable then panel.search:ClearFocus() end
    panel.search:SetShown(searchable == true)
    filter(panel.search:GetText(), panel.scroll:GetValue() or 0)
end

local function build()
    local f = W.Panel("EkoBagsBankBrowser", 760, 558, L.bankTitle, B.icon)
    local notice = W.GroupRow(f, 16, 56, 728, 80)
    W.Block(notice, 0, 0, 3, 80, W.warning)
    W.Glyph(notice, 16, 28, 24, "warning", W.warning)
    f.warning = W.Label(notice, 52, 4, 660, 72, W.font.body, W.warning)
    f.warning:SetText(L.bankReadOnly)
    f.search = W.Search(f, 16, 144, 444, function(query) filter(query) end, L.bankSearch)
    f.number = W.Label(f, 468, 144, 276, 38, W.font.small, W.muted, "RIGHT")
    f.list = CreateFrame("Frame", nil, f)
    f.list:SetSize(728, rows*pitch+4)
    f.list:SetPoint("TOPLEFT", 16, -190)
    f.scroll = W.Scrollbar(f.list, rows, pitch, draw)
    f.empty = W.Label(f.list, 24, 94, 680, 104, nil, W.muted, "CENTER")
    f.rows = {}
    for i = 1, rows do
        -- Plain frames swallow clicks without exposing native bag or item actions.
        local row = W.GroupRow(f.list, 0, 2+(i-1)*pitch, 704, pitch, i > 1)
        row.icon = W.Icon(row, 12, 6, 24)
        row.name = W.Label(row, 48, 0, 516, pitch)
        row.name:SetWordWrap(false)
        row.count = W.Label(row, 572, 0, 116, pitch, nil, W.accent, "RIGHT")
        row:EnableMouse(true)
        row:SetScript("OnEnter", describe)
        row:SetScript("OnLeave", W.HideTooltip)
        row:SetScript("OnHide", W.HideTooltip)
        f.rows[i] = row
    end
    f.stamp = W.Label(f, 16, 518, 728, 32, W.font.small, W.muted, "RIGHT")
    f.onClose = function()
        f.search:ClearFocus()
        f.search:SetText("")
        f.saved, f.matches = nil, {}
        f.scroll:Configure(0, 0)
        draw()
    end
    return f
end

local function open(button)
    if not B.active or B.failed or InCombatLockdown() or E.InventoryCursor() ~= nil then return end
    W.HideTooltip(button)
    panel = panel or build()
    panel:Show()
    Browser.refresh()
    W.FocusWindow(panel)
end

local function close()
    if panel then panel:Hide() end
end

function Browser.pause(paused)
    if paused then close() end
    if B.View.panel then B.View.panel.bank:SetState(false, not paused) end
end

function Browser.attach(cover)
    local button = W.Action(cover, 16, 0, 108, 30, "eye", L.bank, open)
    button:HookScript("OnEnter", function(self) W.ShowTooltip(self, L.bankTitle, L.bankReadOnly) end)
    button:HookScript("OnLeave", W.HideTooltip)
    button:HookScript("OnHide", W.HideTooltip)
    cover:HookScript("OnHide", close)
    cover.bank = button
end
