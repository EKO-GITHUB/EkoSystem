local _, B = ...
local E = EkoSystem
local L, I = B.L, B.Inventory
local V = B.View
local changed

-- Releasing the native container layout must wait for combat to end.
B.deferDisable = true

function B:Apply(settings)
    self.settings = settings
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
