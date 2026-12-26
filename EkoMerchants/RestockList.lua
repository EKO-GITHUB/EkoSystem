local _, B = ...
local E = EkoSystem
local W, L, K = E.Widgets, B.L, B.Restock
local D = {}
B.RestockList = D
local ROWS, PITCH = 8, 34
local panel, tab, items

function D.shown()
    return panel ~= nil and panel:IsShown()
end

local function describe(row)
    local item = row.item
    if not item then return end
    local detail = "#" .. item.id
    if row.result:GetText() ~= "" then detail = detail .. "   ·   " .. row.result:GetText() end
    W.ShowTooltip(row, item.name, detail)
end

-- A focused amount keeps the ID it was typed for. Leaving the field saves it
-- there, whatever the row shows by then.
local function commit(amount)
    local id = amount.id
    amount.id = nil
    if not id then return end
    local value = amount:GetText():match("^%s*(%d+)%s*$")
    if K.set(id, tonumber(value or 0)) then return end
    if amount.item and amount.item.id == id then amount:SetText(tostring(amount.item.amount)) end
end

local function discard(amount)
    amount.id = nil
    amount:ClearFocus()
    if amount.item then amount:SetText(tostring(amount.item.amount)) end
end

local function show(row, item)
    local list = tab == "list"
    row.item, row.amount.item = item, list and item or nil
    row:SetShown(item ~= nil)
    if not item then
        row.action.selection = nil
        return
    end
    local icon = item.icon or (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(item.id))
    if issecretvalue and issecretvalue(icon) then icon = nil end
    W.SetIcon(row.icon, icon or B.icon)
    row.itemName:SetText(item.name)
    row.carried:SetShown(list)
    row.amount:SetShown(list)
    if list then
        W.SetFittedText(row.carried, item.carried and tostring(item.carried) or "—")
        if not row.amount.id then row.amount:SetText(tostring(item.amount)) end
        W.SetFittedText(row.result, K.describe(item))
    else
        local price = GetMoneyString(item.price, true)
        W.SetFittedText(row.result, item.bundle > 1 and "×" .. item.bundle .. "   ·   " .. price or price)
    end
    local remove = list or item.listed
    W.SetFittedText(row.action.label, remove and L.restockRemove or L.restockAdd)
    row.action:SetState(false, remove or not panel.full)
    if GameTooltip and GameTooltip:IsShown() and GameTooltip:IsOwned(row) then describe(row) end
end

local function draw()
    if not items then return end
    local offset = panel.scroll:GetValue()
    for i, row in ipairs(panel.rows) do show(row, items[offset+i]) end
end

-- Save a typed amount before its row moves on to another item.
local function scroll()
    if not items then return end
    for i, row in ipairs(panel.rows) do
        local item = items[panel.scroll:GetValue()+i]
        if row.amount.id and (not item or item.id ~= row.amount.id) then row.amount:ClearFocus() end
    end
    draw()
end

local function note(plan)
    if plan.state == "unavailable" then return E.L.unavailable end
    if K.buying then return K.progress end
    if panel.full and tab == "shop" then return L.restockLimit end
    return tab == "list" and L.restockNote or L.restockShopNote
end

