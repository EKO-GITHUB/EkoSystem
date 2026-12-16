local _, B = ...
local E = EkoSystem
local L, I = B.L, B.Inventory
local V = B.View
local changed

local function enableBags()
    local manager = ContainerFrameSettingsManager
    if not V.available() then V.disable() return end
    if not manager:IsUsingCombinedBags() then
        changed = true
        manager:OnCombinedBagSettingChanged(true)
    end
    V.enable()
end

local function disableBags()
    V.disable()
    if changed then
        changed = nil
        local manager = ContainerFrameSettingsManager
        if manager and manager.OnCombinedBagSettingChanged then
            manager:OnCombinedBagSettingChanged(C_CVar.GetCVarBool("combinedBags"))
        end
    end
end

B.scopes = { "account", "character" }
B.options = {
    { key = "combined", section = L.layout, symbol = "layout", label = L.combined, default = false },
    { key = "mode", label = L.mode, default = "all", choices = {
        { "all", L.all }, { "regular", L.regular }, { "separate", L.separate },
    }, help = L.regularHint },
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

function B:Apply(settings)
    self.settings = settings
    I.watch(settings.combined)
    if settings.combined then enableBags() else disableBags() end
end

function B:Disable()
    I.watch(false)
    disableBags()
end

function B:Status()
    local function state(on) return on and E.L.yes or E.L.no end
    return table.concat({
        L.combined .. " " .. state(self.active),
        L.sort .. " " .. state(self.active and self.settings.sort and C_Container.SortBags and not I.sortBlocked),
    }, "  /  ")
end

B.guidance = L.hint
function B:Hint()
    if self.settings and self.settings.combined and (not self.active or V.unavailable) then return L.unsupported end
    if self.active and (not C_Container.SortBags or I.sortBlocked) then
        return L.sortNow .. "  /  " .. E.L.unavailable
    end
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        for _, other in ipairs({ "Bagnon", "Baganator", "BetterBags", "ArkInventory", "EllesmereUIBags" }) do
            if C_AddOns.IsAddOnLoaded(other) then
                return L.conflict:format(other, L.combined)
            end
        end
    end
    return L.hint
end

E.Register(B)
