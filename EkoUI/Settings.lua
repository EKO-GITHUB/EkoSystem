local _, E = ...
local W, L, P = E.Widgets, E.L, E.Profiles
local window, selected, subpage, preview, moveFrom, highlight
-- The page whose scroll position is kept, and the row a search has to reveal.
local scrolled, reveal
local scope, query, page = "account", "", 1
local width, height, left = 1032, 704, 236
local catalog = {
    { "EkoBags", true }, { "EkoMerchants", true }, { "EkoTools", true }, { "EkoMaps", true }, { "EkoSocial", true },
    { "EkoMinimaps", true },
    { "EkoFrames" }, { "EkoPlates" }, { "EkoBars" }, { "EkoAuras" },
    { "EkoCooldowns" }, { "EkoChat" },
}

local function title(ctx, key)
    return key == "slot" and ctx.slotTitle or L[key]
end

local function selectTab(module, key, destination)
    selected, highlight, subpage = module, key, destination
    scrolled, reveal = nil, key
    if module then window.draft = nil end
    if not key or not module or not P.allows(module.name, scope) then scope = "account" end
    preview, moveFrom, page = nil, nil, 1
    window.search:SetText("")
    window.search:ClearFocus()
    E.Redraw()
end

function E.CancelPreview()
    preview, moveFrom = nil, nil
    if window then
        window.draft = nil
        window.fontMenu:Hide()
        window.dismissFonts:Hide()
    end
end