function D.refresh(plan, reset)
    if not D.shown() then return end
    plan = plan or K.evaluate()
    local goods = tab == "shop" and K.goods()
    local rows = tab == "list" and plan.rows or goods or {}
    local offset = reset and 0 or panel.scroll:GetValue() or 0
    offset = math.max(0, math.min(offset, #rows-ROWS))
    -- An edit elsewhere can move the rows. Never carry a typed amount along.
    for i, row in ipairs(panel.rows) do
        local item = rows[offset+i]
        if row.amount.id and (tab ~= "list" or not item or item.id ~= row.amount.id) then discard(row.amount) end
    end
    panel.full = #plan.rows >= K.limit
    panel.list:SetState(tab == "list", true)
    panel.shop:SetState(tab == "shop", true)
    panel.carried:SetShown(tab == "list")
    panel.amount:SetShown(tab == "list")
    W.SetFittedText(panel.result, tab == "list" and L.restockHere or L.restockPrice)
    panel.total:SetText(L.restockCount:format(#plan.rows, K.limit))
    panel.empty:SetText(tab == "list" and L.restockEmpty or goods and L.restockNone or L.restockAway)
    panel.empty:SetShown(#rows == 0)
    -- Configure can fire OnValueChanged while clamping a shrinking list.
    items = nil
    panel.scroll:Configure(#rows, offset)
    items = rows
    draw()
    panel.note:SetText(note(plan))
end

function D.progress(message)
    if D.shown() then panel.note:SetText(message) end
end

local function switch(key)
    for _, row in ipairs(panel.rows) do row.amount:ClearFocus() end
    tab = key
    D.refresh(nil, true)
end

-- A row that moved on between press and release ignores the click.
local function act(row)
    local item, now = row.action.selection, row.item
    row.action.selection = nil
    if not item or not now or item.id ~= now.id or item.listed ~= now.listed then return end
    -- Save an amount still being typed first, so Undo covers this click.
    for _, other in ipairs(panel.rows) do other.amount:ClearFocus() end
    if tab == "list" or item.listed then K.set(item.id) else K.set(item.id, item.amount, item.name) end
end

local function makeRow(parent, i)
    local row = CreateFrame("Frame", nil, parent)
    row:SetPoint("TOPLEFT", 0, -2-(i-1)*PITCH)
    row:SetSize(724, 32)
    W.Fill(row, i % 2 == 1 and W.panel or W.ink)
    row.icon = W.Icon(row, 4, 4, 24, B.icon)
    row.itemName = W.Label(row, 36, 0, 196, 32)
    row.itemName:SetWordWrap(false)
    row.carried = W.Label(row, 236, 0, 60, 32, nil, W.muted, "RIGHT")
    row.result = W.Label(row, 388, 0, 224, 32, nil, W.muted)
    row:EnableMouse(true)
    row:SetScript("OnEnter", describe)
    row:SetScript("OnLeave", W.HideTooltip)
    row:SetScript("OnHide", W.HideTooltip)
    local amount = W.Field(row, 304, 1, 76, 4, 30)
    row.amount = amount
    amount:SetScript("OnEnterPressed", amount.ClearFocus)
    amount:SetScript("OnEscapePressed", discard)
    amount:HookScript("OnEditFocusGained", function(self)
        self.id = self.item and self.item.id
        self:HighlightText()
    end)
    amount:HookScript("OnEditFocusLost", commit)
    local action = W.Button(row, 620, 1, 102, 30, "", function() act(row) end)
    row.action = action
    action:HookScript("OnMouseDown", function(self, key)
        self.selection = nil
        if (issecretvalue and issecretvalue(key)) or key ~= "LeftButton" then return end
        if self:IsEnabled() then self.selection = row.item end
    end)
    action:HookScript("OnLeave", function(self) self.selection = nil end)
    action:HookScript("OnHide", function(self) self.selection = nil end)
    return row
end

local function build()
    local f = W.Panel("EkoMerchantsRestock", 784, 510, "", B.icon)
    f.title:SetSize(330, 32)
    W.SetFittedText(f.title, B.name .. " / " .. L.restockPage)
    f.total = W.Label(f, 394, 12, 332, 32, nil, W.accent, "RIGHT")
    f.list = W.Button(f, 18, 54, 372, 32, L.restockList, function() switch("list") end):SetVariant("tab")
    f.shop = W.Button(f, 394, 54, 372, 32, L.restockShop, function() switch("shop") end):SetVariant("tab")
    local function heading(x, width, text, justify)
        local label = W.Label(f, x, 90, width, 24, W.font.small, W.muted, justify)
        W.SetFittedText(label, text)
        return label
    end
    heading(54, 150, L.restockItem)
    f.carried = heading(208, 106, L.restockCarried, "RIGHT")
    f.amount = heading(332, 68, L.restockAmount)
    f.result = heading(406, 224, L.restockHere)
    f.view = CreateFrame("Frame", nil, f)
    f.view:SetPoint("TOPLEFT", 18, -114)
    f.view:SetSize(748, ROWS*PITCH+4)
    f.scroll = W.Scrollbar(f.view, ROWS, PITCH, scroll)
    f.empty = W.Label(f.view, 24, 96, 700, 80, nil, W.muted, "CENTER")
    f.rows = {}
    for i = 1, ROWS do f.rows[i] = makeRow(f.view, i) end
    W.Separator(f, 18, 396, 748)
    f.note = W.Label(f, 18, 402, 748, 98, W.font.small, W.muted)
    f.onClose = function()
        items = nil
        f.scroll:Configure(0, 0)
        for _, row in ipairs(f.rows) do
            row.amount:ClearFocus()
            show(row, nil)
        end
        K.listen()
    end
    return f
end

function D.close()
    if panel then panel:Hide() end
end

-- Start on the shop's offers when there is nothing to edit yet.
function D.open()
    if InCombatLockdown() then W.Message(B.name, E.L.locked) return end
    if not B.settings or B.settings.restock ~= true or B.failed or K.failed then W.Message(B.name, E.L.failed) return end
    if not K.identity() then W.Message(B.name, E.L.unavailable) return end
    panel = panel or build()
    if panel:IsShown() then return W.FocusWindow(panel) end
    tab = #K.items() == 0 and K.goods() and "shop" or "list"
    panel:Show()
    K.listen()
    D.refresh(nil, true)
end

function D.toggle()
    if D.shown() then D.close() else D.open() end
end
