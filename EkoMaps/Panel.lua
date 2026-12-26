local _, M = ...
local E, L = EkoSystem, M.L
local W = E.Widgets
local panel
local rows, pitch = 6, 40
local width, compact = 880, 664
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
    W.SetFittedText(button.label, button.label:GetText())
end

-- Keep the active destination separate from the draft. Changing the map or
-- editing a pin must never make Stop look like it acts on the new point.
local function activeRoute(f, w, top)
    local p = M.navigation and M.destination
    f.active:SetShown(not not p)
    f.stop:SetShown(not not p)
    if not p then return top end
    local caption = M.placeText(p)
    describe(f.active, L.guiding, caption)
    f.active.label:SetText(caption)
    move(f.active, 16, top)
    f.active:SetSize(w-252, 52)
    f.active.label:SetSize(w-252, 26)
    action(f.stop, w-228, top+7, 212)
    return top+60
end

-- Three buttons in a row leave room for long translations at either width.
local function finder(f, w, top)
    local shown = M.navigation and not f.quick
    f.finder:SetShown(shown)
    if not shown then return top end
    local buttons = f.finder.buttons
    local step = (w-32+4)/3
    for i, button in ipairs(buttons) do
        action(button, ((i-1)%3)*step, 26 + math.floor((i-1)/3)*42, step-4)
    end
    local height = 22 + math.ceil(#buttons/3)*42
    f.finder:SetSize(w-32, height)
    return top+height+4
end

-- The quick editor does not reserve space for a hidden list or its toolbar.
local function layout(f)
    local browse = not f.quick and (M.pins or M.explore)
    local w = browse and width or compact
    local right = w-64
    move(f.close, w-48, 12)
    move(f.gear, w-86, 12)
    move(f.place, w-124, 12)
    f.place:SetShown(M.navigation)
    f.map:SetSize(w-436, 32)
    f.map.label:SetSize(w-436, 32)
    f.editor:SetSize(w-32, 136)
    f.fields:SetSize(right, 66)
    f.name:SetSize(right-288, 38)
    f.name.focus:SetSize(right-288, 2)
    f.name.hint:SetSize(right-308, 38)
    f.save:SetShown(M.pins)
    f.go:SetShown(M.navigation)
    action(f.here, 16, 86, browse and 224 or 184)
    move(f.new, browse and 248 or 208, 86)
    local goWidth = browse and 272 or 212
    local saveWidth = browse and 200 or 142
    action(f.save, 16+right-saveWidth-(M.navigation and goWidth+8 or 0), 86, saveWidth)
    action(f.go, 16+right-goWidth, 86, goWidth)

    local top = finder(f, w, 204)
    f.pins:SetShown(browse and M.pins)
    f.explore:SetShown(browse and M.explore)
    f.search:SetShown(browse)
    f.undo:SetShown(browse and M.pins)
    f.list:SetShown(browse)
    if browse then
        local tabs = M.pins and M.explore
        action(f.pins, 16, top, tabs and 196 or 396)
        action(f.explore, tabs and 216 or 16, top, tabs and 196 or 396)
        move(f.search, 420, top)
        f.search:SetFieldWidth(M.pins and 284 or 444)
        action(f.undo, 712, top, 152)
        move(f.list, 16, top+46)
        top = top+46+listHeight+8
    end
    move(f.status, 56, top)
    f.status:SetSize(w-72, 72)
    move(f.notice, 24, top+26)
    move(f.edge, 16, top)
    f:SetSize(w, activeRoute(f, w, top+80))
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

local function status(warning, hint)
    local f = panel
    f.status:SetText(warning or hint)
    W.Tint(f.edge, f.status, warning and W.warning or W.muted)
    f.edge:SetShown(warning ~= nil)
    W.SetGlyph(f.notice, warning and "warning" or "info", warning and W.warning or W.muted)
end

local function draft(f)
    return M.read(f.pair.GetText, f.pair), M.read(f.name.GetText, f.name)
end

local function entered(f, pair, name)
    if not pair or not name or not M.id(f.id) then return nil, E.L.unavailable end
    local x, y, extra = M.splitPair(pair)
    local p = extra == "" and M.parse(f.id, x, y)
    if not p then
        if pair ~= "" then return nil, L.badPair end
        return
    end
    -- A mouse pick has more precision than the visible pair. Keep each
    -- original axis unless the player changed that coordinate.
    local source = f.source
    if source and x == ("%.2f"):format(source.x*100) then p.x = source.x end
    if source and y == ("%.2f"):format(source.y*100) then p.y = source.y end
    p.name = M.pinName(name)
    if not p.name and (name ~= "" or f.selected) then return nil, L.badName end
    return p
end

local function suggested(p)
    return M.pinName(M.mapName(p.id) .. " " .. M.pair(p)) or M.pair(p)
end

local function validate()
    local f = panel
    if f.loading then return end
    local pair, name = draft(f)
    local p, warning = entered(f, pair, name)
    local edit = f.selected ~= nil
    local save = edit or not M.navigation
    local title = edit and L.editPin or M.navigation and L.setWaypoint or M.pins and L.save or L.guide
    W.SetFittedText(f.title, title)
    W.SetFittedText(f.name.caption, edit and L.name or L.optional)
    W.SetFittedText(f.go.label, M.destination and L.change or L.go)
    W.SetFittedText(f.save.label, edit and E.L.apply or L.save)
    f.go:SetVariant(save and "secondary" or "primary"):SetState(false, M.navigation and p ~= nil)
    f.save:SetVariant(save and "primary" or "secondary"):SetState(false, M.pins and p ~= nil)
    local emptyPair, emptyName = pair == "", name == ""
    f.pair.hint:SetShown(emptyPair)
    f.new:SetShown(not (emptyPair and emptyName) or f.source ~= nil)
    f.name.hint:SetText(emptyName and not edit and (p and M.pins and suggested(p) or L.example) or "")
    W.HideTooltip(f.name)
    local hint = edit and L.edit or not (M.navigation or M.pins) and L.exploreHint
        or not p and L.hint or save and L.saveHint or L.startHint
    status(warning, hint)
end

local function render(offset)
    local f = panel
    local guide = f.browse
    local entries = guide and f.guide or M.pins and M.places() or {}
    local matches = {}
    local filter = M.read(f.search.GetText, f.search)
    for _, p in ipairs(entries) do
        if filter and E.Matches(p.name .. " " .. M.mapName(p.id) .. " " .. M.pair(p), filter) then
            matches[#matches+1] = p
        end
    end
    f.empty:SetShown(f.list:IsShown() and #matches == 0)
    f.empty:SetText(guide and L.noGuide or L.noPins)
    f.pins:SetState(not guide and M.pins, M.pins)
    f.explore:SetState(guide, M.explore)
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
    f.loading = true
    f.pair:SetText(p and ("%.2f, %.2f"):format(p.x*100, p.y*100) or "")
    f.name:SetText(p and p.name or "")
    f.loading = nil
    validate()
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

local function submit(save, close)
    local f = panel
    if not M.editable() or not f:IsVisible() then return end
    local p, warning = entered(f, draft(f))
    if not p then return status(warning or L.badPair) end
    if save and M.pins then
        if commit(f.selected, p, p.name or suggested(p)) and close then f:Hide() end
    elseif not save and M.navigation then
        p.name = p.name or M.mapName(p.id) .. "   ·   " .. M.pair(p)
        M.navigate(p)
    end
end

local function editor(f)
    local group = W.GroupRow(f, 16, 56, inside, 136)
    f.editor = group
    f.fields = CreateFrame("Frame", nil, group)
    move(f.fields, 16, 12)
    local function field(x, label, limit)
        local box = W.Field(f.fields, x, 28, 280, limit)
        box.caption = W.Label(f.fields, x, 0, 280, 26, W.font.body, W.muted)
        W.SetFittedText(box.caption, label)
        box.hint = W.Label(box, 10, 0, 260, 38, W.font.body, W.muted)
        box.hint:SetWordWrap(false)
        box:SetScript("OnTextChanged", validate)
        box:SetScript("OnTabPressed", function(self)
            if M.editable() and self:IsVisible() then
                local nextField = self == f.pair and f.name or f.pair
                self:ClearFocus()
                nextField:SetFocus()
                nextField:HighlightText()
            end
        end)
        box:SetScript("OnEnterPressed", function(self)
            if M.navigation or M.pins then submit(f.selected ~= nil or not M.navigation, true)
            else self:ClearFocus() end
        end)
        return box
    end
    f.pair = field(0, L.pair, 64)
    f.pair.hint:SetText(L.pairExample)
    f.name = field(288, L.optional, 48)
    f.name:HookScript("OnEnter", function(self)
        if self.hint:IsTruncated() then W.ShowTooltip(self, self.hint:GetText()) end
    end)
    f.name:HookScript("OnLeave", W.HideTooltip)
    f.name:HookScript("OnHide", W.HideTooltip)
    f.save = W.Button(group, 0, 0, 164, 38, L.save, function() submit(true) end)
    f.go = W.Action(group, 0, 0, 220, 38, "compass", L.go, function() submit(false) end)
    f.here = W.Button(group, 0, 0, 184, 38, L.useHere, function()
        local p = M.position(M.zone())
        if not p then return status(E.L.unavailable) end
        selectPoint(p)
        f.name:SetFocus()
    end)
    f.new = tooltip(W.Action(group, 0, 0, 38, 38, "reset", nil, function()
        selectPoint()
        f.pair:SetFocus()
    end, "ghost"), L.new)
    f.undo = W.Action(f, 0, 0, 152, 38, "undo", E.L.undo, function()
        if M.editable() and f.undoEdit and f.undoEdit == E.undo then E.Undo() end
    end)
    f.active = tooltip(CreateFrame("Frame", nil, f))
    f.active:EnableMouse(true)
    W.Label(f.active, 0, 0, 380, 26, W.font.small, W.muted):SetText(L.guiding)
    f.active.label = W.Label(f.active, 0, 26, 380, 26, W.font.body, W.accent)
    f.active.label:SetWordWrap(false)
    f.stop = W.Button(f, 0, 0, 212, 38, L.stop, function()
        if M.destination then M.navigate(nil, true) end
    end)
end

-- Search on a click only. A failure keeps the draft and the destination.
local function finders(f)
    f.finder = CreateFrame("Frame", nil, f)
    move(f.finder, 16, 196)
    f.finder.label = W.Label(f.finder, 0, 0, 380, 26, W.font.body, W.muted)
    f.finder.label:SetText(L.nearest)
    f.finder.buttons = {}
    for i, target in ipairs(M.targets) do
        f.finder.buttons[i] = tooltip(W.Action(f.finder, 0, 0, 200, 38, target.key, target.label, function()
            if not M.editable() or not f:IsVisible() then return end
            local reason = M.guideNearest(target)
            if reason then status(reason) end
        end), target.label, L.nearestHint)
    end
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
    f.title:SetSize(240, 32)
    f.map = tooltip(CreateFrame("Frame", nil, f))
    f.map:SetPoint("TOPLEFT", 304, -12)
    f.map:SetSize(532, 32)
    f.map:EnableMouse(true)
    f.map.label = W.Label(f.map, 0, 0, 532, 32, nil, W.muted, "RIGHT")
    f.map.label:SetWordWrap(false)
    f.place = tooltip(W.Action(f, 756, 12, 32, 32, "layout", nil, M.placeRoute, "ghost"), L.place, L.sample)
    f.gear = tooltip(W.Action(f, 794, 12, 32, 32, "general", nil, M.settings, "ghost"), E.L.title)
    editor(f)
    finders(f)
    results(f)
    f.edge = W.Block(f, 16, 0, 3, 72, W.warning)
    f.notice = W.Glyph(f, 24, 0, 20, "info")
    f.status = W.Label(f, 56, 0, 808, 72, W.font.body, W.muted)
    f.status:SetWordWrap(true)
    f.search:SetScript("OnEnterPressed", f.search.ClearFocus)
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
        panel.name:SetFocus()
        panel.name:HighlightText()
    elseif M.navigation or M.pins then
        panel.pair:SetFocus()
    else
        panel.search:SetFocus()
    end
end

function M.refreshPanel()
    if not panel or not panel:IsShown() then return end
    if not M.pins and not M.navigation then panel.quick = nil end
    if not M.editable() or not (M.pins or M.navigation or M.explore) then panel:Hide() return end
    layout(panel)
    columns(panel.browse)
    validate()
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
    local pair, name = draft(f)
    if not f.source and f.id ~= id and name == "" and pair == "" then
        selectPoint(nil, nil, 0)
    elseif changed then
        render(0)
    end
end
