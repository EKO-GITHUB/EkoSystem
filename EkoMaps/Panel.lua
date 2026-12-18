local _, M = ...
local E, L = EkoSystem, M.L
local W = E.Widgets
local panel
local rows, pitch = 6, 40

local function tooltip(button, title, hint)
    button:HookScript("OnEnter", function(self) W.ShowTooltip(self, title or self.full, hint) end)
    button:HookScript("OnLeave", W.HideTooltip)
    button:HookScript("OnHide", W.HideTooltip)
    return button
end

function M.settings()
    if not InCombatLockdown() and not M.failed then
        if panel then panel:Hide() end
        E.OpenModule(M)
    end
end

local function draw()
    local f = panel
    local offset = f.scroll:GetValue()
    for i, row in ipairs(f.rows) do
        local p = f.matches[offset+i]
        row.pointData = p
        row:SetShown(p ~= nil)
        if p then
            local location = M.mapName(p.id) .. "   ·   " .. M.pair(p)
            row.pick.label:SetText(p.name)
            row.location:SetText(location)
            row.pick.full = p.name .. "\n" .. location
            row.remove.full = L.remove .. "   ·   " .. p.name
            row.pick:SetState(p == f.source, true)
            row.remove:SetShown(not f.browse)
            if row.pick.hover then W.ShowTooltip(row.pick, row.pick.full) end
            if row.remove.hover then W.ShowTooltip(row.remove, row.remove.full) end
        end
    end
end