local function previewRole()
    local current = preview or P.binding(E.db, E.context, selected.name)
    for i, role in ipairs(P.roles) do
        if current == role then preview = P.roles[i % #P.roles + 1] break end
    end
    E.Redraw()
end

-- Keep help in the footer. Hovering a row must never obscure adjacent controls.
-- A notice about a stopped feature stays. An overlap with another addon is only
-- a suggestion and gives way to help.
local function footer()
    local f = window
    if not f or not f.content:IsShown() then return end
    local help = f.hoverHint and f.hoverHint(f.hoverOwner)
    local warning = f.notice or not help and f.overlap
    local text = warning or help or f.guidance
    f.hint:SetText(text or "")
    f.hintIcon:SetShown(text ~= nil and text ~= "")
    W.SetGlyph(f.hintIcon, warning and "warning" or "info", warning and W.warning or W.muted)
end

local function inspect(button, hint)
    local function clear(self)
        if window.hoverOwner == self then
            window.hoverOwner, window.hoverHint = nil, nil
            footer()
        end
    end
    button:HookScript("OnEnter", function(self)
        window.hoverOwner, window.hoverHint = self, hint
        footer()
    end)
    button:HookScript("OnLeave", clear)
    button:HookScript("OnHide", clear)
end

local function makeRow(parent, x, y, width, height, opt)
    local row = W.GroupRow(parent, x, y, width, height, not opt.section)
    local top = (height-32)/2
    row.focus = W.Block(row, 0, 0, 3, height, W.accent)
    row.mark = W.Block(row, 0, 6, 3, height-12, W.override)
    local start = opt.parent and 36 or 16
    local inset = opt.rowSymbol and start+32 or start
    if opt.rowSymbol then row.icon = W.Glyph(row, start, (height-24)/2, 24, opt.rowSymbol) end
    row.titleWidth = 382-inset
    row.title = W.Label(row, inset, 0, row.titleWidth, height)
    if opt.parent then W.SetFittedText(row.title, opt.label) else row.title:SetText(opt.label) end
    if opt.parent then row.child = W.ChildMark(row, row.icon or row.title) end
    row.path = W.Breadcrumb(row, inset, height-23, row.titleWidth)
    local function edit(value)
        if preview or InCombatLockdown() then return end
        highlight, moveFrom = opt.key, nil
        E.Edit(selected, scope, opt.key, value)
    end
    row.reset = W.Action(row, math.min(738, width-32), top, 32, 32, "reset", nil, function() edit(nil) end, "ghost", W.override)
    inspect(row.reset, function() return row.resetHint end)
    local function details()
        return opt.help or (row.detail and (opt.label .. "   /   " .. row.detail)) or opt.label
    end
    row.controls = {}
    local function choice(i, count, label, action, help)
        local span = math.floor(342 / count)
        local b = W.Button(row, 386 + (i-1)*span, top, span-3, 32, label, action)
        if not opt.action then b:SetVariant("field") end
        if not opt.sequence then inspect(b, help and function() return help end or details) end
        row.controls[i] = b
        return b
    end
    if opt.action then
        row.action = choice(1, 1, opt.button, function(self)
            if self:IsVisible() and self:IsEnabled() and not InCombatLockdown() and not preview
                and not selected.failed then
                E.Diagnostics.Call(selected.name, opt.key, "OnClick", opt.action, self)
            end
        end)
        row.mark:Hide()
        row.reset:Hide()
        row.path:Hide()
    elseif opt.slider then
        row.slider = W.Slider(row, 386, top, 340, opt.slider, edit)
        inspect(row.slider, details)
    elseif opt.sequence then
        local slots = opt.sequence(opt.default)
        for i = 1, #slots do
            local indexInRow = i
            local button = choice(i, #slots, "", function()
                if not moveFrom then
                    moveFrom = indexInRow
                    E.Redraw()
                    return
                end
                local keys = {}
                for _, entry in ipairs(opt.sequence(row.value)) do keys[#keys+1] = entry.key end
                local from = moveFrom
                moveFrom = nil
                if from == indexInRow then E.Redraw() return end
                table.insert(keys, indexInRow, table.remove(keys, from))
                edit(table.concat(keys))
            end)
            inspect(button, function(self) return (self.description or opt.label) .. "    /    " .. (opt.help or "") end)
        end
    elseif opt.choices then
        for i, item in ipairs(opt.choices) do
            local value = item[1]
            local button = choice(i, #opt.choices, item[2], function() edit(value) end, item.help)
            W.SetFittedText(button.label, item[2])
        end
    elseif opt.min then
        choice(1, 3, "−", function() edit(math.max(opt.min, row.value-1)) end)
        row.amount = W.Label(row, 500, top, 110, 32, nil, W.white, "CENTER")
        choice(3, 3, "+", function() edit(math.min(opt.max, row.value+1)) end)
    else
        row.toggle = W.Switch(row, 601, top, edit)
        inspect(row.toggle, details)
        if opt.warning then
            row.warning = W.WarningIcon(row, 569, top+4, opt.label, opt.warning)
            inspect(row.warning, function() return opt.warning end)
        end
    end
    row:EnableMouse(true)
    inspect(row, details)
    return row
end

-- Stack a page's rows above the help strip or the role buttons. Options never
-- change, so a page either always fits or always scrolls.
local function layout(options, roles, dense)
    local plan = { tops = {}, height = (roles or dense) and 44 or 48, limit = roles and 602 or 634 }
    local y, gap = 116, dense and 6 or 8
    for i, opt in ipairs(options) do
        if opt.section then y = y + 36 + (i > 1 and gap or 0) end
        plan.tops[i] = y
        y = y + plan.height
    end
    if y > plan.limit and not dense then return layout(options, roles, true) end
    plan.bottom, plan.scrolls = y, y > plan.limit
    -- The first heading stays above the view.
    plan.pinned = plan.scrolls and options[1].section ~= nil
    plan.start = plan.pinned and 152 or 116
    return plan
end

-- The fixed heading names the section at the top of the view. A section starts
-- where the row before it ends, so the heading never lags behind.
local function buildView(f)
    f.pinned = W.Section(f.content, left, 116, 760, "sliders", "")
    f.view = W.ScrollArea(f.content, left, 780, 44, function(offset)
        local current
        for _, section in ipairs(f.sections) do
            if section.top <= offset then current = section.opt end
        end
        if not current then return end
        W.SetGlyph(f.pinned.icon, current.symbol)
        W.SetFittedText(f.pinned.label, current.section)
    end)
end

-- Start at the top. A search moves just far enough to show its row at the
-- bottom, which leaves room for the row's heading or parent above it.
local function resetView(f, options, plan, tabs)
    local offset = 0
    f.sections = {}
    for i, opt in ipairs(options) do
        if opt.section then
            local top = i > 1 and plan.tops[i-1]+plan.height-plan.start or 0
            f.sections[#f.sections+1] = { opt = opt, top = top }
        end
        if reveal and opt.key == reveal then offset = math.max(0, plan.tops[i]+plan.height-plan.limit) end
    end
    -- Group tabs share the line of the fixed heading.
    f.pinned.label:SetSize(tabs and 230 or 724, 36)
    f.view:Configure(plan.start, plan.limit-plan.start, plan.bottom-plan.start, offset)
end

local function updateRow(row, opt, editable)
    row.focus:SetShown(highlight == opt.key or (moveFrom ~= nil and opt.sequence ~= nil))
    local name, ctx, db = selected.name, E.context, E.db
    if opt.action then
        -- An action runs for the current character whichever scope is shown.
        row.action:SetState(false, editable and (not opt.parent or P.option(db, ctx, name, opt.parent, preview) == true))
        return
    end
    local value, source, fallback = P.option(db, ctx, name, opt, preview, scope)
    local active, winner = P.option(db, ctx, name, opt, preview)
    if opt.inherit and source == "default" and winner == "default" and active ~= value then
        winner = select(2, P.resolve(db, ctx, name, opt.inherit, opt.default, preview))
    end
    local overridden = source == scope
    local shadowed = winner ~= source
    local parent = "default"
    for _, key in ipairs(selected.scopes or P.order) do
        if key == scope then break end
        if P.key(db, ctx, name, key, preview) then parent = key end
    end
    -- A matching override still blocks future changes to its parent.
    local canReset = overridden and (scope ~= "account" or opt.inherit ~= nil or value ~= fallback)
    local showPath = shadowed or (overridden and scope ~= "account")
    local function describe(v)
        if opt.slider then return W.SliderText(opt.slider, v) end
        if opt.choices then
            for _, item in ipairs(opt.choices) do if item[1] == v then return item[2] end end
        end
        if type(v) == "boolean" then return v and L.yes or L.no end
        return tostring(v)
    end
    row.detail = title(ctx, source) .. "  ·  " .. describe(value)
    row.resetHint = scope == "account" and ((opt.inherit and L.inherit or L.default) .. "   ·   " .. describe(fallback))
        or (L.removeOverride .. "   ·   " .. title(ctx, scope))
    if showPath then
        row.path.from:SetText(title(ctx, shadowed and scope or parent))
        row.path.to:SetText(shadowed and (title(ctx, winner) .. "  ·  " .. describe(active)) or title(ctx, scope))
    end
    if shadowed then
        row.detail = row.detail .. "   /   " .. title(ctx, winner) .. "  ·  " .. describe(active)
    end
    row.value = value
    row.mark:SetShown(showPath)
    row.title:SetSize(row.titleWidth, showPath and row:GetHeight()-20 or row:GetHeight())
    row.path:SetShown(showPath)
    row.reset:SetShown(canReset)
    row.reset:SetState(false, editable and canReset)
    if opt.slider then
        row.slider:Refresh(value, editable)
    elseif opt.sequence then
        for i, entry in ipairs(opt.sequence(value)) do
            local button = row.controls[i]
            button.label:SetText(entry.key)
            button.description = entry.key .. "  ·  " .. entry.name
            button:SetState(moveFrom == i, editable)
        end
    elseif opt.choices then
        for i, item in ipairs(opt.choices) do row.controls[i]:SetState(item[1] == value, editable) end
    elseif opt.min then
        row.controls[1]:SetState(false, editable and value > opt.min)
        row.controls[3]:SetState(false, editable and value < opt.max)
        row.amount:SetText(tostring(value))
    else
        -- Gate a child switch at the scope being edited. Keep its saved
        -- value and reset available even when its parent is off.
        local enabled = not opt.parent or P.option(db, ctx, name, opt.parent, preview, scope) == true
        row.toggle:SetValue(value, editable and enabled)
        if row.warning then row.warning:SetShown(value == true) end
    end
end

-- WoW's strlower handles the client's text. Normalize accented Latin and Cyrillic
-- explicitly as well for environments whose string.lower is ASCII-only.
local lower = {}
local function pairsOf(upper, small)
    local iter = small:gmatch("[^\128-\191][\128-\191]*")
    for letter in upper:gmatch("[^\128-\191][\128-\191]*") do lower[letter] = iter() end
end
pairsOf("ÀÁÂÃÄÅÆÇÈÉÊËÌÍÎÏÑÒÓÔÕÖÙÚÛÜÝŸŒẞ", "àáâãäåæçèéêëìíîïñòóôõöùúûüýÿœß")
pairsOf("АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ", "абвгдеёжзийклмнопрстуфхцчшщъыьэюя")
function E.FoldText(text)
    return ((strlower or string.lower)(text):gsub("[^\128-\191][\128-\191]*", lower))
end

function E.Matches(text, search)
    local haystack = E.FoldText(text)
    for term in E.FoldText(search):gmatch("%S+") do
        if not haystack:find(term, 1, true) then return false end
    end
    return true
end

local function matches(text)
    return E.Matches(text, query)
end

local generalSymbols = { minimap = "compass", updates = "info", motion = "bolt", diagnostics = "review" }

local function searchResults(f)
    local results, other, ctx = {}, {}, E.context
    local function add(label, text, module, key, status, destination, symbol)
        if matches(label .. " " .. text) then
            local list = matches(label) and results or other
            list[#list+1] = { label = label, module = module, key = key, status = status, subpage = destination,
                symbol = symbol or (module and module.name) or (status and label) or generalSymbols[key] or "font" }
        end
    end
    local common = table.concat({ L.title, L.close, L.search, L.clear, L.undo, L.account,
        L.locked, L.unavailable, ctx.client, ctx.labels.character or "" }, " ")
    add(L.general .. "   /   " .. L.minimap,
        common .. " " .. L.interface .. " " .. L.mapHint .. " " .. L.yes .. " " .. L.no .. " " .. (f.empty:IsShown() and L.empty or ""), nil, "minimap")
    add(L.general .. "   /   " .. L.updates,
        common .. " " .. L.interface .. " " .. L.updateHint .. " " .. L.yes .. " " .. L.no, nil, "updates")
    add(L.general .. "   /   " .. L.motion,
        common .. " " .. L.interface .. " " .. L.motionHint .. " " .. L.yes .. " " .. L.no, nil, "motion")
    add(L.general .. "   /   " .. L.diagnostics, table.concat({ common, L.helpErrors, L.debug, L.helpDebug,
        L.copyReport, L.clearErrors, L.helpClearErrors, L.yes, L.no, "/eko errors clear /eko debug" }, " "), nil, "diagnostics")
    add(L.general .. "   /   " .. L.fontSize, common .. " " .. L.typography .. " " .. L.font .. " 12 13 14 15 16 17 18 19 20", nil, "fontSize")
    add(L.general .. "   /   " .. L.font, common .. " " .. L.typography .. " " .. L.sample .. " " .. L.preview .. " " .. L.apply .. " " .. L.back .. " " .. L.default, nil, "font")
    for _, item in ipairs(f.fonts) do
        if item.path then add(L.font .. "   /   " .. item.name, item.path, nil, item) end
    end
    for _, entry in ipairs(f.entries) do
        local m = entry.module
        if not m then
            add(entry.name, entry.status, nil, nil, entry.status)
        else
            local info = { common, L.edit, L.inherit, L.removeOverride, L.default, m.failed and L.failed or "", (m.Hint and m:Hint()) or "" }
            for _, layer in ipairs(m.scopes or P.order) do
                info[#info+1] = title(ctx, layer)
                info[#info+1] = ctx.labels[layer] or ""
            end
            if P.allows(m.name, "role") then
                for _, key in ipairs({ "preset", "preview", "auto", "TANK", "HEALER", "DAMAGER", "apply", "back" }) do
                    info[#info+1] = L[key]
                end
            end
            local shared = table.concat(info, " ")
            local section = ""
            for i, target in ipairs(E.Pages(m)) do
                local destination = i > 1 and target or nil
                for _, opt in ipairs(target.options) do
                    section = opt.section or section
                    local parts = { shared, section, opt.keywords or "", opt.help or "", destination and destination.guidance or "",
                        destination and destination.groupLabel or "" }
                    if opt.action then
                        parts[#parts+1] = opt.button
                    elseif opt.slider then
                        if opt.slider.auto then parts[#parts+1] = L.auto end
                        for n = opt.slider.min, opt.slider.max, opt.slider.step or 1 do
                            parts[#parts+1] = W.SliderText(opt.slider, n)
                        end
                    elseif opt.choices then
                        for _, item in ipairs(opt.choices) do
                            parts[#parts+1] = item[2]
                            if item.help then parts[#parts+1] = item.help end
                        end
                    elseif opt.sequence then
                        for _, item in ipairs(opt.sequence(opt.default)) do parts[#parts+1] = item.key .. " " .. item.name end
                    elseif opt.min then
                        for n = opt.min, opt.max do parts[#parts+1] = tostring(n) end
                    else
                        parts[#parts+1] = L.yes .. " " .. L.no
                    end
                    local pageLabel = (destination or m).pageLabel
                    local prefix = pageLabel and (pageLabel .. "   /   ") or ""
                    add(m.name .. "   /   " .. prefix .. opt.label, table.concat(parts, " "), m, opt.key, nil, destination, opt.rowSymbol)
                end
            end
        end
    end
    for _, result in ipairs(other) do results[#results+1] = result end
    return results
end

local function showResults(f)
    local matches = searchResults(f)
    local pages = math.max(1, math.ceil(#matches/9))
    page = math.max(1, math.min(page, pages))
    f.resultTitle:SetText(#matches == 0 and L.noResults or L.search .. "   ·   " .. #matches)
    for i, button in ipairs(f.results) do
        local result = matches[(page-1)*9+i]
        button.result = result
        button:SetShown(result ~= nil)
        if result then
            W.SetGlyph(button.icon, result.symbol)
            button.icon:SetDesaturated(result.status ~= nil)
            button.label:SetText(result.label .. (result.status and "   /   " .. result.status or ""))
            button:SetState(false, not result.status)
        end
    end
    f.pages:SetText(page .. " / " .. pages)
    f.prev:SetState(false, page > 1)
    f.next:SetState(false, page < pages)
end

local fontRows, fontRowHeight = 9, 32

local function describeFont(button)
    W.ShowTooltip(button, button.item.name, button.item.path)
end

local function drawFontRows(f)
    local offset = math.floor(f.fontScroll:GetValue()+0.5)
    local selectedFace = (f.draft or E.db).typeface
    for i, b in ipairs(f.fontChoices) do
        local item = f.fonts[offset+i]
        b.item = item
        b:SetShown(item ~= nil)
        if item then
            local valid = W.PreviewFont(b.label, item.path, E.db.fontSize)
            b.label:SetText(item.name)
            b:SetState(item.path == selectedFace, valid)
            if b.hover then describeFont(b) end
        end
    end
end

local function closeFonts(f)
    f.fontMenu:Hide()
    f.dismissFonts:Hide()
end

local function redrawFonts(f)
    local locked = InCombatLockdown()
    local draft = f.draft or E.db
    local size = draft.fontSize or 15
    local name = draft.typeface or L.default
    for _, item in ipairs(f.fonts) do
        if item.path == draft.typeface then name = item.name break end
    end
    if locked then closeFonts(f) end
    f.face:SetState(false, not locked)
    f.face.label:SetText(name)
    W.PreviewFont(f.face.label, draft.typeface, E.db.fontSize)
    if f.fontMenu:IsShown() then drawFontRows(f) end
    f.fontSmaller:SetState(false, not locked and size > 12)
    f.fontLarger:SetState(false, not locked and size < 20)
    f.fontSize:SetText(tostring(size))
    local valid = W.PreviewFont(f.sample, draft.typeface, draft.fontSize)
    f.sample:SetText(valid and (L.sample .. "   ·   0123456789") or L.unavailable)
    f.fontApply:SetState(false, not locked and valid and f.draft ~= nil)
    f.fontCancel:SetState(false, f.draft ~= nil)
    local custom = draft.typeface ~= nil or size ~= 15
    f.fontReset:SetShown(custom)
    f.fontReset:SetState(false, custom and not locked)
    f.diagnostics:SetState(highlight == "diagnostics", not locked and not f.draft)
    f.undo:SetState(false, not locked and not f.draft and E.undo ~= nil)
end

local function buildFonts(f)
    local parent = f.general
    local function step(delta)
        local d = f.draft or E.db
        f.draft = { typeface = d.typeface, fontSize = math.min(20, math.max(12, (d.fontSize or 15) + delta)) }
        redrawFonts(f)
    end
    W.Section(parent, left, 388, 780, "font", L.typography)
    W.Block(parent, left, 424, 780, 152, W.panel)
    W.Separator(parent, left+16, 472, 748)
    W.Separator(parent, left+16, 520, 748)
    W.Label(parent, left+16, 424, 266, 48):SetText(L.font)
    W.Label(parent, left+16, 472, 266, 48):SetText(L.fontSize)
    f.fontSmaller = W.Button(parent, 802, 479, 54, 34, "−", function() step(-1) end):SetVariant("field")
    f.fontSize = W.Label(parent, 856, 479, 90, 34, nil, W.white, "CENTER")
    f.fontLarger = W.Button(parent, 946, 479, 54, 34, "+", function() step(1) end):SetVariant("field")
    -- Catch outside clicks only while the list is visible, below the field and the list.
    f.dismissFonts = CreateFrame("Frame", nil, parent)
    f.dismissFonts:Hide()
    f.dismissFonts:SetPoint("TOPLEFT", left, -114)
    f.dismissFonts:SetSize(780, 580)
    f.dismissFonts:SetFrameLevel(parent:GetFrameLevel()+6)
    f.dismissFonts:EnableMouse(true)
    f.dismissFonts:SetScript("OnMouseDown", function() closeFonts(f) end)
    f.face, f.fontMenu = W.Dropdown(parent, 536, 429, 464, function()
        if f.fontMenu:IsShown() then closeFonts(f) return end
        local face, offset = (f.draft or E.db).typeface, 0
        for i, item in ipairs(f.fonts) do
            if item.path == face then offset = i-1-math.floor(fontRows/2) break end
        end
        f.fontScroll:Configure(#f.fonts, offset)
        f.fontMenu:SetSize(464, math.min(fontRows, #f.fonts)*fontRowHeight+4)
        local rowWidth = #f.fonts > fontRows and 440 or 460
        for _, b in ipairs(f.fontChoices) do
            b:SetSize(rowWidth, fontRowHeight)
            b.label:SetSize(rowWidth-24, fontRowHeight)
        end
        drawFontRows(f)
        f.dismissFonts:Show()
        f.fontMenu:Show()
    end, true)
    f.face:SetFrameLevel(parent:GetFrameLevel()+8)
    f.face:HookScript("OnEnter", function(self)
        W.ShowTooltip(self, self.label:GetText(), (f.draft or E.db).typeface)
    end)
    f.face:HookScript("OnLeave", W.HideTooltip)
    f.face:HookScript("OnHide", W.HideTooltip)
    f.fontChoices = {}
    local function choose(button)
        f.draft = { typeface = button.item.path, fontSize = (f.draft or E.db).fontSize }
        closeFonts(f)
        redrawFonts(f)
    end
    for i = 1, fontRows do
        local b = W.Button(f.fontMenu, 2, 2+(i-1)*fontRowHeight, 460, fontRowHeight, "", choose):SetVariant("item")
        b.label:ClearAllPoints()
        b.label:SetPoint("TOPLEFT", 12, 0)
        b.label:SetJustifyH("LEFT")
        b:HookScript("OnEnter", describeFont)
        b:HookScript("OnLeave", W.HideTooltip)
        b:HookScript("OnHide", W.HideTooltip)
        f.fontChoices[i] = b
    end
    f.fontScroll = W.Scrollbar(f.fontMenu, fontRows, fontRowHeight, function() drawFontRows(f) end)
    W.Label(parent, left+16, 520, 196, 56):SetText(L.preview)
    f.sample = W.Label(parent, left+220, 520, 544, 56, nil, W.white, "RIGHT")
    f.fontApply = W.Button(parent, 846, 588, 170, 38, L.apply, function()
        if not f.draft then return end
        local draft = f.draft
        f.draft = nil
        W.ApplyFont(draft.typeface, draft.fontSize)
    end):SetVariant("primary")
    f.fontCancel = W.Button(parent, 668, 588, 170, 38, L.back, function()
        f.draft = nil
        redrawFonts(f)
    end)
    f.fontReset = W.Action(parent, left, 588, 210, 38, "reset", L.default, function()
        f.draft = nil
        W.ApplyFont(nil, nil)
    end, "ghost")
end

local function setMotion(value)
    if InCombatLockdown() or E.db.animateSwitches == value then return end
    local previous = E.db.animateSwitches
    E.undo = function() E.db.animateSwitches = previous end
    E.db.animateSwitches = value
    if not value then W.FinishMotion() end
    E.Redraw()
end

local function build()
    local f = W.Panel("EkoSystemOptions", width, height, L.title, nil, 1.15)
    f.onClose = function()
        E.CancelPreview()
        scrolled = nil
        subpage, highlight = nil, nil
        f.draft = nil
        f.search:ClearFocus()
        f.search:SetText("")
        -- Hiding the whole interface leaves the window open, so redraw it here.
        E.Redraw()
    end
    f.updateIcon = W.UpdateIcon(f, 0, 0)
    f.updateIcon:ClearAllPoints()
    f.updateIcon:SetPoint("LEFT", f.title, "RIGHT", 6, 0)
    f.updateIcon:EnableMouse(true)
    f.updateIcon:SetScript("OnEnter", function(self)
        if E.db.newerVersion then W.ShowTooltip(self, L.updateAvailable:format(E.db.newerVersion)) end
    end)
    f.updateIcon:SetScript("OnLeave", W.HideTooltip)
    f.updateIcon:SetScript("OnHide", W.HideTooltip)
    f.client = W.Label(f, 204, 6, 336, 46, W.font.small, W.muted)
    f.search = W.Search(f, 548, 9, 414, function(text)
        query, page = text, 1
        if text ~= "" then E.CancelPreview() end
        E.Redraw()
    end)
    W.Separator(f, 16, 58, 1000)
    W.Block(f, 225, 72, 1, 612, W.raised)
    f.generalTab = W.Nav(f, 72, L.general, "general", nil, function() selectTab(nil) end)
    f.entries, f.tabs, f.scopes, f.rows, f.results = {}, {}, {}, {}, {}
    -- Twelve children fit with 52-unit active rows, 32-unit inactive rows
    -- and up to three headings (unloaded, missing and planned).
    local known, top = {}, 128
    local function add(name, module, status)
        f.entries[#f.entries+1] = { name = name, status = status, module = module }
        -- Advance by the declared height without measuring a hidden row.
        f.tabs[name], top = W.Nav(f, top, name, name, status, function() selectTab(module) end)
    end
    for _, m in ipairs(E.modules) do
        known[m.name] = true
        add(m.name, m)
    end
    -- Group inactive modules once per status, including missing or unloaded children.
    local inactive = { {}, {}, {} }
    for _, item in ipairs(catalog) do
        local name, shipped = unpack(item)
        if not known[name] then
            local installed = C_AddOns and C_AddOns.DoesAddOnExist and C_AddOns.DoesAddOnExist(name)
            table.insert(inactive[installed and 1 or shipped and 2 or 3], name)
        end
    end
    f.statusLabels = {}
    for i, status in ipairs({ L.unloaded, L.absent, L.planned }) do
        if #inactive[i] > 0 then
            W.Separator(f, 24, top+2, 180)
            local heading = W.Label(f, 28, top+4, 182, 28, W.font.small, W.muted)
            heading:SetText(status)
            f.statusLabels[i] = heading
            top = top+32
            for _, name in ipairs(inactive[i]) do add(name, nil, status) end
        end
    end

    -- Let the client finish fitting the dialog before checking its rectangles.
    local pending
    local resolveSidebar = E.Diagnostics.Guard(E, "settings", "After", function()
        pending = nil
        if not f:IsShown() then return end
        f.generalTab:ResolveLayout()
        for _, tab in pairs(f.tabs) do tab:ResolveLayout() end
    end)
    local function afterFit()
        if pending then return end
        pending = true
        C_Timer.After(0, resolveSidebar)
    end
    f:HookScript("OnShow", afterFit)
    f:HookScript("OnEvent", afterFit)

    local function pane()
        local panel = CreateFrame("Frame", nil, f)
        panel:SetAllPoints()
        return panel
    end
    f.general, f.content, f.matches = pane(), pane(), pane()
    f.heading = W.Label(f.general, left+2, 70, 350, 46, W.font.title)
    f.heading:SetText(L.general)
    W.Glyph(f.general, 612, 83, 20, "account")
    W.Label(f.general, 640, 76, 182, 34, nil, W.muted):SetText(L.account)
    W.Section(f.general, left, 116, 780, "sliders", L.interface)
    f.map = W.SwitchRow(f.general, left, 152, 780, "compass", L.minimap, L.mapHint, E.ToggleMinimap)
    f.updates = W.SwitchRow(f.general, left, 228, 780, "info", L.updates, L.updateHint, E.ToggleUpdates, true)
    f.mapIcon, f.mapToggle = f.map.icon, f.map.toggle
    f.updateFocus, f.updateHint, f.updateToggle = f.updates.focus, f.updates.hint, f.updates.toggle
    f.motion = W.SwitchRow(f.general, left, 304, 780, "bolt", L.motion, L.motionHint, setMotion, true)
    buildFonts(f)
    W.Separator(f.general, left, 634, 780)
    f.diagnostics = W.Action(f.general, left, 646, 242, 38, "review", L.diagnostics, function(self)
        if self:IsVisible() and self:IsEnabled() and not InCombatLockdown() then
            E.Diagnostics.Call("EkoSystem", "diagnostics", "OnClick", E.Diagnostics.Open)
        end
    end)
    f.empty = W.Label(f.general, left+258, 636, 522, 58, W.font.small, W.muted)
    f.empty:SetText(L.empty)
    f.diagnosticHint = W.Label(f.general, left+258, 636, 522, 58, W.font.small, W.muted)
    f.diagnosticHint:SetText(L.helpErrors)
    f.undo = W.Action(f, 846, 76, 170, 34, "undo", L.undo, E.Undo)
    f.scopeLabel = W.Label(f.content, left+2, 70, 206, 46, W.font.title)
    -- Page tabs share the module caption's space and keep the editing scope.
    f.pageTabs = {}
    local function switchPage(button)
        if subpage == button.destination then return end
        subpage, highlight, moveFrom = button.destination, nil, nil
        E.Redraw()
    end
    -- Groups of one subpage share the first section heading.
    f.groupTabs = {}
    function f.selectGroup(index)
        local groups = selected and selected.subpage and selected.subpage.groups
        if groups then switchPage({ destination = groups[index] }) end
    end
    for i = 1, 2 do
        f.pageTabs[i] = W.Button(f.content, left+(i-1)*104, 76, 102, 34, "", switchPage):SetVariant("tab")
    end
    for i = 1, 2 do
        local index = i
        f.scopes[i] = W.Action(f.content, 450+(i-1)*192, 76, 190, 34, i == 1 and "account" or "character", "", function()
            local order = selected.scopes or P.order
            if #order > 2 then
                local indexOf = 1
                for n, key in ipairs(order) do if key == scope then indexOf = n end end
                scope = order[(indexOf+(index == 1 and -2 or 0)) % #order + 1]
            else
                scope = order[index]
            end
            highlight, moveFrom = nil, nil
            E.Redraw()
        end, "tab")
    end
    buildView(f)
    f.hintBar = pane()
    W.Separator(f.hintBar, left, 634, 780)
    f.hintIcon = W.Glyph(f.hintBar, left+2, 659, 20, "info")
    f.hint = W.Label(f.hintBar, left+34, 636, 744, 66, W.font.small, W.muted)
    f.roles = pane()
    f.role = W.Button(f.roles, left, 602, 360, 34, "", previewRole)
    f.apply = W.Button(f.roles, 606, 602, 170, 34, L.apply, function()
        local role = preview
        preview = nil
        if role then E.Bind(selected, role) end
    end):SetVariant("primary")
    f.cancel = W.Button(f.roles, 786, 602, 170, 34, L.back, function() preview = nil E.Redraw() end)
    f.note = W.Label(f.roles, left, 640, 760, 48, nil, W.muted)

    f.resultTitle = W.Section(f.matches, left, 76, 780, "search", L.search).label
    local function jump(button)
        local result = button.result
        if not result or result.status then return end
        if type(result.key) == "table" then
            if not InCombatLockdown() then
                f.draft = { typeface = result.key.path, fontSize = (f.draft or E.db).fontSize }
            end
        end
        selectTab(result.module, result.key, result.subpage)
    end
    for i = 1, 9 do
        local b = W.Button(f.matches, left, 120+(i-1)*54, 780, 50, "", jump)
        b:SetVariant("item")
        b.icon = W.Glyph(b, 16, 14, 22, "search")
        b.label:ClearAllPoints()
        b.label:SetPoint("TOPLEFT", 54, 0)
        b.label:SetSize(710, 50)
        b.label:SetJustifyH("LEFT")
        f.results[i] = b
    end
    f.search:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        if query:find("%S") then jump(f.results[1]) end
    end)
    f.prev = W.Action(f.matches, 504, 630, 60, 36, "prev", nil, function() page = page-1 E.Redraw() end)
    f.pages = W.Label(f.matches, 564, 630, 124, 36, nil, W.white, "CENTER")
    f.next = W.Action(f.matches, 688, 630, 60, 36, "next", nil, function() page = page+1 E.Redraw() end)
    return f
end

function E.Redraw()
    local f, ctx, db = window, E.context, E.db
    if not f or not f:IsShown() or not ctx then return end
    local locked = InCombatLockdown()
    local searching = query:find("%S") ~= nil
    local roles = selected and P.allows(selected.name, "role")
    local titleWidth = f.title:GetUnboundedStringWidth()
    if not (issecretvalue and issecretvalue(titleWidth)) then
        f.title:SetSize(math.ceil(titleWidth), 32)
        local x = math.max(204, 56 + math.ceil(titleWidth) + (db.newerVersion and 44 or 14))
        f.client:ClearAllPoints()
        f.client:SetPoint("TOPLEFT", x, -6)
        f.client:SetSize(540-x, 46)
    end
    f.updateIcon:SetShown(db.newerVersion ~= nil)
    f.client:SetText(ctx.client .. "  /  " .. (ctx.labels.character or ""))
    f.empty:SetShown(#E.modules == 0)
    if searching or selected then closeFonts(f) end
    f.general:SetShown(not searching and not selected)
    f.content:SetShown(not searching and selected ~= nil)
    f.roles:SetShown(not searching and roles)
    f.hintBar:SetShown(not searching and selected ~= nil and not roles)
    f.matches:SetShown(searching)
    f.generalTab:SetState(not searching and not selected)
    for _, m in ipairs(E.modules) do
        if f.tabs[m.name] then f.tabs[m.name]:SetState(not searching and selected == m) end
    end
    f.undo:SetShown(not searching)
    f.undo:SetState(false, not locked and not preview and not f.draft and E.undo ~= nil)
    f.mapToggle:SetValue(E.mapButton and not db.mapHidden, E.mapButton ~= nil and not locked)
    f.map.focus:SetShown(highlight == "minimap")
    f.map:SetHint(not E.mapButton and L.unavailable or locked and L.locked or L.mapHint)
    f.updateFocus:SetShown(highlight == "updates")
    f.updateToggle:SetValue(db.shareVersions == true, not locked and (E.canShareVersions or db.shareVersions == true))
    f.updates:SetHint(not E.canShareVersions and L.unavailable or locked and L.locked or L.updateHint)
    f.motion.focus:SetShown(highlight == "motion")
    f.motion.toggle:SetValue(db.animateSwitches == true, not locked)
    f.motion:SetHint(locked and L.locked or L.motionHint)
    f.diagnosticHint:SetShown(not f.empty:IsShown())
    if searching then showResults(f) return end
    if not selected then redrawFonts(f) return end

    local name = selected.name
    local order = selected.scopes or P.order
    local role = P.role(db, ctx, name, preview)
    local caption = scope == "role" and L[role] or ctx.labels[scope]
    local available = P.key(db, ctx, name, scope, preview) ~= nil
    f.scopeLabel:SetShown(not selected.subpage)
    f.scopeLabel:SetText(#order > 2 and (caption or title(ctx, scope)) or name)
    for i, button in ipairs(f.pageTabs) do
        button:SetShown(selected.subpage ~= nil)
        if selected.subpage then
            button.destination = i == 2 and (subpage or selected.subpage) or nil
            W.SetFittedText(button.label, (button.destination or selected).pageLabel)
            button:SetState(subpage == button.destination)
        end
    end
    for i, button in ipairs(f.scopes) do
        local key = order[i]
        button:SetShown(key ~= nil)
        if #order > 2 then
            button.glyph:Hide()
            button.label:SetText(i == 1 and "<" or ">")
            button:SetState(false)
        elseif key then
            button.glyph:Show()
            button.label:SetText(title(ctx, key))
            button:SetState(scope == key, P.key(db, ctx, name, key, preview) ~= nil)
        end
    end
    local groups = subpage and selected.subpage and selected.subpage.groups
    if groups and not f.groupTabs[name] then
        f.groupTabs[name] = W.GroupTabs(f.content, left+268, 118, 512, 32, groups, f.selectGroup)
    end
    for module, tabs in pairs(f.groupTabs) do
        tabs:SetShown(groups ~= nil and module == name)
        if groups and module == name then tabs:Select(subpage) end
    end
    local editable = not locked and not selected.failed
    local group = subpage or name
    for module, set in pairs(f.rows) do
        if module ~= group then
            for _, row in ipairs(set) do
                row:Hide()
                if row.section then row.section:Hide() end
            end
        end
    end
    local rows = f.rows[group] or {}
    f.rows[group] = rows
    local hint, overlap
    if selected.Hint then hint, overlap = selected:Hint() end
    local warning = hint ~= selected.guidance and hint or nil
    f.overlap = overlap and warning or nil
    f.notice = locked and L.locked or selected.failed and L.failed or not available and L.unavailable
        or not overlap and warning or nil
    f.guidance = subpage and subpage.guidance or hint
    local options = (subpage or selected).options
    local plan = layout(options, roles, #options > 8)
    local parent, x, origin, rowWidth = f.content, left, 0, 780
    if plan.scrolls then parent, x, origin, rowWidth = f.view.content, 0, plan.start, 760 end
    f.view:SetShown(plan.scrolls)
    f.pinned:SetShown(plan.pinned)
    for i, opt in ipairs(options) do
        local row, y = rows[i], plan.tops[i]-origin
        if not row then
            row = makeRow(parent, x, y, rowWidth, plan.height, opt)
            rows[i] = row
            if opt.section and not (plan.pinned and i == 1) then
                row.section = W.Section(parent, x, y-36, rowWidth, opt.symbol, opt.section)
            end
            -- The wheel must scroll the page here, never save a value.
            if plan.scrolls and row.slider then row.slider:EnableMouseWheel(false) end
        end
        row:Show()
        if row.section then row.section:Show() end
        updateRow(row, opt, editable and available and not preview)
        if (moveFrom and opt.sequence) or (not moveFrom and highlight == opt.key and opt.help) then
            f.guidance = opt.help
        end
    end
    if plan.scrolls and scrolled ~= group then resetView(f, options, plan, groups) end
    scrolled, reveal = group, nil
    footer()
    if not roles then return end
    local binding = preview or P.binding(db, ctx, name)
    f.role.label:SetText(L.preview .. "   /   " .. L[binding] .. "   >")
    f.role:SetState(preview ~= nil, editable and ctx.binding ~= nil, W.roles[role])
    f.apply:SetState(preview ~= nil, editable and preview ~= nil, W.roles[role])
    f.cancel:SetState(false, preview ~= nil)
    local location = ctx.bindingName or L.unavailable
    f.note:SetText(preview and L.previewNote:format(name, location) or L.binding:format(location))
end

function E.Toggle()
    if not E.context then return end
    window = window or build()
    if not window:IsShown() then
        window.fonts = W.FontList()
    end
    window:SetShown(not window:IsShown())
    E.Redraw()
end

function E.OpenModule(module, destination)
    if not E.context then return end
    if not window or not window:IsShown() then E.Toggle() end
    W.FocusWindow(window)
    selectTab(module, nil, destination)
end

function E.AddSettingsEntry()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    local entry = CreateFrame("Frame")
    W.Button(entry, 16, 18, 235, 36, L.open, E.Toggle, W.logo)
    local category = Settings.RegisterCanvasLayoutCategory(entry, L.title)
    Settings.RegisterAddOnCategory(category)
end
