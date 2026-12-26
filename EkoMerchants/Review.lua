local _, B = ...
local E = EkoSystem
local W, L, I, R = E.Widgets, B.L, B.Inventory, B.Rules
local V = {}
B.Review = V
local ROWS, PITCH = 8, 34
local panel, tab, page, visible, stale
local events = CreateFrame("Frame")

local function editingList()
    return tab == "keep" or tab == "sell"
end

local function byName(a, b)
    if a.sortName ~= b.sortName then
        if not a.sortName then return false end
        if not b.sortName then return true end
        return a.sortName < b.sortName
    end
    if a.id ~= b.id then return a.id < b.id end
    if a.bag ~= b.bag then return a.bag < b.bag end
    return (a.slot or 0) < (b.slot or 0)
end

-- Only order the dialog's fresh rows. Keep unnamed items last by numeric ID.
local function sortItems(items)
    for _, item in ipairs(items) do
        local fallback = "#" .. item.id
        if type(item.name) ~= "string" or item.name == "" or item.name == fallback then
            item.name = fallback
        else
            item.sortName = E.FoldText(item.name)
        end
    end
    table.sort(items, byName)
end

-- Keep the first slot for revalidation. Only group copies in the rule editor.
local function carriedKinds()
    local stacks, _, pending = I.scan(nil, true)
    local items, byID = {}, {}
    for _, stack in ipairs(stacks) do
        local first = byID[stack.id]
        local unit = stack.value / stack.count
        if not first then
            items[#items+1] = stack
            byID[stack.id] = stack
            stack.unitPrice, stack.canMark = unit, unit > 0
        else
            -- Variants can differ in price, but each must have vendor value.
            first.canMark = first.canMark and unit > 0
            if first.unitPrice ~= unit then first.unitPrice = nil end
        end
    end
    return items, pending
end

local function edit(row, button)
    local item, rule = button.selection, button.rule
    button.selection = nil
    if stale or not item or item ~= row.item or not B.Merchant.RulesEditable() then return end
    if editingList() then
        if R.get(item.id) ~= tab then return V.refresh() end
    else
        -- A slot can change before BAG_UPDATE_DELAYED reaches the dialog.
        local ok, live = pcall(B.BagItems.ReadSlot, item.bag, item.slot)
        if not ok or not live or live.itemID ~= item.id or live.stackCount ~= item.count
            or (issecretvalue and issecretvalue(live.hyperlink)) or live.hyperlink ~= item.link
            or R.get(item.id) ~= item.rule then return V.invalidate(L.stale) end
    end
    if rule == "reset" then return R.reset(item.id, item.link or item.name) end
    if rule == item.rule then rule = nil end
    if not R.set(item.id, item.name, rule) and rule == "sell" then
        if editingList() then V.refresh() else V.invalidate(L.stale) end
    end
end

local function amount(item)
    if editingList() then return "#" .. item.id end
    if tab == "bags" then
        local price = item.unitPrice
        return price and price > 0 and L.unitPrice:format(GetMoneyString(price, true)) or "—"
    end
    return GetMoneyString(item.value, true)
end

local function describe(row)
    if stale or not row.item then return end
    local price = tab == "bags" and ("   " .. row.amount:GetText()) or ""
    W.ShowTooltip(row, row.item.name, "#" .. row.item.id .. price)
end

local function setAction(button, item)
    button.selection = nil
    button:SetShown(item ~= nil)
    if not item then
        button:SetState(false, false)
        button:SetTooltip(nil)
        return
    end
    local selected = item.rule == button.rule
    button:SetState(selected, selected or button.rule ~= "sell" or item.canMark == true)
    local id = "#" .. item.id
    local detail = item.name == id and id or item.name .. "   " .. id
    if button.rule == "reset" then detail = detail .. "\n" .. L.resetHint
    elseif selected then detail = detail .. "\n" .. L.removeRule end
    button:SetTooltip(button.action, detail)
end

local function showRow(row, item)
    row.item = item
    row:SetShown(item ~= nil)
    local sale = tab == "sale"
    setAction(row.keep, item)
    setAction(row.mark, not sale and item or nil)
    setAction(row.reset, not sale and item or nil)
    if not item then return end
    local icon = item.icon
    if editingList() and C_Item and C_Item.GetItemIconByID then icon = C_Item.GetItemIconByID(item.id) end
    if issecretvalue and issecretvalue(icon) then icon = nil end
    W.SetIcon(row.icon, icon or B.icon)
    row.itemName:SetText(sale and (item.count .. " × " .. item.name) or item.name)
    row.amount:SetText(amount(item))
    if GameTooltip and GameTooltip:IsShown() and GameTooltip:IsOwned(row) then describe(row) end
end

local function drawRules()
    if not panel.items then return end
    local offset = panel.scroll:GetValue()
    local markable
    if tab == "keep" then
        local ids = {}
        for i = offset+1, math.min(offset+ROWS, #panel.items) do ids[panel.items[i].id] = true end
        markable = I.markableIDs(ids)
    end
    for i, row in ipairs(panel.rows) do
        local item = panel.items[offset+i]
        if markable and item then item.canMark = markable[item.id] end
        showRow(row, item)
    end
end

local function note(message, pending)
    if editingList() then return L.resetHint end
    if tab == "bags" then return I.canBrowse() and L.resetHint or L.merchantUnavailable end
    if not I.canReview() then return L.merchantUnavailable end
    if not B.Merchant.active then return L.disabled end
    if not I.saleAvailable() then return L.merchantUnavailable end
    if B.Merchant.selling then return B.Merchant.quick.label:GetText() end
    if B.Restock.buying then return B.Restock.progress end
    return message or (pending and L.partial) or (I.canSell() and L.click or L.away)
end

function V.refresh(message, reset)
    if not panel or not panel:IsShown() then return end
    local items, total, pending
    local sale = tab == "sale"
    if sale then
        items, total, pending = I.scan()
    elseif tab == "bags" then
        items, pending = carriedKinds()
    else
        items = R.list(tab)
    end
    sortItems(items)
    stale, visible, panel.pending = false, {}, pending
    panel.sale:SetState(sale, true)
    panel.bags:SetState(tab == "bags", true)
    panel.kept:SetState(tab == "keep", true)
    panel.marked:SetState(tab == "sell", true)
    local empty = tab == "keep" and L.noKeeps or tab == "sell" and L.noMarks
        or tab == "bags" and L.noItems or L.none
    panel.empty:SetText(pending and L.partial or empty)
    panel.empty:SetShown(#items == 0)
    panel.prev:SetShown(sale)
    panel.next:SetShown(sale)
    panel.number:SetShown(sale)
    panel.sell:SetShown(sale and B.Merchant.active)
    -- Configure can fire OnValueChanged while clamping a shrinking list.
    panel.items = nil
    panel.scroll:Configure(sale and 0 or #items, reset and 0 or panel.scroll:GetValue() or 0)
    if sale then
        local pages = math.max(1, math.ceil(#items / ROWS))
        page = math.max(1, math.min(page, pages))
        panel.number:SetText(page .. " / " .. pages)
        panel.prev:SetState(false, page > 1)
        panel.next:SetState(false, page < pages)
        panel.total:SetText(L.total:format(#items, GetMoneyString(total, true)))
        local sum = 0
        for i, row in ipairs(panel.rows) do
            local item = items[(page-1)*ROWS + i]
            showRow(row, item)
            if item then
                visible[#visible+1] = item
                sum = sum + item.value
            end
        end
        panel.sell.label:SetText(L.sell:format(GetMoneyString(sum, true)))
        panel.sell:SetState(false, #visible > 0 and I.canSell() and not B.Merchant.selling or false)
    else
        panel.sell:SetState(false, false)
        panel.total:SetText((tab == "bags" and L.itemTypes or L.rules):format(#items))
        panel.items = items
        drawRules()
    end
    panel.note:SetText(note(message, pending))
end

-- Leave rule controls in place between requests. A Keep press can span a
-- timer tick, so edit rechecks the original slot on release.
function V.progress(message)
    if not panel or not panel:IsShown() or tab ~= "sale" then return end
    panel.sell:SetState(false, false)
    panel.note:SetText(message)
end

-- A bag event must never move a different batch under the player's cursor.
function V.invalidate(message)
    if not panel or not panel:IsShown() or editingList() then return end
    stale, visible, panel.items = true, {}, nil
    panel.scroll:Hide()
    panel.sell:Hide()
    for _, row in ipairs(panel.rows) do
        W.HideTooltip(row)
        for _, button in ipairs(row.actions) do
            button.selection = nil
            button:SetState(false, false)
            button:SetTooltip(nil)
        end
    end
    panel.note:SetText(message)
end

local function sell()
    if stale or tab ~= "sale" or not panel.sell:IsVisible() or not panel.sell:IsEnabled()
        or #visible == 0 then return end
    panel.sell:SetState(false, false)
    B.Merchant.SellPage(visible)
end

local function switch(key)
    tab, page = key, 1
    local sale = tab == "sale"
    -- Give the hint and Refresh a single row when there is no batch to sell.
    panel.refresh:ClearAllPoints()
    panel.refresh:SetPoint("TOPLEFT", sale and 190 or 598, sale and -382 or -422)
    panel.note:ClearAllPoints()
    panel.note:SetPoint("TOPLEFT", 18, sale and -422 or -382)
    panel.note:SetSize(sale and 748 or 564, sale and 76 or 116)
    for _, row in ipairs(panel.rows) do
        row:SetSize(sale and 748 or 724, 32)
        row.keep:ClearAllPoints()
        row.keep:SetPoint("TOPLEFT", sale and 712 or 616, -1)
        row.itemName:SetSize(sale and 440 or 296, 32)
        row.amount:ClearAllPoints()
        row.amount:SetPoint("TOPLEFT", sale and 486 or 342, 0)
        row.amount:SetSize(sale and 214 or 262, 32)
    end
    V.refresh(nil, true)
end

local function makeAction(row, x, rule, icon, action)
    local button = W.BagAction(row, 1, 30, icon, nil, nil, function(self) edit(row, self) end)
    button:ClearAllPoints()
    button:SetPoint("TOPLEFT", x, -1)
    button.rule, button.action = rule, action
    -- A wheel step or refresh between press and release cancels the edit.
    button:HookScript("OnMouseDown", function(self, key)
        self.selection = nil
        if (issecretvalue and issecretvalue(key)) or key ~= "LeftButton" then return end
        if not stale and self:IsEnabled() and self:IsVisible() then self.selection = row.item end
    end)
    button:HookScript("OnLeave", function(self) self.selection = nil end)
    button:HookScript("OnHide", function(self) self.selection = nil end)
    return button
end

local function makeRow(parent, i)
    local row = CreateFrame("Frame", nil, parent)
    row:SetPoint("TOPLEFT", 0, -2-(i-1)*PITCH)
    W.Fill(row, i % 2 == 1 and W.panel or W.ink)
    row.icon = W.Icon(row, 4, 4, 24, B.icon)
    row.itemName = W.Label(row, 36, 0, 296, 32)
    row.itemName:SetWordWrap(false)
    row.amount = W.Label(row, 342, 0, 262, 32, nil, W.muted, "RIGHT")
    row.amount:SetWordWrap(false)
    row:EnableMouse(true)
    row:SetScript("OnEnter", describe)
    row:SetScript("OnLeave", W.HideTooltip)
    row:SetScript("OnHide", W.HideTooltip)
    row.keep = makeAction(row, 616, "keep", "check", L.keep)
    row.mark = makeAction(row, 652, "sell", "junk", L.mark)
    row.reset = makeAction(row, 688, "reset", "reset", L.reset)
    row.actions = { row.keep, row.mark, row.reset }
    return row
end

local function pageButton(parent, x, direction, label, step)
    local button = W.Action(parent, x, 382, 36, 36, direction, nil, function()
        page = page + step
        V.refresh()
    end)
    button:HookScript("OnEnter", function(self) W.ShowTooltip(self, label) end)
    button:HookScript("OnLeave", W.HideTooltip)
    button:HookScript("OnHide", W.HideTooltip)
    return button
end

local function build()
    local f = W.Panel("EkoMerchantsReview", 784, 510, L.merchant, B.icon)
    f.title:SetSize(318, 32)
    f.total = W.Label(f, 382, 12, 344, 32, nil, W.accent, "RIGHT")
    f.sale = W.Button(f, 18, 54, 183, 32, L.sale, function() switch("sale") end):SetVariant("tab")
    f.bags = W.Button(f, 206, 54, 183, 32, L.bags, function() switch("bags") end):SetVariant("tab")
    f.kept = W.Button(f, 394, 54, 183, 32, L.kept, function() switch("keep") end):SetVariant("tab")
    f.marked = W.Button(f, 582, 54, 184, 32, L.marked, function() switch("sell") end):SetVariant("tab")
    f.list = CreateFrame("Frame", nil, f)
    f.list:SetPoint("TOPLEFT", 18, -94)
    f.list:SetSize(748, ROWS*PITCH+4)
    f.scroll = W.Scrollbar(f.list, ROWS, PITCH, drawRules)
    f.empty = W.Label(f.list, 24, 96, 700, 80, nil, W.muted, "CENTER")
    f.rows = {}
    for i = 1, ROWS do f.rows[i] = makeRow(f.list, i) end
    W.Separator(f, 18, 372, 748)
    f.prev = pageButton(f, 18, "prev", L.prevPage, -1)
    f.number = W.Label(f, 54, 382, 92, 36, nil, W.white, "CENTER")
    f.next = pageButton(f, 146, "next", L.nextPage, 1)
    f.refresh = W.Button(f, 190, 382, 168, 36, L.refresh, function() V.refresh() end)
    f.sell = W.Button(f, 366, 382, 400, 36, "", sell):SetVariant("primary")
    f.note = W.Label(f, 18, 422, 748, 76, W.font.small, W.muted)
    f.onClose = function()
        events:UnregisterAllEvents()
        visible, f.items = {}, nil
        f.scroll:Configure(0, 0)
        for _, row in ipairs(f.rows) do showRow(row, nil) end
    end
    return f
end

events:SetScript("OnEvent", E.Diagnostics.Guard(B, "review", nil, function(_, event, id, loaded)
    if event == "PLAYER_REGEN_DISABLED" then panel:Hide() return end
    if B.Merchant.selling or stale then return end
    if tab == "sell" then return end
    if tab == "keep" then
        if event == "BAG_UPDATE_DELAYED" then return drawRules() end
        if event ~= "ITEM_DATA_LOAD_RESULT" or (issecretvalue and (issecretvalue(id) or issecretvalue(loaded)))
            or not loaded then return end
        for _, row in ipairs(panel.rows) do
            if row.item and row.item.id == id then return drawRules() end
        end
        return
    end
    if event == "ITEM_DATA_LOAD_RESULT" then
        if not panel.pending then return end
        if #visible == 0 then V.refresh() return end
    end
    V.invalidate(L.stale)
end, function()
    V.failed = true
    V.close()
end))

function V.close()
    if panel then panel:Hide() end
end

function V.open(manage)
    if InCombatLockdown() then W.Message(B.name, E.L.locked) return end
    if not B.settings or B.failed or V.failed then W.Message(B.name, E.L.failed) return end
    if not E.Profiles.supported(EkoBagsDB) then W.Message(B.name, E.L.versionError) return end
    panel = panel or build()
    if panel:IsShown() then
        if not manage then panel:Hide() return end
        W.FocusWindow(panel)
    else
        panel:Show()
        for _, event in ipairs({ "BAG_UPDATE_DELAYED", "BAG_SLOT_FLAGS_UPDATED",
            "ITEM_DATA_LOAD_RESULT", "PLAYER_REGEN_DISABLED" }) do E.Listen(events, event) end
    end
    switch((manage or not B.Merchant.active) and "bags" or "sale")
end
