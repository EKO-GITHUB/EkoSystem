local _, B = ...
local E = EkoSystem
local W, L, I, R = E.Widgets, B.L, B.Inventory, B.Rules
local V = {}
B.Review = V
local PAGE_SIZE = 8
local panel, tab, page, visible, stale
local events = CreateFrame("Frame")

local function editingList()
    return tab == "keep" or tab == "sell"
end

local function edit(row, rule)
    if stale or not row.item or not row:IsVisible() or B.Merchant.selling then return end
    local item = row.item
    if rule == item.rule then rule = nil end
    R.set(item.id, item.name, rule)
end

local function showRow(row, item)
    W.HideTooltip(row)
    row.item = item
    row:SetShown(item ~= nil)
    if not item then return end
    local icon = item.icon
    if editingList() and C_Item and C_Item.GetItemIconByID then icon = C_Item.GetItemIconByID(item.id) end
    if issecretvalue and issecretvalue(icon) then icon = nil end
    W.SetIcon(row.icon, icon or B.icon)
    row.itemName:SetText(item.count and (item.count .. " × " .. item.name) or item.name)
    row.amount:SetText(editingList() and ("#" .. item.id) or (item.value > 0 and GetMoneyString(item.value, true) or "—"))
    row.action.label:SetText(tab == "keep" and L.mark or L.keep)
    row.action:SetState(item.rule == "keep", true)
    row.other:SetShown(tab ~= "sale")
    row.other.label:SetText(tab == "bags" and L.mark or L.remove)
    row.other:SetState(item.rule == "sell", true)
    row.itemName:SetSize(tab == "sale" and 396 or 266, 32)
    row.amount:ClearAllPoints()
    row.amount:SetPoint("TOPLEFT", tab == "sale" and 440 or 310, 0)
    row.action:ClearAllPoints()
    row.action:SetPoint("TOPLEFT", tab == "sale" and 622 or 492, -2)
end

local function note(message, pending)
    if editingList() then return L.scope end
    if tab == "bags" then return I.canBrowse() and L.bagsHint or L.merchantUnavailable end
    if not I.canReview() then return L.merchantUnavailable end
    if not B.Merchant.active then return L.disabled end
    if not I.saleAvailable() then return L.merchantUnavailable end
    return message or (pending and L.partial) or (I.canSell() and L.click or L.away)
end

