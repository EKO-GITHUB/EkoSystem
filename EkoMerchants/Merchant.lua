local _, B = ...
local E = EkoSystem
local I, L, W = B.Inventory, B.L, E.Widgets
local M = CreateFrame("Frame")
M.active = false
B.Merchant = M
local V = B.Review
local launcher, keep, quick
local offered, visit, cursor = {}
local function price(copper)
    return GetMoneyString(copper, true)
end

function M.SellPage(visible)
    if not M.active or M.selling or B.Restock.buying then return end
    M.selling = true
    B.Restock.Refresh()
    local current = visit
    local success, ok = E.Diagnostics.Call(B.name, "sale", "SellPage", I.offer, visible, keep,
        function() return M.active and visit == current end)
    M.selling = false
    if not success then
        I.saleBlocked = true
    end
    B.Restock.Refresh()
    -- Require a new preview even after a partial request.
    V.invalidate(not I.saleAvailable() and L.merchantUnavailable or (ok and L.check or L.stale))
    M.UpdateQuick()
end

function M.Toggle()
    V.open(false)
end

-- A revalidated Keep click between requests cancels the rest of the batch.
function M.RulesEditable()
    return not M.selling or (visit and visit.batch and B.settings.sellAll == true)
end

-- A queued timer owns only its original selection. Clearing it also prevents
-- an old callback from advancing a new sale in the same visit.
local function cancelQuick()
    if not visit then return end
    visit.opening = nil
    if visit.batch then
        visit.batch, M.selling = nil, false
        V.invalidate(L.stale)
        B.Restock.Refresh()
    end
end

function M.RulesChanged()
    B.Discard.cancel()
    cancelQuick()
    offered = {}
    B.BagItems.Refresh()
    M.UpdateQuick()
    V.refresh()
    B.Restock.Refresh()
end

local function budget()
    if B.settings.sellAll == true then return math.huge end
    local limit = B.settings.limit
    if type(limit) ~= "number" or not (limit >= 1) then return 0 end
    return math.min(12, math.floor(limit)) - visit.spent
end

