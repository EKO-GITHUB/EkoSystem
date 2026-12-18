local _, B = ...
local E = EkoSystem
local L, I = B.L, B.Inventory
local V = B.View
local changed

-- Releasing the native container layout must wait for combat to end.
B.deferDisable = true

function B:Apply(settings)
    self.settings = settings
    self.bankSettings = { columns = settings.bankColumns, slotSize = settings.bankSlotSize,
        reverse = settings.bankReverse, empty = settings.bankEmpty, bags = settings.bankBags ~= false }
    if not V.available() then self:Disable() return end
    local manager = ContainerFrameSettingsManager
    if not manager:IsUsingCombinedBags() then
        changed = true
        manager:OnCombinedBagSettingChanged(true)
    end
    V.enable()
    B.BankHistory.enable()
    I.watch(true)
    B.Banks.watch(true)
end

function B:Disable()
    B.Banks.watch(false)
    I.watch(false)
    V.disable()
    B.BankHistory.disable()
    if changed then
        changed = nil
        local manager = ContainerFrameSettingsManager
        if manager and manager.OnCombinedBagSettingChanged then
            manager:OnCombinedBagSettingChanged(C_CVar.GetCVarBool("combinedBags"))
        end
    end
end

B.scopes = { "account", "character" }
B.commands = { { "/eko bags reset", L.helpReset, run = B.Placement.reset } }
B.pageLabel = L.bags
B.options = {
    { key = "mode", section = L.layout, symbol = "layout", label = L.mode, default = "all", keywords = L.assign, choices = {
        { "all", L.all }, { "regular", L.regular }, { "separate", L.separate, help = L.assignHint },
    }, help = L.regularHint },
    { key = "columns", label = L.columns, default = "auto", slider = V.columns, help = L.columnHint },
    { key = "slotSize", label = L.slotSize, default = 100, slider = V.slotSize, help = L.sizeHint },
    { key = "order", section = L.organization, symbol = "order", label = L.order, default = V.defaultOrder, sequence = V.sequence, help = L.orderHint },
    { key = "reverse", label = L.direction, default = false, choices = {
        { false, L.forward }, { true, L.reverse },
    } },
    { key = "sort", label = L.sort, default = true },
    { key = "hideUpgrade", section = L.visibility, symbol = "eye", keywords = L.upgradeOffer,
        label = L.upgrade, default = false, help = L.upgradeHint },
    { key = "empty", label = L.empty, default = "slots", choices = {
        { "slots", L.slots }, { "none", L.nothing }, { "summary", L.summary },
    }, help = L.emptyHint },
    { key = "count", label = L.count, default = true },
}

-- A bank field inherits the corresponding resolved bag preference until
-- the player edits it. Never copy those preferences into SavedVariables.
local function bankOption(key, source)
    for _, opt in ipairs(B.options) do
        if opt.key == source then
            return { key = key, label = opt.label, inherit = source, default = opt.default,
                slider = opt.slider, choices = opt.choices, help = opt.help }
        end
    end
end
local columns = bankOption("bankColumns", "columns")
columns.section, columns.symbol = L.bankLayout, "bank"
B.subpage = {
    pageLabel = L.bank, guidance = L.bankHint,
    options = { columns, bankOption("bankSlotSize", "slotSize"),
        bankOption("bankReverse", "reverse"), bankOption("bankEmpty", "empty") },
}
if WOW_PROJECT_CAMELOT and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT then
    table.insert(B.subpage.options, { key = "bankBags", label = L.bankBags, default = true, help = L.bankBagsHint })
end

B.guidance = L.hint
function B:Hint()
    if self.settings and (not self.active or V.unavailable) then return L.unsupported end
    if self.active and (not C_Container.SortBags or I.sortBlocked) then
        return L.sortNow .. "  /  " .. E.L.unavailable
    end
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        for _, other in ipairs({ "Bagnon", "Baganator", "BetterBags", "ArkInventory", "EllesmereUIBags" }) do
            if C_AddOns.IsAddOnLoaded(other) then
                return L.conflict:format(other, B.name)
            end
        end
    end
    return L.hint
end

E.Register(B)