function V.refresh(message)
    if not panel or not panel:IsShown() then return end
    local items, total, pending
    if editingList() then
        items = R.list(tab)
    else
        items, total, pending = I.scan(nil, tab == "bags")
    end
    stale, visible, panel.pending = false, {}, pending
    local pages = math.max(1, math.ceil(#items / PAGE_SIZE))
    page = math.max(1, math.min(page, pages))
    panel.number:SetText(page .. " / " .. pages)
    panel.prev:SetState(false, page > 1)
    panel.next:SetState(false, page < pages)
    panel.sale:SetState(tab == "sale", true)
    panel.bags:SetState(tab == "bags", true)
    panel.kept:SetState(tab == "keep", true)
    panel.marked:SetState(tab == "sell", true)
    local empty = tab == "keep" and L.noKeeps or tab == "sell" and L.noMarks
        or tab == "bags" and L.noItems or L.none
    panel.empty:SetText(pending and L.partial or empty)
    panel.empty:SetShown(#items == 0)
    panel.total:SetText(tab == "sale" and L.total:format(#items, GetMoneyString(total, true))
        or tab == "bags" and L.stacks:format(#items) or L.rules:format(#items))
    local sum = 0
    for i, row in ipairs(panel.rows) do
        local item = items[(page-1)*PAGE_SIZE + i]
        showRow(row, item)
        if item and tab == "sale" then
            visible[#visible+1] = item
            sum = sum + item.value
        end
    end
    local ready = #visible > 0 and I.canSell() and not B.Merchant.selling or false
    panel.sell:SetShown(tab == "sale" and B.Merchant.active)
    panel.sell.label:SetText(L.sell:format(GetMoneyString(sum, true)))
    panel.sell:SetState(ready, ready)
    panel.note:SetText(note(message, pending))
end

-- A bag event must never move a different batch under the player's cursor.
function V.invalidate(message)
    if not panel or not panel:IsShown() or editingList() then return end
    stale, visible = true, {}
    panel.sell:Hide()
    for _, row in ipairs(panel.rows) do
        row.action:SetState(false, false)
        row.other:SetState(false, false)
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
    V.refresh()
end

local function makeRow(parent, i)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(748, 32)
    row:SetPoint("TOPLEFT", 18, -96-(i-1)*34)
    W.Fill(row, i % 2 == 1 and W.panel or W.ink)
    row.icon = W.Icon(row, 4, 4, 24, B.icon)
    row.itemName = W.Label(row, 36, 0, 266, 32)
    row.itemName:SetWordWrap(false)
    row.amount = W.Label(row, 310, 0, 174, 32, nil, W.muted, "RIGHT")
    row:EnableMouse(true)
    row:SetScript("OnEnter", function(self)
        if self.item then W.ShowTooltip(self, self.item.name, "#" .. self.item.id) end
    end)
    row:SetScript("OnLeave", W.HideTooltip)
    row:SetScript("OnHide", W.HideTooltip)
    row.action = W.Button(row, 492, 2, 124, 28, L.keep, function()
        edit(row, tab == "keep" and "sell" or "keep")
    end)
    row.other = W.Button(row, 622, 2, 124, 28, L.remove, function(self)
        if self:IsVisible() then edit(row, tab == "bags" and "sell" or nil) end
    end)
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
    local f = W.Panel("EkoMerchantReview", 784, 510, L.merchant, B.icon)
    f.title:SetSize(318, 32)
    f.total = W.Label(f, 382, 12, 344, 32, nil, W.accent, "RIGHT")
    f.sale = W.Button(f, 18, 54, 183, 32, L.sale, function() switch("sale") end)
    f.bags = W.Button(f, 206, 54, 183, 32, L.bags, function() switch("bags") end)
    f.kept = W.Button(f, 394, 54, 183, 32, L.kept, function() switch("keep") end)
    f.marked = W.Button(f, 582, 54, 184, 32, L.marked, function() switch("sell") end)
    f.empty = W.Label(f, 42, 190, 700, 80, nil, W.muted, "CENTER")
    f.rows = {}
    for i = 1, PAGE_SIZE do f.rows[i] = makeRow(f, i) end
    W.Block(f, 18, 372, 748, 1, W.raised)
    f.prev = pageButton(f, 18, "prev", L.prevPage, -1)
    f.number = W.Label(f, 54, 382, 92, 36, nil, W.white, "CENTER")
    f.next = pageButton(f, 146, "next", L.nextPage, 1)
    f.refresh = W.Button(f, 190, 382, 168, 36, L.refresh, function() V.refresh() end)
    f.sell = W.Button(f, 366, 382, 400, 36, "", sell)
    f.note = W.Label(f, 18, 422, 748, 76, W.font.small, W.muted)
    f.onClose = function()
        events:UnregisterAllEvents()
        visible = {}
        for _, row in ipairs(f.rows) do row.item = nil end
    end
    return f
end

events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then panel:Hide() return end
    if B.Merchant.selling or stale or editingList() then return end
    if event == "ITEM_DATA_LOAD_RESULT" then
        if not panel.pending then return end
        if #visible == 0 then V.refresh() return end
    end
    V.invalidate(L.stale)
end)

function V.close()
    if panel then panel:Hide() end
end

function V.open(manage)
    if InCombatLockdown() then W.Message(B.name, E.L.locked) return end
    if not B.settings or B.failed then W.Message(B.name, E.L.failed) return end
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
