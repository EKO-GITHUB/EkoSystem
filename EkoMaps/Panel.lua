local _, M = ...
local E, L = EkoSystem, M.L
local W = E.Widgets
local panel
local rows, pitch = 6, 40
local width = 880
local inside = width-32
local listHeight = rows*pitch+4
local coordinateWidth, locationWidth = 148, 172

local function tooltip(button, title, hint)
    button:HookScript("OnEnter", function(self) W.ShowTooltip(self, title or self.full, hint or self.hint) end)
    button:HookScript("OnLeave", W.HideTooltip)
    button:HookScript("OnHide", W.HideTooltip)
    return button
end

local function describe(button, title, hint)
    button.full, button.hint = title, hint
    if GameTooltip and GameTooltip:IsShown() and GameTooltip:IsOwned(button) then
        W.ShowTooltip(button, title, hint)
    end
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
            local location, coords = M.mapName(p.id), M.pair(p)
            row.pick.label:SetText(p.name)
            row.location:SetText(location)
            row.coords:SetText(coords)
            describe(row.pick, p.name, location .. "   ·   " .. coords)
            describe(row.remove, L.remove, p.name)
            describe(row.go, L.go, p.name .. "   ·   " .. coords)
            row.pick:SetState(p == f.source, true)
        end
    end
end

local function move(region, x, y)
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT", x, -y)
end

local function action(button, x, y, w)
    move(button, x, y)
    button:SetSize(w, 38)
    button.label:SetSize(w-(button.glyph and 34 or 8), 38)
end

-- Only feature changes and switching lists affect the columns. Keep the
-- editor and footer still while filtering, selecting or scrolling.
local function layout(f)
    local browse = not f.quick and (M.pins or M.explore)
    local edit = M.pins or M.navigation
    local both = M.pins and M.navigation
    local editorHeight = edit and 136 or 108
    f.editor:SetSize(inside, editorHeight)
    move(f.fields, 16, edit and 12 or 21)
    if edit then
        action(f.here, 16, 86, 252)
        action(f.new, 276, 86, 252)
    else
        -- With only the guide available, keep the point fields and the
        -- two location controls together without an empty row of actions.
        action(f.here, 536, 12, 296)
        action(f.new, 536, 58, 296)
    end
    f.save:SetShown(M.pins)
    f.undo:SetShown(M.pins)
    f.go:SetShown(M.navigation)
    f.stop:SetShown(M.navigation)
    f.place:SetShown(M.navigation)
    action(f.save, 536, 40, both and 164 or 296)
    action(f.undo, 536, 86, both and 164 or 296)
    action(f.go, both and 708 or 536, 40, both and 124 or 296)
    action(f.stop, both and 708 or 536, 86, both and 124 or 296)
    f.go:SetVariant(M.pins and "secondary" or "primary")

    local top = 56+editorHeight+12
    f.pins:SetShown(browse and M.pins)
    f.explore:SetShown(browse and M.explore)
    f.search:SetShown(browse)
    f.list:SetShown(browse)
    if browse then
        local tabs = M.pins and M.explore
        action(f.pins, 16, top, tabs and 196 or 396)
        action(f.explore, tabs and 216 or 16, top, tabs and 196 or 396)
        move(f.search, 420, top)
        move(f.list, 16, top+46)
        top = top+46+listHeight+8
    end
    move(f.status, 56, top)
    move(f.notice, 24, top+26)
    move(f.edge, 16, top)
    f:SetSize(width, top+80)
end

local function columns(guide)
    for _, row in ipairs(panel.rows) do
        local room = guide and row:GetWidth() or 672
        local w = room - (M.navigation and 40 or 0)
        row.go:SetShown(M.navigation)
        move(row.go, room-36, 2)
        local coords = w-16-coordinateWidth
        local location = coords-12-locationWidth
        row.remove:SetShown(not guide)
        row.pick:SetSize(w, 36)
        row.pick.label:SetSize(location-16-12, 36)
        move(row.location, location, 0)
        move(row.coords, coords, 0)
    end
end