local function render(offset)
    local f = panel
    local guide = f.browse
    local entries = guide and f.guide or M.pins and M.places() or {}
    local matches = {}
    local filter = f.search:GetText()
    for _, p in ipairs(entries) do
        if E.Matches(p.name .. " " .. M.mapName(p.id) .. " " .. M.pair(p), filter) then
            matches[#matches+1] = p
        end
    end
    local browse = M.pins or M.explore
    f:SetSize(824, browse and 528 or 232)
    f.status:ClearAllPoints()
    f.status:SetPoint("TOPLEFT", 16, browse and -476 or -180)
    f.list:SetShown(browse)
    f.pins:SetShown(browse)
    f.explore:SetShown(browse)
    f.search:SetShown(browse)
    f.empty:SetShown(browse and #matches == 0)
    f.empty:SetText(guide and L.noGuide or L.noPins)
    f.pins:SetState(not guide and M.pins, M.pins)
    f.explore:SetState(guide, M.explore)
    f.save:SetState(false, M.pins)
    f.save.label:SetText(f.selected and E.L.apply or L.save)
    f.go:SetState(false, M.navigation)
    f.stop:SetState(false, M.destination ~= nil)
    f.place:SetState(false, M.navigation)
    f.undo:SetState(false, f.undoEdit ~= nil and E.undo == f.undoEdit)
    f.matches = matches
    f.scroll:Configure(#matches, offset or f.scroll:GetValue() or 0)
    draw()
end

-- Keep the source map fixed while editing, even if Blizzard changes maps.
-- Preserve full precision for a clicked point until its fields are edited.
local function selectPoint(p, saved, offset)
    local f = panel
    f.id = p and p.id or M.shownMap()
    f.source, f.selected = p, saved and p or nil
    f.map.full = M.mapName(f.id)
    f.map.label:SetText(f.map.full)
    f.name:SetText(p and p.name or "")
    f.x:SetText(p and ("%.2f"):format(p.x*100) or "")
    f.y:SetText(p and ("%.2f"):format(p.y*100) or "")
    f.status:SetText(saved and L.edit or M.pins and L.hint or M.navigation and L.usage or L.exploreHint)
    render(offset)
end

local function refreshList(guide)
    local f = panel
    f.browse = guide
    f.guideID = guide and M.shownMap() or nil
    f.guide = guide and M.guide(f.guideID) or nil
    f.search:SetText("")
    selectPoint(nil, nil, 0)
end

local function entered()
    local f = panel
    local x, y = f.x:GetText(), f.y:GetText()
    local p, source = M.parse(f.id, x, y), f.source
    if not p then f.status:SetText(L.invalid) return end
    if source and x == ("%.2f"):format(source.x*100) then p.x = source.x end
    if source and y == ("%.2f"):format(source.y*100) then p.y = source.y end
    return p
end

local function commit(previous, p, name)
    if M.change(previous, p, name) then
        panel.undoEdit = E.undo
        refreshList(false)
    else
        panel.status:SetText(L.invalid)
    end
end

local function build()
    local f = W.Panel("EkoMapsPlaces", 824, 528, M.name, M.icon)
    panel, M.panel = f, f
    f.rows = {}
    f.map = tooltip(CreateFrame("Frame", nil, f))
    f.map:SetPoint("TOPLEFT", 224, -10)
    f.map:SetSize(456, 34)
    f.map:EnableMouse(true)
    f.map.label = W.Label(f.map, 0, 0, 456, 34, nil, W.muted, "RIGHT")
    f.map.label:SetWordWrap(false)
    f.place = tooltip(W.Action(f, 694, 12, 32, 32, "layout", nil, M.placeRoute, "ghost"), L.place, L.sample)
    tooltip(W.Action(f, 734, 12, 32, 32, "general", nil, M.settings, "ghost"), E.L.title)
    W.Separator(f, 16, 54, 792)
    W.Label(f, 16, 58, 292, 26, W.font.small, W.muted):SetText(L.name)
    W.Label(f, 316, 58, 92, 26, W.font.small, W.muted):SetText("X %")
    W.Label(f, 416, 58, 92, 26, W.font.small, W.muted):SetText("Y %")
    f.name = W.Field(f, 16, 86, 292, 48)
    f.x = W.Field(f, 316, 86, 92, 8)
    f.y = W.Field(f, 416, 86, 92, 8)
    f.save = W.Button(f, 516, 86, 144, 38, L.save, function()
        local p = entered()
        if p then commit(f.selected, p, f.name:GetText()) end
    end):SetVariant("primary")
    f.go = W.Button(f, 668, 86, 140, 38, L.go, function()
        local p = entered()
        if not p then return end
        p.name = M.pinName(f.name:GetText()) or M.mapName(p.id) .. "   ·   " .. M.pair(p)
        M.navigate(p)
    end)
    f.here = W.Button(f, 16, 132, 248, 32, L.here, function()
        local p = M.position(M.zone())
        if not p then return f.status:SetText(E.L.unavailable) end
        selectPoint(p)
        f.name:SetFocus()
    end)
    f.new = W.Button(f, 272, 132, 236, 32, L.new, function() selectPoint() end)
    f.undo = W.Button(f, 516, 132, 144, 32, E.L.undo, function()
        if M.editable() and f.undoEdit and f.undoEdit == E.undo then E.Undo() end
    end)
    f.stop = W.Button(f, 668, 132, 140, 32, L.stop, function() M.navigate(nil) end)
    f.pins = W.Button(f, 16, 184, 176, 38, L.pins, function() refreshList(false) end):SetVariant("tab")
    f.explore = W.Button(f, 196, 184, 180, 38, L.guide, function() refreshList(true) end):SetVariant("tab")
    f.search = W.Search(f, 384, 184, 424, function() render(0) end, L.search)
    f.empty = W.Label(f, 16, 260, 792, 110, nil, W.muted, "CENTER")
    f.list = CreateFrame("Frame", nil, f)
    f.list:SetSize(792, rows*pitch+4)
    f.list:SetPoint("TOPLEFT", 16, -228)
    f.scroll = W.Scrollbar(f.list, rows, pitch, draw)
    for i = 1, rows do
        local row = W.GroupRow(f.list, 0, 2+(i-1)*pitch, 768, pitch, i > 1)
        f.rows[i] = row
        row.pick = tooltip(W.Button(row, 4, 2, 628, 36, "", function()
            selectPoint(row.pointData, not f.browse)
        end):SetVariant("item"))
        row.pick.nav = true
        row.pick.label:SetJustifyH("LEFT")
        row.pick.label:SetSize(284, 36)
        row.pick.label:SetWordWrap(false)
        row.location = W.Label(row.pick, 294, 0, 326, 36, W.font.small, W.muted, "RIGHT")
        row.location:SetWordWrap(false)
        row.remove = tooltip(W.Button(row, 640, 4, 124, 32, L.remove, function()
            if not f.browse and row.pointData then commit(row.pointData) end
        end):SetVariant("destructive"))
    end
    f.status = W.Label(f, 16, 476, 792, 46, W.font.small, W.muted)
    for _, box in ipairs({ f.name, f.x, f.y, f.search }) do
        box:SetScript("OnEnterPressed", box.ClearFocus)
    end
    f.onClose = function()
        M.endSample()
        M.updateRoute()
        f.source, f.selected, f.guide, f.matches = nil, nil, nil, {}
        draw()
    end
end

function M.open(point)
    if M.failed or InCombatLockdown() then return end
    if not M.editable() or not (M.pins or M.navigation or M.explore) then return M.settings() end
    if not panel then build() end
    refreshList(M.explore and not M.pins)
    panel:Show()
    W.FocusWindow(panel)
    if point then
        selectPoint(point)
        if M.pins then panel.name:SetFocus() end
    end
end

function M.refreshPanel()
    if not panel or not panel:IsShown() then return end
    if not M.editable() or not (M.pins or M.navigation or M.explore) then panel:Hide() return end
    if panel.selected then
        local exists
        for _, p in ipairs(M.places()) do
            if p == panel.selected then exists = true break end
        end
        if not M.pins or not exists then return refreshList(M.explore and not M.pins) end
    end
    if panel.browse and not M.explore then return refreshList(false) end
    if not panel.browse and not M.pins and M.explore then return refreshList(true) end
    M.refreshGuide()
    render()
end

-- Keep the guide in sync when the player zooms out or navigates to another
-- map. Never redirect a point they already started entering on the last map.
function M.refreshGuide()
    local f = panel
    if not f or not f:IsShown() then return end
    local id = M.shownMap()
    local changed = f.browse and f.guideID ~= id
    if changed then
        f.guideID, f.guide = id, M.guide(id)
    end
    if not f.source and f.id ~= id and f.name:GetText() == "" and f.x:GetText() == "" and f.y:GetText() == "" then
        selectPoint(nil, nil, 0)
    elseif changed then
        render(0)
    end
end
