local _, E = ...
local W, L, P = E.Widgets, E.L, E.Profiles
local window, selected, preview
local scope = "account"
local width, height = 750, 592

local function title(ctx, layer)
    if layer == "slot" then return ctx.slotTitle end
    return L[layer]
end

local function previewRole()
    local current = preview or P.binding(E.db, E.context, selected.name)
    for i, role in ipairs(P.roles) do
        if current == role then preview = P.roles[i % #P.roles + 1] break end
    end
    E.Redraw()
end

function E.CancelPreview()
    preview = nil
end

local function makeRow(parent, y)
    local row = CreateFrame("Frame", nil, parent)
    row:SetPoint("TOPLEFT", 190, -y)
    row:SetSize(544, 44)
    row.title = W.Label(row, 0, 0, 166, 42)
    row.value = W.Label(row, 375, 0, 169, 42, W.font.small, W.muted)
    local function edit(value)
        if not preview then E.Edit(selected, scope, row.key, value) end
    end
    row.on = W.Button(row, 168, 7, 48, 30, L.yes, function() edit(true) end)
    row.off = W.Button(row, 218, 7, 48, 30, L.no, function() edit(false) end)
    row.reset = W.Button(row, 268, 7, 94, 30, L.inherit, function() edit(nil) end)
    return row
end

local function build()
    local f = W.Panel("EkoSystemOptions", width, height, L.title)
    f:SetScript("OnHide", E.CancelPreview)
    f.client = W.Label(f, 342, 12, 280, 32, nil, W.muted, "RIGHT")
    f.tabs, f.scopes, f.rows = {}, {}, {}
    f.empty = W.Label(f, 18, 68, 710, 72, nil, W.muted)
    f.empty:SetText(L.empty)
    W.Block(f, 18, 532, 714, 1, W.raised)
    f.mapHint = W.Label(f, 18, 536, 450, 48, W.font.small, W.muted)
    f.mapToggle = W.Button(f, 480, 544, 252, 32, "", E.ToggleMinimap, W.logo)
    f.content = CreateFrame("Frame", nil, f)
    local c = f.content
    c:SetAllPoints()
    W.Label(c, 18, 99, 155, 22, nil, W.muted):SetText(L.edit)
    f.editing = W.Label(c, 190, 99, 355, 22, nil, W.accent)
    W.Label(c, 565, 99, 169, 22, W.font.small, W.muted):SetText(L.source)
    for i, layer in ipairs(P.order) do
        local key = layer
        f.scopes[key] = W.Button(c, 18, 130 + (i-1)*35, 155, 31, "", function()
            scope = key
            E.Redraw()
        end)
    end
    f.hint = W.Label(c, 190, 313, 540, 56, nil, W.warning)
    W.Block(c, 18, 383, 714, 1, W.raised)
    f.preset = W.Label(c, 18, 390, 168, 35, nil, W.muted)
    f.preset:SetText(L.preset)
    f.role = W.Button(c, 190, 395, 230, 29, "", previewRole)
    f.apply = W.Button(c, 427, 395, 106, 29, L.apply, function()
        local role = preview
        preview = nil
        if role then E.Bind(selected, role) end
    end)
    f.cancel = W.Button(c, 538, 395, 90, 29, L.back, function()
        preview = nil
        E.Redraw()
    end)
    f.undo = W.Button(c, 633, 395, 99, 29, L.undo, E.Undo)
    f.note = W.Label(c, 18, 433, 712, 43)
    f.footer = W.Label(c, 18, 480, 712, 44, nil, W.muted)
    return f
end

function E.Redraw()
    local f, ctx, db = window, E.context, E.db
    if not f or not f:IsShown() or not ctx then return end
    local locked = InCombatLockdown()
    f.client:SetText(ctx.client .. "   /   " .. (ctx.labels.character or ""))
    local shown = E.mapButton and not db.mapHidden
    f.mapToggle.label:SetText(L.minimap .. "  /  " .. (shown and L.yes or L.no))
    f.mapToggle:SetState(shown, E.mapButton ~= nil and not locked)
    f.mapHint:SetText(not E.mapButton and L.unavailable or locked and L.locked or L.account .. "  ·  " .. L.mapHint)
    selected = selected or E.modules[1]
    f.empty:SetShown(not selected)
    f.content:SetShown(selected ~= nil)
    if not selected then return end

    for i, module in ipairs(E.modules) do
        if not f.tabs[i] then
            local tab = module
            f.tabs[i] = W.Button(f.content, 18+(i-1)*144, 56, 138, 32, module.name, function()
                selected, preview, scope = tab, nil, "account"
                E.Redraw()
            end, module.icon)
        end
        f.tabs[i]:SetState(module == selected)
    end

    local name = selected.name
    local role = P.role(db, ctx, name, preview)
    local caption = scope == "role" and L[role] or ctx.labels[scope]
    local available = P.key(db, ctx, name, scope, preview) ~= nil
    f.editing:SetText(available and caption or L.unavailable)
    for _, key in ipairs(P.order) do
        local b = f.scopes[key]
        b:SetShown(P.allows(name, key))
        b.label:SetText(title(ctx, key))
        b:SetState(scope == key, P.key(db, ctx, name, key, preview) ~= nil)
    end

    local editable = not locked and not selected.failed
    for i, opt in ipairs(selected.options) do
        local row = f.rows[i] or makeRow(f.content, 125+(i-1)*45)
        f.rows[i] = row
        row:Show()
        row.key = opt.key
        row.title:SetText(opt.label)
        local current = P.get(db, ctx, name, scope, opt.key, preview)
        local value, source = P.resolve(db, ctx, name, opt.key, opt.default, preview)
        local enabled = editable and available and not preview
        row.on:SetState(current == true, enabled)
        row.off:SetState(current == false, enabled)
        row.reset:SetState(current == nil, enabled and current ~= nil)
        row.value:SetText((value and L.yes or L.no) .. "  /  " .. title(ctx, source))
    end
    for i = #selected.options+1, #f.rows do f.rows[i]:Hide() end

    f.hint:SetText(selected.failed and L.failed or (selected.Hint and selected:Hint()) or "")
    local hasRole = P.allows(name, "role")
    for _, control in ipairs({ f.role, f.preset, f.apply, f.cancel, f.note }) do control:SetShown(hasRole) end
    local binding = preview or P.binding(db, ctx, name)
    f.role.label:SetText(L.preview .. "   /   " .. L[binding] .. "   >")
    f.role:SetState(preview ~= nil, editable and ctx.binding ~= nil, W.roles[role])
    f.apply:SetState(preview ~= nil, editable and preview ~= nil, W.roles[role])
    f.cancel:SetState(false, preview ~= nil)
    f.undo:SetState(false, editable and not preview and E.undo ~= nil)
    local location = ctx.bindingName or L.unavailable
    f.note:SetText(preview and L.previewNote:format(name, location) or L.binding:format(location))
    f.footer:SetText(locked and L.locked or L.priority .. (hasRole and ("   " .. L.active .. " · " .. (L[role] or L.auto)) or ""))
end

function E.Toggle()
    if not E.context then return end
    window = window or build()
    window:SetShown(not window:IsShown())
    E.Redraw()
end

function E.AddSettingsEntry()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    local page = CreateFrame("Frame")
    W.Button(page, 16, 18, 235, 36, L.open, E.Toggle, W.logo)
    local category = Settings.RegisterCanvasLayoutCategory(page, L.title)
    Settings.RegisterAddOnCategory(category)
end