local function status(warning)
    local f = panel
    f.warning = warning
    f.status:SetText(warning or f.selected and L.edit or M.pins and L.hint or M.navigation and L.usage or L.exploreHint)
    W.Tint(f.edge, f.status, warning and W.warning or W.muted)
    f.edge:SetShown(warning ~= nil)
    W.SetGlyph(f.notice, warning and "warning" or "info", warning and W.warning or W.muted)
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
    f.empty:SetShown(f.list:IsShown() and #matches == 0)
    f.empty:SetText(guide and L.noGuide or L.noPins)
    f.pins:SetState(not guide and M.pins, M.pins)
    f.explore:SetState(guide, M.explore)
    f.save:SetState(false, M.pins)
    f.save.label:SetText(f.selected and E.L.apply or L.save)
    f.go:SetState(false, M.navigation)
    f.stop:SetState(false, M.destination ~= nil)
    f.place:SetState(false, M.navigation)
    f.undo:SetState(false, M.pins and f.undoEdit ~= nil and E.undo == f.undoEdit)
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
    describe(f.map, M.mapName(f.id))
    f.map.label:SetText(f.map.full)
    f.name:SetText(p and p.name or "")
    f.x:SetText(p and ("%.2f"):format(p.x*100) or "")
    f.y:SetText(p and ("%.2f"):format(p.y*100) or "")
    status()
    render(offset)
end

local function refreshList(guide)
    local f = panel
    f.browse = guide
    columns(guide)
    f.guideID = guide and M.shownMap() or nil
    f.guide = guide and M.guide(f.guideID) or nil
    f.search:SetText("")
    selectPoint(nil, nil, 0)
end

local function entered()
    local f = panel
    local x, y = f.x:GetText(), f.y:GetText()
    local p, source = M.parse(f.id, x, y), f.source
    if not p then status(L.invalid) return end
    if source and x == ("%.2f"):format(source.x*100) then p.x = source.x end
    if source and y == ("%.2f"):format(source.y*100) then p.y = source.y end
    return p
end

local function commit(previous, p, name)
    if M.change(previous, p, name) then
        panel.undoEdit = E.undo
        panel.quick = nil
        layout(panel)
        refreshList(false)
        return true
    else
        status(L.invalid)
    end
end

local function editor(f)
    local group = W.GroupRow(f, 16, 56, inside, 136)
    f.editor = group
    f.fields = CreateFrame("Frame", nil, group)
    f.fields:SetSize(512, 66)
    local function field(x, w, label, limit)
        W.Label(f.fields, x, 0, w, 26, W.font.body, W.muted):SetText(label)
        return W.Field(f.fields, x, 28, w, limit)
    end
    f.name = field(0, 280, L.name, 48)
    f.x = field(288, 108, "X %", 8)
    f.y = field(404, 108, "Y %", 8)
    f.save = W.Button(group, 0, 0, 164, 38, L.save, function()
        local p = entered()
        if p then commit(f.selected, p, f.name:GetText()) end
    end):SetVariant("primary")
    f.go = W.Action(group, 0, 0, 124, 38, "compass", L.go, function()
        local p = entered()
        if not p then return end
        p.name = M.pinName(f.name:GetText()) or M.mapName(p.id) .. "   ·   " .. M.pair(p)
        M.navigate(p)
    end)
    f.here = W.Button(group, 0, 0, 252, 38, L.here, function()
        local p = M.position(M.zone())
        if not p then return status(E.L.unavailable) end
        selectPoint(p)
        if M.pins then
            local label = M.mapName(p.id) .. " " .. M.pair(p)
            f.name:SetText(M.pinName(label) or M.pair(p))
            f.name:HighlightText()
        end
        f.name:SetFocus()
    end)
    f.new = W.Button(group, 0, 0, 252, 38, L.new, function() selectPoint() end)
    f.undo = W.Action(group, 0, 0, 164, 38, "undo", E.L.undo, function()
        if M.editable() and f.undoEdit and f.undoEdit == E.undo then E.Undo() end
    end)
    f.stop = W.Button(group, 0, 0, 124, 38, L.stop, function() M.navigate(nil) end)
end

local function results(f)
    f.pins = W.Button(f, 0, 0, 196, 38, L.pins, function() refreshList(false) end):SetVariant("tab")
    f.explore = W.Button(f, 0, 0, 196, 38, L.guide, function() refreshList(true) end):SetVariant("tab")
    f.search = W.Search(f, 420, 0, 444, function() render(0) end, L.search)
    f.list = CreateFrame("Frame", nil, f)
    f.list:SetSize(inside, listHeight)
    f.empty = W.Label(f.list, 24, 2, inside-48, rows*pitch, nil, W.muted, "CENTER")
    f.scroll = W.Scrollbar(f.list, rows, pitch, draw)
    f.rows = {}
    for i = 1, rows do
        local row = W.GroupRow(f.list, 0, 2+(i-1)*pitch, inside-24, pitch, i > 1)
        f.rows[i] = row
        row.pick = tooltip(W.Button(row, 0, 2, 672, 36, "", function()
            selectPoint(row.pointData, not f.browse)
        end):SetVariant("item"))
        row.pick.nav = true
        W.Tint(row.pick.marker, row.pick.label, W.accent)
        move(row.pick.label, 16, 0)
        row.pick.label:SetJustifyH("LEFT")
        row.pick.label:SetWordWrap(false)
        row.location = W.Label(row.pick, 0, 0, locationWidth, 36, W.font.small, W.muted, "RIGHT")
        row.location:SetWordWrap(false)
        row.coords = W.Label(row.pick, 0, 0, coordinateWidth, 36, W.font.small, W.accent, "RIGHT")
        row.coords:SetWordWrap(false)
        row.go = tooltip(W.Action(row, 0, 2, 36, 36, "compass", nil, function()
            local p = row.pointData
            if p and M.navigation then
                -- Keep session state independent of the saved list.
                M.navigate({ id = p.id, x = p.x, y = p.y, name = p.name })
            end
        end))
        row.remove = tooltip(W.Button(row, 680, 4, 136, 32, L.remove, function()
            if not f.browse and row.pointData then commit(row.pointData) end
        end):SetVariant("destructive"))
    end
end

local function build()
    local f = W.Panel("EkoMapsPlaces", width, 582, M.name, M.icon)
    panel, M.panel = f, f
    f.title:SetSize(152, 32)
    f.map = tooltip(CreateFrame("Frame", nil, f))
    f.map:SetPoint("TOPLEFT", 216, -12)
    f.map:SetSize(532, 32)
    f.map:EnableMouse(true)
    f.map.label = W.Label(f.map, 0, 0, 532, 32, nil, W.muted, "RIGHT")
    f.map.label:SetWordWrap(false)
    f.place = tooltip(W.Action(f, 756, 12, 32, 32, "layout", nil, M.placeRoute, "ghost"), L.place, L.sample)
    tooltip(W.Action(f, 794, 12, 32, 32, "general", nil, M.settings, "ghost"), E.L.title)
    editor(f)
    results(f)
    f.edge = W.Block(f, 16, 0, 3, 72, W.warning)
    f.notice = W.Glyph(f, 24, 0, 20, "info")
    f.status = W.Label(f, 56, 0, 808, 72, W.font.body, W.muted)
    f.status:SetWordWrap(true)
    for _, box in ipairs({ f.name, f.x, f.y, f.search }) do
        box:SetScript("OnEnterPressed", box.ClearFocus)
    end
    f.name:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        if not M.editable() or not M.pins then return end
        local p = entered()
        if p and commit(f.selected, p, self:GetText()) then f:Hide() end
    end)
    f.onClose = function()
        f.quick = nil
        M.endSample()
        M.updateRoute()
        f.source, f.selected, f.guide, f.matches = nil, nil, nil, {}
        -- Let the children's OnHide handlers release hover and tooltips.
        for _, row in ipairs(f.rows) do row.pointData = nil end
    end
end

function M.open(point, saved)
    if M.failed or InCombatLockdown() then return end
    if not M.editable() or not (M.pins or M.navigation or M.explore) then return M.settings() end
    if not panel then build() end
    panel.quick = point ~= nil and not saved
    layout(panel)
    refreshList(M.explore and not M.pins)
    panel:Show()
    W.FocusWindow(panel)
    if point then
        selectPoint(point, saved)
        if M.pins then
            if not saved then
                local label = M.mapName(point.id) .. " " .. M.pair(point)
                panel.name:SetText(M.pinName(label) or M.pair(point))
            end
            panel.name:SetFocus()
            panel.name:HighlightText()
        end
    end
end

function M.refreshPanel()
    if not panel or not panel:IsShown() then return end
    if not M.editable() or not (M.pins or M.navigation or M.explore) then panel:Hide() return end
    layout(panel)
    columns(panel.browse)
    status(panel.warning)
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
