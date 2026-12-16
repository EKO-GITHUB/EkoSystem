local _, E = ...
local W, L, P = E.Widgets, E.L, E.Profiles
local window, selected, preview, moveFrom, highlight
local scope, query, page = "account", "", 1
local width, height, left = 1032, 704, 236
local catalog = {
    { "EkoBags", { cell = 5 }, true }, { "EkoMerchant", W.merchant, true },
    { "EkoFrames", { cell = 1 } }, { "EkoPlates", { cell = 2 } }, { "EkoBars", { cell = 3 } },
    { "EkoAuras", { cell = 4 } }, { "EkoCooldowns", { cell = 6 } },
    { "EkoChat", { cell = 7 } }, { "EkoTools", { cell = 8 } },
}

local function title(ctx, key)
    return key == "slot" and ctx.slotTitle or L[key]
end

local function selectTab(module, key)
    selected, highlight = module, key
    if not key or not module or not P.allows(module.name, scope) then scope = "account" end
    preview, moveFrom, page = nil, nil, 1
    window.search:SetText("")
    window.search:ClearFocus()
    E.Redraw()
end

function E.CancelPreview()
    preview, moveFrom = nil, nil
end

local function previewRole()
    local current = preview or P.binding(E.db, E.context, selected.name)
    for i, role in ipairs(P.roles) do
        if current == role then preview = P.roles[i % #P.roles + 1] break end
    end
    E.Redraw()
end

local function makeRow(parent, index, opt)
    local row = CreateFrame("Frame", nil, parent)
    row:SetPoint("TOPLEFT", left, -126-(index-1)*58)
    row:SetSize(780, 56)
    W.Fill(row, index % 2 == 1 and W.surface or W.ink)
    row.focus = W.Block(row, 0, 0, 3, 56, W.accent)
    row.title = W.Label(row, 12, 0, 310, 34)
    row.title:SetText(opt.label)
    row.source = W.Label(row, 12, 33, 310, 21, W.font.small, W.muted)
    local function edit(value)
        if preview or InCombatLockdown() then return end
        highlight, moveFrom = opt.key, nil
        E.Edit(selected, scope, opt.key, value)
    end
    row.reset = W.Button(row, 650, 12, 120, 32, L.inherit, function() edit(nil) end)
    row.controls = {}
    local function choice(i, count, label, action)
        local span = math.floor(318 / count)
        local b = W.Button(row, 326 + (i-1)*span, 12, span-4, 32, label, action)
        row.controls[i] = b
        return b
    end
    if opt.sequence then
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
            button:HookScript("OnEnter", function(self) W.ShowTooltip(self, self.description, opt.help) end)
            button:HookScript("OnLeave", W.HideTooltip)
            button:HookScript("OnHide", W.HideTooltip)
        end
    elseif opt.choices then
        for i, item in ipairs(opt.choices) do
            local value = item[1]
            choice(i, #opt.choices, item[2], function() edit(value) end)
        end
    elseif opt.min then
        choice(1, 3, "−", function() edit(math.max(opt.min, row.value-1)) end)
        row.amount = W.Label(row, 432, 12, 102, 32, nil, W.white, "CENTER")
        choice(3, 3, "+", function() edit(math.min(opt.max, row.value+1)) end)
    else
        row.toggle = W.Switch(row, 420, 12, edit)
    end
    row:EnableMouse(true)
    row:SetScript("OnEnter", function(self) W.ShowTooltip(self, opt.label, opt.help or self.source:GetText()) end)
    row:SetScript("OnLeave", W.HideTooltip)
    row:SetScript("OnHide", W.HideTooltip)
    return row
end

local function updateRow(row, opt, editable)
    local name, ctx, db = selected.name, E.context, E.db
    local current = P.get(db, ctx, name, scope, opt.key, preview)
    local value, source = P.resolve(db, ctx, name, opt.key, opt.default, preview)
    row.value = value
    row.focus:SetShown(highlight == opt.key or (moveFrom ~= nil and opt.sequence ~= nil))
    row.source:SetText(L.sourceShort .. "  ·  " .. title(ctx, source))
    row.reset:SetState(false, editable and current ~= nil)
    if opt.sequence then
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
        row.toggle:SetValue(value, editable)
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
local function fold(text)
    return ((strlower or string.lower)(text):gsub("[^\128-\191][\128-\191]*", lower))
end

local function matches(text)
    local haystack = fold(text)
    for term in fold(query):gmatch("%S+") do
        if not haystack:find(term, 1, true) then return false end
    end
    return true
end

local function searchResults(f)
    local results, other, ctx = {}, {}, E.context
    local function add(label, text, module, key, status)
        if matches(label .. " " .. text) then
            local list = matches(label) and results or other
            list[#list+1] = { label = label, module = module, key = key, status = status }
        end
    end
    local common = table.concat({ L.title, L.close, L.search, L.clear, L.undo, L.account,
        L.locked, L.unavailable, ctx.client, ctx.labels.character or "" }, " ")
    add(L.general .. "   /   " .. L.minimap,
        common .. " " .. L.mapHint .. " " .. L.yes .. " " .. L.no .. " " .. (f.empty:IsShown() and L.empty or ""))
    for _, entry in ipairs(f.entries) do
        local m = entry.module
        if not m then
            add(entry.name, entry.status, nil, nil, entry.status)
        else
            local info = { common, L.edit, L.inherit, L.sourceShort, L.default, m.failed and L.failed or "", (m.Hint and m:Hint()) or "" }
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
            for _, opt in ipairs(m.options) do
                local parts = { shared, opt.help or "" }
                if opt.choices then
                    for _, item in ipairs(opt.choices) do parts[#parts+1] = item[2] end
                elseif opt.sequence then
                    for _, item in ipairs(opt.sequence(opt.default)) do parts[#parts+1] = item.key .. " " .. item.name end
                elseif opt.min then
                    for n = opt.min, opt.max do parts[#parts+1] = tostring(n) end
                else
                    parts[#parts+1] = L.yes .. " " .. L.no
                end
                add(m.name .. "   /   " .. opt.label, table.concat(parts, " "), m, opt.key)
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
            button.label:SetText(result.label .. (result.status and "   /   " .. result.status or ""))
            button:SetState(false, not result.status)
        end
    end
    f.pages:SetText(page .. " / " .. pages)
    f.prev:SetState(false, page > 1)
    f.next:SetState(false, page < pages)
end

local function build()
    local f = W.Panel("EkoSystemOptions", width, height, L.title, nil, 1.15)
    f.onClose = function()
        E.CancelPreview()
        f.search:ClearFocus()
        f.search:SetText("")
    end
    f.client = W.Label(f, 224, 10, 300, 36, nil, W.muted)
    f.search = W.Search(f, 548, 9, 414, function(text)
        query, page = text, 1
        E.CancelPreview()
        E.Redraw()
    end)
    W.Block(f, 16, 58, 1000, 1, W.raised)
    W.Block(f, 225, 72, 1, 612, W.raised)
    f.generalTab = W.Nav(f, 72, L.general, { cell = 9 }, nil, function() selectTab(nil) end)
    f.entries, f.tabs, f.scopes, f.rows, f.results = {}, {}, {}, {}, {}
    local known = {}
    local function add(name, icon, module, status)
        local entry = { name = name, status = status, module = module }
        f.entries[#f.entries+1] = entry
        local b = W.Nav(f, 72+#f.entries*61, name, icon, status, function() selectTab(module) end)
        f.tabs[name] = b
    end
    for _, m in ipairs(E.modules) do
        known[m.name] = true
        add(m.name, m.icon or W.logo, m)
    end
    for _, item in ipairs(catalog) do
        local name, asset, shipped = unpack(item)
        if not known[name] then
            local installed = C_AddOns and C_AddOns.DoesAddOnExist and C_AddOns.DoesAddOnExist(name)
            add(name, asset, nil, installed and L.unloaded or shipped and L.absent or L.planned)
        end
    end

    local function pane()
        local panel = CreateFrame("Frame", nil, f)
        panel:SetAllPoints()
        return panel
    end
    f.general, f.content, f.matches = pane(), pane(), pane()
    f.heading = W.Label(f.general, left+12, 72, 520, 40, W.font.title)
    f.heading:SetText(L.general .. "   /   " .. L.account)
    W.Block(f.general, left, 126, 780, 112, W.surface)
    f.mapIcon = W.Icon(f.general, left+16, 144, 44, W.compass)
    W.Label(f.general, left+76, 136, 520, 36, W.font.title):SetText(L.minimap)
    f.mapHint = W.Label(f.general, left+76, 172, 532, 58, nil, W.muted)
    f.mapToggle = W.Switch(f.general, 874, 166, E.ToggleMinimap)
    f.empty = W.Label(f.general, left+12, 256, 736, 72, nil, W.muted)
    f.empty:SetText(L.empty)
    f.undo = W.Button(f, 882, 76, 134, 34, L.undo, E.Undo)
    f.scopeLabel = W.Label(f.content, left+10, 68, 274, 50)
    for i = 1, 2 do
        local index = i
        f.scopes[i] = W.Button(f.content, 528+(i-1)*172, 76, 166, 34, "", function()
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
        end)
    end
    f.hint = W.Label(f.content, left+10, 598, 758, 82, nil, W.muted)
    f.roles = pane()
    f.role = W.Button(f.roles, left, 602, 360, 34, "", previewRole)
    f.apply = W.Button(f.roles, 606, 602, 170, 34, L.apply, function()
        local role = preview
        preview = nil
        if role then E.Bind(selected, role) end
    end)
    f.cancel = W.Button(f.roles, 786, 602, 170, 34, L.back, function() preview = nil E.Redraw() end)
    f.note = W.Label(f.roles, left, 640, 760, 48, nil, W.muted)

    f.resultTitle = W.Label(f.matches, left+12, 72, 750, 42, W.font.title)
    local function jump(button)
        local result = button.result
        if result and not result.status then selectTab(result.module, result.key) end
    end
    for i = 1, 9 do
        f.results[i] = W.Button(f.matches, left, 126+(i-1)*54, 780, 48, "", jump)
    end
    f.search:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        if query:find("%S") then jump(f.results[1]) end
    end)
    f.prev = W.Button(f.matches, 504, 630, 60, 36, "<", function() page = page-1 E.Redraw() end)
    f.pages = W.Label(f.matches, 564, 630, 124, 36, nil, W.white, "CENTER")
    f.next = W.Button(f.matches, 688, 630, 60, 36, ">", function() page = page+1 E.Redraw() end)
    return f
end

function E.Redraw()
    local f, ctx, db = window, E.context, E.db
    if not f or not f:IsShown() or not ctx then return end
    local locked = InCombatLockdown()
    local searching = query:find("%S") ~= nil
    local roles = selected and P.allows(selected.name, "role")
    f.client:SetText(ctx.client .. "   /   " .. (ctx.labels.character or ""))
    f.empty:SetShown(#E.modules == 0)
    f.general:SetShown(not searching and not selected)
    f.content:SetShown(not searching and selected ~= nil)
    f.roles:SetShown(not searching and roles)
    f.matches:SetShown(searching)
    f.generalTab:SetState(not searching and not selected)
    for _, m in ipairs(E.modules) do
        if f.tabs[m.name] then f.tabs[m.name]:SetState(not searching and selected == m) end
    end
    f.undo:SetShown(not searching)
    f.undo:SetState(false, not locked and not preview and E.undo ~= nil)
    f.mapToggle:SetValue(E.mapButton and not db.mapHidden, E.mapButton ~= nil and not locked)
    f.mapHint:SetText(not E.mapButton and L.unavailable or locked and L.locked or L.mapHint)
    if searching then showResults(f) return end
    if not selected then return end

    local name = selected.name
    local order = selected.scopes or P.order
    local role = P.role(db, ctx, name, preview)
    local caption = scope == "role" and L[role] or ctx.labels[scope]
    local available = P.key(db, ctx, name, scope, preview) ~= nil
    f.scopeLabel:SetText(L.edit .. "  ·  " .. (caption or title(ctx, scope)))
    for i, button in ipairs(f.scopes) do
        local key = order[i]
        button:SetShown(key ~= nil)
        if #order > 2 then
            button.label:SetText(i == 1 and "<" or ">")
            button:SetState(false)
        elseif key then
            button.label:SetText(title(ctx, key))
            button:SetState(scope == key, P.key(db, ctx, name, key, preview) ~= nil)
        end
    end
    local editable = not locked and not selected.failed
    for _, set in pairs(f.rows) do for _, row in ipairs(set) do row:Hide() end end
    local rows = f.rows[name] or {}
    f.rows[name] = rows
    local hint = (selected.Hint and selected:Hint()) or ""
    for i, opt in ipairs(selected.options) do
        local row = rows[i] or makeRow(f.content, i, opt)
        rows[i] = row
        row:Show()
        updateRow(row, opt, editable and available and not preview)
        if (moveFrom and opt.sequence) or (not moveFrom and highlight == opt.key and opt.help) then hint = opt.help end
    end
    f.hint:SetShown(not roles)
    f.hint:SetText(locked and L.locked or selected.failed and L.failed or not available and L.unavailable or hint)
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
    window:SetShown(not window:IsShown())
    E.Redraw()
end

function E.AddSettingsEntry()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    local entry = CreateFrame("Frame")
    W.Button(entry, 16, 18, 235, 36, L.open, E.Toggle, W.logo)
    local category = Settings.RegisterCanvasLayoutCategory(entry, L.title)
    Settings.RegisterAddOnCategory(category)
end