local timerFailed
local function quickAvailable()
    return I.saleAvailable() and (B.settings.sellAll ~= true
        or (not timerFailed and C_Timer and type(C_Timer.After) == "function"))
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
    if not quick or not M.active or not visit or M.selling then return end
    offered = {}
    cursor = E.InventoryCursor()
    if B.settings.quick ~= true then return end
    if B.Restock.buying then return quick:SetState(false, false) end
    if quickAvailable() and I.canSell() then offered = quickSelection() end
    local caption = budget() <= 0 and L.limitReached or L.none
    if not quickAvailable() then caption = E.L.unavailable end
    if #offered > 0 then caption = quickText(L.quickSell, offered) end
    quick.label:SetText(caption)
    quick:SetState(false, #offered > 0)
end

local function quickSell(selection)
    if M.selling or not M.active or not visit or B.settings.quick ~= true then return end
    if #selection == 0 or #selection > budget() or not quickAvailable() or not I.canSell() then return M.UpdateQuick() end
    local current = visit
    local gear, limit, all = B.settings.gear, B.settings.limit, B.settings.sellAll
    offered = {}
    -- Charge the whole batch even on a partial or silent refusal.
    visit.spent = visit.spent + #selection
    -- Exclude the whole request before UseContainerItem can dispatch synchronous events.
    for _, row in ipairs(selection) do B.Learning.ignore(row.id) end
    M.selling = true
    quick:SetState(false, false)
    current.batch = selection
    B.Restock.Refresh()
    local function active()
        return M.active and visit == current and current.batch == selection and B.settings.quick == true
            and B.settings.gear == gear and B.settings.limit == limit and B.settings.sellAll == all
    end
    local index = all == true and 1 or nil
    local advance
    advance = E.Diagnostics.Guard(B, "quick", "Advance", function()
        if not active() then return end
        local success, ok
        if quickAvailable() then
            success, ok = E.Diagnostics.Call(B.name, "quick", "Sell", I.offer, selection, keep, active, index)
            if not success then I.saleBlocked = true end
        end
        if not active() then return end
        if ok and index and index < #selection and quickAvailable() then
            local progress = L.selling:format(index, #selection)
            quick.label:SetText(progress)
            V.progress(progress)
            index = index + 1
            if E.Diagnostics.Call(B.name, "quick", "After", C_Timer.After, 0.1, advance) then return end
            timerFailed = true
        end
        current.batch, M.selling = nil, false
        local message = not I.saleAvailable() and L.merchantUnavailable
            or not quickAvailable() and (L.sellAll .. "   /   " .. E.L.unavailable)
            or (ok and quickText(L.quickCheck, selection) or L.stale)
        if not I.saleBlocked then W.Message(B.name, message) end
        V.invalidate(message)
        M.UpdateQuick()
        B.Restock.Refresh()
    end, function()
        I.saleBlocked = true
        cancelQuick()
        quick:SetState(false, false)
        quick.label:SetText(E.L.unavailable)
    end)
    advance()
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
    B.Restock.Place()
end

-- The restock controls continue the column below these buttons.
function M.LastAction()
    return quick and quick:IsShown() and quick or launcher and launcher:IsShown() and launcher or nil
end

local function suspend()
    I.saleBlocked, M.failed = true, true
    M.Disable()
    M:UnregisterAllEvents()
end

local function merchantOpened(opening)
    local shown = I.merchantShown()
    if shown == nil then return end
    if not launcher then
        launcher = W.Button(MerchantFrame, 0, 0, 184, 32, L.review, M.Toggle, B.icon)
        launcher:ClearAllPoints()
        launcher:SetPoint("TOPLEFT", MerchantFrame, "TOPRIGHT", 6, 0)
        quick = W.Button(MerchantFrame, 0, 0, 322, 40, "", function() quickSell(offered) end):SetVariant("primary")
        quick:HookScript("OnHide", E.Diagnostics.Guard(B, "quick", "OnHide", cancelQuick, suspend))
        quick:SetScript("OnShow", E.Diagnostics.Guard(B, "quick", "OnShow", function()
            if not visit then return end
            local selection = visit.opening
            visit.opening = nil
            if selection then quickSell(selection) else M.UpdateQuick() end
        end, suspend))
        M.quick = quick
    end
    positionActions()
    V.refresh()
    if shown then
        M.UpdateQuick()
        if opening and #offered > 0 then quickSell(offered) end
    else
        -- Blizzard can show the parent after MERCHANT_SHOW. Freeze the opening
        -- batch now so late prices and newly acquired items cannot join it.
        if opening and B.settings.quick == true and quickAvailable() and not E.InventoryBusy() then
            visit.opening = quickSelection()
        end
    end
end

M:SetScript("OnEvent", E.Diagnostics.Guard(B, "merchant", nil, function(_, event)
    if event == "MERCHANT_CLOSED" then
        cancelQuick()
        V.close()
        if launcher then launcher:Hide() end
        if quick then quick:Hide() end
        offered, visit = {}, nil
        if not M.active then M:UnregisterAllEvents() end
    elseif event == "MERCHANT_SHOW" then
        if visit then return end
        visit = { spent = 0 }
        merchantOpened(true)
    else
        if visit and (visit.opening or visit.batch) and (event == "PLAYER_REGEN_DISABLED" or E.InventoryBusy()) then
            cancelQuick()
        end
        if event == "CURSOR_CHANGED" and cursor == E.InventoryCursor() then return end
        if I.merchantShown() and B.settings.quick then M.UpdateQuick() end
    end
end, suspend))

function M.Enable()
    if M.active then
        if visit and I.merchantShown() ~= nil then
            positionActions()
            M.UpdateQuick()
        end
        return
    end
    if not I.canReview() then return end
    keep = B.Rules.ensure().keep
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
    cancelQuick()
    B.Rules.revision = B.Rules.revision + 1
    M.active = false
    M:UnregisterAllEvents()
    if launcher then launcher:Hide() end
    V.close()
    if quick then quick:Hide() end
    B.Restock.Place()
    offered, keep = {}, nil
    if visit then
        -- Cancel any pending or in-flight sale, preserving only the visit budget.
        visit = { spent = visit.spent }
        E.Listen(M, "MERCHANT_CLOSED")
    end
end

local function openRules()
    V.open(true)
end

BINDING_NAME_EKOMERCHANTS_REVIEW = L.bindReview
E.Bindings.OpenReview = E.KeyBinding(openRules, B)

B.scopes = { "account", "character" }
B.pageLabel = L.merchantPage
B.options = {
    { key = "junk", section = L.trash, symbol = "review", label = L.junk, default = false, help = L.junkHint },
    { key = "quick", label = L.quick, default = false, help = L.quickHint },
    { key = "gear", label = L.gear, default = false, help = L.quickHint },
    { key = "limit", label = L.limit, default = 8, min = 1, max = 12, help = L.quickHint },
    { key = "sellAll", label = L.sellAll, default = false, help = L.sellAllHint, warning = L.sellAllHint },
    { key = "rules", label = L.manage, button = L.openRules, help = L.bagsHint, action = openRules },
    { key = "learn", label = L.learn, default = false, help = L.learnHint },
    { key = "repair", section = L.repairs, symbol = "EkoTools", label = L.repair, default = true, help = L.repairHint },
    { key = "known", section = L.shop, symbol = "check", label = L.known, default = false, help = L.knownHint },
}
local supply = { key = "restock", section = L.restockPage, symbol = "supplies", label = L.restock, default = false,
    help = L.restockHint }
B.subpage = {
    pageLabel = L.restockPage, guidance = L.restockHint,
    options = { supply, { key = "restockList", parent = supply, label = L.restockList, button = L.restockEdit,
        help = L.restockListHint, action = B.RestockList.open } },
}

function B:Apply(settings)
    if visit and (visit.opening or visit.batch) and (not settings.quick or settings.gear ~= self.settings.gear
        or settings.limit ~= self.settings.limit or settings.sellAll ~= self.settings.sellAll
        or self.database ~= E.db) then cancelQuick() end
    -- Reset and Undo replace the root even when neither sale option was active.
    if self.database ~= E.db then
        V.close()
        self.database = E.db
    end
    self.settings = settings
    self.Repair.apply(settings.repair == true)
    self.BagItems.Apply()
    self.Discard.apply(true)
    self.BagDrops.Apply(true)
    self.Skin.Apply(true)
    self.Known.Apply(settings.known == true)
    self.Shop.Apply(true)
    B.Learning.apply(settings.learn == true)
    local active = settings.junk or settings.quick
    I.watch(active)
    if active and not M.failed then
        M.Enable()
    elseif M.active then
        M.Disable()
    end
    self.Restock.apply(settings.restock == true)
end

function B:Disable()
    self.settings = nil
    self.Repair.apply(false)
    self.Discard.apply(false)
    self.BagDrops.Apply(false)
    self.BagItems.Disable()
    self.Known.Apply(false)
    self.Shop.Apply(false)
    self.Skin.Apply(false)
    B.Learning.apply(false)
    I.watch(false)
    M.Disable()
    self.Restock.apply(false)
end

-- Folder names of other merchant addons, with the name to show if it differs.
-- The first list both sells junk and repairs.
local both = { { "Leatrix_Plus", "Leatrix Plus" }, { "EnhanceQoL", "Enhance QoL" }, "Scrap",
    { "OneForAll", "OneForAll", "OneForAll" }, "Polestar", { "NaowhForever", "Naowh Forever" }, "FlowUp",
    { "DugisGuideViewerZ", "Dugi Guides" }, { "LootAppraiserReloaded", "LootAppraiser" }, "GearMatic",
    { "MagicEraser", "Magic Eraser" }, { "ControllerForever", "Controller Forever" } }
local sellers = { "Dejunk", { "GoldCapped", "Gold Capped" }, { "HorizonSuite", "Horizon Suite" },
    { "Auctionator_VendorSniper", "Auctionator: Profiteer" }, "ArkInventory", "BagSmith" }
local repairers = { { "EllesmereUIQoL", "EllesmereUI" } }
local restockers = { { "OneForAll", "OneForAll", "OneForAll" }, "Polestar" }
local shops = { { "Krowi_ExtendedVendorUI", "Krowi’s Extended Vendor UI" }, "TradeSkillMaster",
    { "ElvUI_WindTools", "ElvUI WindTools" } }

-- Selling is the riskier action, so name it first.
local function overlap(settings)
    local name = settings.quick and (E.Competing(both)[1] or E.Competing(sellers)[1])
    if name then return L.conflict:format(name, L.quick) end
    name = settings.repair and (E.Competing(both)[1] or E.Competing(repairers)[1])
    if name then return L.conflict:format(name, L.repair) end
    name = settings.restock and E.Competing(restockers)[1]
    if name then return L.conflict:format(name, L.restock) end
    name = E.Competing(shops)[1]
    return name and L.shopConflict:format(name, B.name)
end

B.guidance = L.quickHint
function B:Hint()
    if self.settings and self.settings.repair and self.Repair.blocked then
        return L.repair .. "   /   " .. E.L.unavailable
    end
    if self.settings and self.settings.learn and not self.Learning.active then
        return L.learn .. "   /   " .. E.L.unavailable
    end
    if self.settings and (self.settings.quick or self.settings.junk) and (not M.active or not I.saleAvailable()) then
        return L.merchantUnavailable
    end
    if self.settings and self.settings.quick and not quickAvailable() then
        return L.sellAll .. "   /   " .. E.L.unavailable
    end
    if self.settings and self.settings.restock and not self.Restock.available() then
        return L.restock .. "   /   " .. E.L.unavailable
    end
    if self.Skin.unavailable then return L.styleUnavailable end
    local text = self.settings and overlap(self.settings)
    if text then return text, true end
    return L.quickHint
end

-- Alpha.3 stored review under EkoBags. Keep the parent-owned keep list in place.
-- Import only once, including explicit Off values, so Inherit stays cleared on later logins.
if E.db and not E.db.merchantImported then
    for _, scope in ipairs(B.scopes) do
        for _, row in pairs(E.db.values[scope] or {}) do
            local bags = type(row) == "table" and row.EkoBags
            if type(bags) == "table" and bags.junk ~= nil and not row.EkoMerchants then
                row.EkoMerchants = { junk = bags.junk }
            end
        end
    end
    E.db.merchantImported = true
end
SLASH_EKOMERCHANTS1 = "/ekomerchants"
SLASH_EKOMERCHANTS2 = "/ekobags"
SlashCmdList.EKOMERCHANTS = E.Diagnostics.Guard(B, "review", "Slash", M.Toggle, V.close)
B.commands = { { SLASH_EKOMERCHANTS1, L.helpReview } }
E.Register(B)
