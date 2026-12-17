local _, B = ...
local E = EkoSystem
local I, L, W = B.Inventory, B.L, E.Widgets
local M = CreateFrame("Frame")
B.Merchant = M
local PAGE_SIZE = 8
local panel, launcher, keep, quick
local offered, visit, cursor = {}
local showingKeep, page, visible, selling, stale
local function price(copper)
    return GetMoneyString(copper, true)
end

local function keptItems()
    local items = {}
    for id, name in pairs(keep) do
        items[#items+1] = { id = id, name = name }
    end
    table.sort(items, function(a, b) return a.id < b.id end)
    return items
end

local function render(message)
    if not M.active or not panel or not panel:IsShown() then return end
    stale = false
    panel.refresh:Hide()
    local items, total, pending
    if showingKeep then
        items = keptItems()
    else
        items, total, pending = I.scan(keep)
    end
    panel.pending = pending
    local pages = math.max(1, math.ceil(#items / PAGE_SIZE))
    page = math.max(1, math.min(page, pages))
    panel.number:SetText(page .. " / " .. pages)
    panel.prev:SetState(false, page > 1)
    panel.next:SetState(false, page < pages)
    panel.kept:SetState(showingKeep, true)
    panel.sale:SetState(not showingKeep, true)
    panel.empty:SetText(showingKeep and L.noKeeps or L.none)
    panel.empty:SetShown(#items == 0)
    panel.total:SetText(showingKeep and tostring(#items) or L.total:format(#items, price(total)))
    local sum = 0
    visible = {}
    for i, row in ipairs(panel.rows) do
        local item = items[(page-1)*PAGE_SIZE + i]
        W.HideTooltip(row)
        row:SetShown(item ~= nil)
        row.item = item
        if item then
            local texture = item.icon
            if showingKeep and C_Item.GetItemIconByID then texture = C_Item.GetItemIconByID(item.id) end
            W.SetIcon(row.icon, texture or B.icon)
            row.action.label:SetText(showingKeep and L.remove or L.keep)
            if showingKeep then
                row.itemName:SetText(item.name)
                row.amount:SetText("#" .. item.id)
            else
                visible[#visible+1] = item
                sum = sum + item.value
                row.itemName:SetText(item.count .. " × " .. item.name)
                row.amount:SetText(price(item.value))
            end
        end
    end
    panel.sell:SetShown(not showingKeep)
    local ready = I.canSell() and not selling and #visible > 0
    panel.sell.label:SetText(L.sell:format(price(sum)))
    panel.sell:SetState(ready, ready and true or false)
    local note = (not I.saleAvailable() and L.merchantUnavailable) or message
        or (pending and L.partial) or (I.canSell() and L.click or L.away)
    panel.note:SetText(showingKeep and L.scope or note)
end

-- Do not slide a new page under the player's mouse between clicks.
local function invalidate(message)
    if not panel or not panel:IsShown() or showingKeep then return end
    stale = true
    panel.sell:Hide()
    panel.refresh:Show()
    panel.note:SetText(message)
end

local function sell()
    if not M.active or stale or selling or showingKeep or not panel:IsShown() or #visible == 0 then return end
    selling = true
    panel.sell:SetState(false, false)
    local current = visit
    local success, ok = pcall(I.offer, visible, keep, function() return M.active and visit == current end)
    -- Require a new preview before another sale, including after a partial request.
    visible = {}
    selling = false
    if not success then
        I.saleBlocked = true
        geterrorhandler()(ok)
    end
    if not I.saleAvailable() then
        invalidate(L.merchantUnavailable)
    else
        invalidate(ok and L.check or L.stale)
    end
end

local function switch(kept)
    showingKeep, page = kept, 1
    render()
end

local function makeRow(parent, i)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(526, 32)
    row:SetPoint("TOPLEFT", 17, -96-(i-1)*34)
    if i % 2 == 1 then W.Fill(row, W.surface) end
    row.icon = W.Icon(row, 4, 4, 24, B.icon)
    row.itemName = W.Label(row, 36, 0, 235, 32)
    row:EnableMouse(true)
    row:SetScript("OnEnter", function(self)
        if self.item then W.ShowTooltip(self, self.item.name, "#" .. self.item.id) end
    end)
    row:SetScript("OnLeave", W.HideTooltip)
    row:SetScript("OnHide", W.HideTooltip)
    row.amount = W.Label(row, 277, 0, 138, 32, nil, W.muted, "RIGHT")
    row.action = W.Button(row, 424, 2, 100, 28, L.keep, function()
        if not M.active or not row.item or selling then return end
        if showingKeep then keep[row.item.id] = nil else keep[row.item.id] = row.item.name end
        render()
        M.UpdateQuick()
    end)
    return row
end

local function build()
    local f = W.Panel("EkoMerchantReview", 560, 482, L.merchant, B.icon)
    f.sale = W.Button(f, 18, 54, 152, 30, L.sale, function() switch(false) end)
    f.kept = W.Button(f, 175, 54, 118, 30, L.kept, function() switch(true) end)
    f.total = W.Label(f, 297, 54, 245, 30, nil, W.accent, "RIGHT")
    f.empty = W.Label(f, 20, 171, 520, 80, nil, W.muted, "CENTER")
    f.rows = {}
    for i = 1, PAGE_SIZE do f.rows[i] = makeRow(f, i) end
    f.prev = W.Button(f, 18, 380, 40, 35, "<", function() page = page-1 render() end)
    f.number = W.Label(f, 58, 380, 70, 35, nil, W.white, "CENTER")
    f.next = W.Button(f, 128, 380, 40, 35, ">", function() page = page+1 render() end)
    f.sell = W.Button(f, 177, 380, 365, 35, "", sell)
    f.refresh = W.Button(f, 177, 380, 365, 35, L.refresh, function() render() end)
    f.note = W.Label(f, 18, 423, 524, 50, nil, W.muted)
    return f
end

function M.Toggle()
    if not M.active then E.Widgets.Message(B.name, L.disabled) return end
    panel = panel or build()
    if panel:IsShown() then panel:Hide() return end
    panel:Show()
    switch(false)
end

local function budget()
    local limit = B.settings.limit
    if type(limit) ~= "number" or not (limit >= 1) then return 0 end
    return math.min(12, math.floor(limit)) - visit.spent
end

local function quickSelection()
    local remaining = budget()
    local selection = {}
    if remaining <= 0 then return selection end
    for _, item in ipairs(I.scan(keep)) do
        if B.settings.gear == true or not item.gear then
            selection[#selection+1] = item
            if #selection == remaining then break end
        end
    end
    return selection
end

local function quickText(format, selection)
    local total = 0
    for _, item in ipairs(selection) do total = total + item.value end
    return format:format(#selection, price(total))
end

-- Refreshes only advertise a batch for a manual click.
function M.UpdateQuick()
    if not quick or not M.active or not visit or selling then return end
    offered = {}
    cursor = E.InventoryCursor()
    if B.settings.quick ~= true then return end
    if I.canSell() then offered = quickSelection() end
    local caption = budget() <= 0 and L.limitReached or L.none
    if not I.saleAvailable() then caption = E.L.unavailable end
    if #offered > 0 then caption = quickText(L.quickSell, offered) end
    quick.label:SetText(caption)
    quick:SetState(#offered > 0, #offered > 0)
end

local function quickSell(selection)
    if selling or not M.active or not visit or B.settings.quick ~= true then return end
    if #selection == 0 or #selection > budget() or not I.canSell() then return M.UpdateQuick() end
    local current = visit
    local gear, limit = B.settings.gear, B.settings.limit
    offered = {}
    -- Charge the whole batch even on a partial or silent refusal.
    visit.spent = visit.spent + #selection
    selling = true
    quick:SetState(false, false)
    local success, ok = pcall(I.offer, selection, keep, function()
        return M.active and visit == current and B.settings.quick == true
            and B.settings.gear == gear and B.settings.limit == limit
    end)
    selling = false
    if not success then
        I.saleBlocked = true
        geterrorhandler()(ok)
    end
    if visit ~= current then return end
    local message = not I.saleAvailable() and L.merchantUnavailable
        or (ok and quickText(L.quickCheck, selection) or L.stale)
    W.Message(B.name, message)
    invalidate(message)
    M.UpdateQuick()
end

local function positionActions()
    if not launcher then return end
    launcher:SetShown(B.settings.junk)
    quick:ClearAllPoints()
    if B.settings.junk then
        quick:SetPoint("TOPLEFT", launcher, "BOTTOMLEFT", 0, -4)
    else
        quick:SetPoint("TOPLEFT", MerchantFrame, "TOPRIGHT", 6, 0)
    end
    quick:SetShown(B.settings.quick == true)
end

local function merchantOpened(opening)
    local shown = I.merchantShown()
    if shown == nil then return end
    if not launcher then
        launcher = W.Button(MerchantFrame, 0, 0, 184, 32, L.review, M.Toggle, B.icon)
        launcher:ClearAllPoints()
        launcher:SetPoint("TOPLEFT", MerchantFrame, "TOPRIGHT", 6, 0)
        quick = W.Button(MerchantFrame, 0, 0, 322, 40, "", function() quickSell(offered) end)
        quick:SetScript("OnShow", function()
            if not visit or not visit.waiting then return end
            local selection = visit.opening
            visit.waiting, visit.opening = nil, nil
            if selection then quickSell(selection) else M.UpdateQuick() end
        end)
        M.quick = quick
    end
    positionActions()
    render()
    if shown then
        M.UpdateQuick()
        if opening and #offered > 0 then quickSell(offered) end
    else
        -- Blizzard can show the parent after MERCHANT_SHOW. Freeze the opening
        -- batch now so late prices and newly acquired items cannot join it.
        visit.waiting = true
        if opening and B.settings.quick == true and I.saleAvailable() and not E.InventoryBusy() then
            visit.opening = quickSelection()
        end
    end
end

M:SetScript("OnEvent", function(_, event)
    if event == "MERCHANT_CLOSED" then
        if panel then panel:Hide() end
        if launcher then launcher:Hide() end
        if quick then quick:Hide() end
        visible, offered, visit = {}, {}, nil
        if not M.active then M:UnregisterAllEvents() end
    elseif event == "MERCHANT_SHOW" then
        if visit then return end
        visit = { spent = 0 }
        merchantOpened(true)
    else
        if visit and visit.opening and (event == "PLAYER_REGEN_DISABLED" or E.InventoryBusy()) then
            visit.opening = nil
        end
        if event == "CURSOR_CHANGED" and cursor == E.InventoryCursor() then return end
        if I.merchantShown() and B.settings.quick then M.UpdateQuick() end
        if not panel or not panel:IsShown() or selling then return end
        if event == "BAG_UPDATE_DELAYED" or event == "BAG_SLOT_FLAGS_UPDATED" then
            invalidate(L.stale)
        elseif event == "ITEM_DATA_LOAD_RESULT" and not stale and panel.pending then
            render()
        elseif event == "PLAYER_REGEN_DISABLED" then
            panel:Hide()
        end
    end
end)

function M.Enable()
    if M.active then
        if visit and I.merchantShown() ~= nil then
            positionActions()
            M.UpdateQuick()
        end
        return
    end
    if not I.canReview() then return end
    if not E.Profiles.supported(EkoBagsDB) then error(E.L.versionError) end
    EkoBagsDB = EkoBagsDB or { version = 1 }
    EkoBagsDB.keep = EkoBagsDB.keep or {}
    keep = EkoBagsDB.keep
    M.active = true
    for _, event in ipairs({ "MERCHANT_SHOW", "MERCHANT_CLOSED", "BAG_UPDATE_DELAYED",
        "BAG_SLOT_FLAGS_UPDATED", "ITEM_DATA_LOAD_RESULT", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "CURSOR_CHANGED" }) do
        E.Listen(M, event)
    end
    -- Enabling mid-visit may restore controls, never an opening sale.
    if visit or I.merchantShown() then
        visit = visit or { spent = 0 }
        merchantOpened(false)
    end
end

function M.Disable()
    M.active = false
    M:UnregisterAllEvents()
    if launcher then launcher:Hide() end
    if panel then panel:Hide() end
    if quick then quick:Hide() end
    visible, offered, keep = {}, {}, nil
    if visit then
        -- Cancel any pending or in-flight sale, preserving only the visit budget.
        visit = { spent = visit.spent }
        E.Listen(M, "MERCHANT_CLOSED")
    end
end

B.scopes = { "account", "character" }
B.options = {
    { key = "junk", section = L.manual, symbol = "review", label = L.junk, default = false },
    { key = "quick", section = L.selling, symbol = "bolt", label = L.quick, default = false, help = L.quickHint },
    { key = "gear", label = L.gear, default = false, help = L.quickHint },
    { key = "limit", label = L.limit, default = 8, min = 1, max = 12, help = L.quickHint },
}

function B:Apply(settings)
    if visit and visit.opening and (not settings.quick or settings.gear ~= self.settings.gear
        or settings.limit ~= self.settings.limit) then visit.opening = nil end
    self.settings = settings
    local active = settings.junk or settings.quick
    I.watch(active)
    if active then M.Enable() else M.Disable() end
end

function B:Disable()
    I.watch(false)
    M.Disable()
end

B.guidance = L.quickHint
function B:Hint()
    if self.settings and (self.settings.quick or self.settings.junk) and (not M.active or not I.saleAvailable()) then
        return L.merchantUnavailable
    end
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        for _, name in ipairs({ "Scrap", "Dejunk" }) do
            if C_AddOns.IsAddOnLoaded(name) then return L.conflict:format(name, L.quick) end
        end
    end
    return L.quickHint
end

-- Alpha.3 stored review under EkoBags. Keep the parent-owned keep list in place.
-- Import only once, including explicit Off values, so Inherit stays cleared on later logins.
if E.db and not E.db.merchantImported then
    for _, scope in ipairs(B.scopes) do
        for _, row in pairs(E.db.values[scope] or {}) do
            if row.EkoBags and row.EkoBags.junk ~= nil and not row.EkoMerchant then
                row.EkoMerchant = { junk = row.EkoBags.junk }
            end
        end
    end
    E.db.merchantImported = true
end
SLASH_EKOMERCHANT1 = "/ekomerchant"
SLASH_EKOMERCHANT2 = "/ekobags"
SlashCmdList.EKOMERCHANT = M.Toggle
B.commands = { { SLASH_EKOMERCHANT1 .. "  /  " .. SLASH_EKOMERCHANT2, L.helpReview } }
E.Register(B)
