local _, B = ...
local E = EkoSystem
local I, L, W = B.Inventory, B.L, E.Widgets
local M = CreateFrame("Frame")
B.Merchant = M
local PAGE_SIZE = 8
local panel, launcher, keep, quick
local offered, spent, cursor = {}, 0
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
    local success, ok = pcall(I.offer, visible, keep)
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

-- One click submits only the stacks and total already advertised on the button.
-- Charge attempted stacks against the visit budget even on a partial or silent refusal.
function M.UpdateQuick()
    if not quick or not M.active or selling then return end
    offered = {}
    local settings = B.settings
    cursor = GetCursorInfo()
    quick:SetShown(settings.quick)
    if not settings.quick then return end
    local remaining = math.max(0, math.min(12, settings.limit) - spent)
    local total = 0
    if remaining > 0 and I.canSell() then
        for _, item in ipairs(I.scan(keep)) do
            if settings.gear or not item.gear then
                offered[#offered+1] = item
                total = total + item.value
                if #offered == remaining then break end
            end
        end
    end
    local caption = remaining == 0 and L.limitReached or L.none
    if not I.saleAvailable() then caption = E.L.unavailable end
    if #offered > 0 then caption = L.quickSell:format(#offered, price(total)) end
    quick.label:SetText(caption)
    quick:SetState(#offered > 0, #offered > 0)
end

local function quickSell()
    if selling or not M.active or not B.settings.quick or not I.canSell() or #offered == 0 then return end
    local selection = offered
    offered = {}
    spent = spent + #selection
    selling = true
    quick:SetState(false, false)
    local success, ok = pcall(I.offer, selection, keep)
    selling = false
    if not success then
        I.saleBlocked = true
        geterrorhandler()(ok)
    end
    local message = not I.saleAvailable() and L.merchantUnavailable or (ok and L.check or L.stale)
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
end

local function merchantOpened()
    if not MerchantFrame then return end
    if not launcher then
        launcher = W.Button(MerchantFrame, 0, 0, 184, 32, L.review, M.Toggle, B.icon)
        launcher:ClearAllPoints()
        launcher:SetPoint("TOPLEFT", MerchantFrame, "TOPRIGHT", 6, 0)
        quick = W.Button(MerchantFrame, 0, 0, 322, 40, "", quickSell)
        M.quick = quick
    end
    positionActions()
    M.UpdateQuick()
    -- MERCHANT_SHOW may reach this frame before the native merchant has become visible.
    if B.settings.quick and not I.canSell() then
        C_Timer.After(0, function()
            if M.active and MerchantFrame:IsShown() then M.UpdateQuick() end
        end)
    end
    render()
end

M:SetScript("OnEvent", function(_, event)
    if event == "MERCHANT_CLOSED" then
        if panel then panel:Hide() end
        if launcher then launcher:Hide() end
        if quick then quick:Hide() end
        visible, offered, spent = {}, {}, 0
        if not M.active then M:UnregisterAllEvents() end
    elseif event == "MERCHANT_SHOW" then
        merchantOpened()
    else
        if event == "CURSOR_CHANGED" and cursor == GetCursorInfo() then return end
        if MerchantFrame and MerchantFrame:IsShown() and B.settings.quick then M.UpdateQuick() end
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
        if MerchantFrame and MerchantFrame:IsShown() then
            positionActions()
            M.UpdateQuick()
        end
        return
    end
    if not I.canReview() then return end
    if EkoBagsDB and EkoBagsDB.version and EkoBagsDB.version > 1 then
        error(E.L.versionError)
    end
    EkoBagsDB = EkoBagsDB or { version = 1 }
    EkoBagsDB.keep = EkoBagsDB.keep or {}
    keep = EkoBagsDB.keep
    M.active = true
    for _, event in ipairs({ "MERCHANT_SHOW", "MERCHANT_CLOSED", "BAG_UPDATE_DELAYED",
        "BAG_SLOT_FLAGS_UPDATED", "ITEM_DATA_LOAD_RESULT", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "CURSOR_CHANGED" }) do
        E.Listen(M, event)
    end
    if MerchantFrame and MerchantFrame:IsShown() then merchantOpened() end
end

function M.Disable()
    M.active = false
    M:UnregisterAllEvents()
    if launcher then launcher:Hide() end
    if panel then panel:Hide() end
    if quick then quick:Hide() end
    visible, offered, keep = {}, {}, nil
    if not MerchantFrame or not MerchantFrame:IsShown() or spent == 0 then
        spent = 0
    else
        -- Preserve the cap if the feature is switched off and back on during this visit.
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
    self.settings = settings
    local active = settings.junk or settings.quick
    I.watch(active)
    if active then M.Enable() else M.Disable() end
end

function B:Disable()
    I.watch(false)
    M.Disable()
end

function B:Status()
    return L.junk .. " " .. (M.active and self.settings.junk and E.L.yes or E.L.no)
        .. "  /  " .. L.quick .. " " .. (M.active and self.settings.quick and I.saleAvailable() and E.L.yes or E.L.no)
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
E.Register(B)
