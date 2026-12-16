local _, B = ...
local E = EkoSystem
local W, L, I = E.Widgets, B.L, B.Inventory
local toolbar, changed, generation
local function updateCount()
    local display = B.settings and B.settings.count
    if display then toolbar.count:SetText(L.free:format(I.capacity())) end
    toolbar.count:SetShown(display == true)
    toolbar.sort:SetState(false, C_Container.SortBags ~= nil and not I.sortBlocked)
end

local function manualSort()
    if B.active and not I.sort() then
        updateCount()
        E.Widgets.Message(B.name, (I.sortBlocked and E.L.unavailable or L.busy))
    end
end

local function createToolbar()
    -- This child follows the native container. No replacement keybinds, global bag hooks or CVar writes.
    local bar = CreateFrame("Frame", nil, ContainerFrameCombinedBags)
    bar:Hide()
    bar:SetSize(336, 36)
    bar:SetPoint("BOTTOMRIGHT", ContainerFrameCombinedBags, "TOPRIGHT", 0, 4)
    bar:SetClampedToScreen(true)
    W.Fill(bar, W.ink)
    bar.stripe = W.Block(bar, 0, 0, 2, 36, W.accent)
    bar.icon = W.Icon(bar, 8, 6, 24, B.icon)
    bar.brand = W.Label(bar, 40, 0, 68, 36, nil, W.accent)
    bar.brand:SetText(B.name)
    bar.count = W.Label(bar, 108, 0, 120, 36, W.font.small, W.muted, "CENTER")
    bar.sort = W.Button(bar, 232, 4, 100, 28, L.sortNow, manualSort)
    bar:SetScript("OnEvent", updateCount)
    bar:SetScript("OnShow", function(self)
        E.Listen(self, "BAG_UPDATE_DELAYED")
        updateCount()
        if not B.active or not B.settings.sort or InCombatLockdown() then return end
        local opening = {}
        generation = opening
        -- Wait for the merchant, bank or trade opening the bags to become visible.
        C_Timer.After(0, function()
            if generation == opening and B.active and B.settings.sort and self:IsVisible() then
                I.sort()
                if I.sortBlocked then updateCount() end
            end
        end)
    end)
    bar:SetScript("OnHide", function(self)
        generation = nil
        self:UnregisterAllEvents()
    end)
    return bar
end

local function available()
    local manager = ContainerFrameSettingsManager
    return ContainerFrameCombinedBags and manager and manager.IsUsingCombinedBags
        and manager.OnCombinedBagSettingChanged and C_Container and C_CVar and C_CVar.GetCVarBool
        and C_Container.GetContainerNumFreeSlots and C_Container.GetContainerNumSlots
        and C_Container.GetContainerItemInfo
end

local function enableBags()
    if not available() then return end
    toolbar = toolbar or createToolbar()
    if not B.active then
        local manager = ContainerFrameSettingsManager
        if not manager:IsUsingCombinedBags() then
            changed = true
            manager:OnCombinedBagSettingChanged(true)
        end
        -- Suppress the initial sort if enabling over an already open inventory.
        toolbar:Show()
        B.active = true
    end
    local tone = W.roles[B.settings.role] or W.accent
    W.Tint(toolbar.stripe, toolbar.brand, tone)
    if toolbar:IsVisible() then updateCount() end
end

local function disableBags()
    B.active, generation = false, nil
    if toolbar then toolbar:Hide() toolbar:UnregisterAllEvents() end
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
    { key = "combined", label = L.combined, default = false },
    { key = "sort", label = L.sort, default = true },
    { key = "count", label = L.count, default = true },
    { key = "junk", label = L.junk, default = false },
}

function B:Apply(settings)
    self.settings = settings
    I.watch(settings.combined or settings.junk)
    if settings.combined then enableBags() else disableBags() end
    if settings.junk then self.Merchant.Enable() else self.Merchant.Disable() end
end

function B:Disable()
    I.watch(false)
    self.Merchant.Disable()
    disableBags()
end

function B:Status()
    local function state(on) return on and E.L.yes or E.L.no end
    return table.concat({
        L.combined .. " " .. state(self.active),
        L.sort .. " " .. state(self.active and self.settings.sort and C_Container.SortBags and not I.sortBlocked),
        L.junk .. " " .. state(self.Merchant.active),
        L.merchant .. " " .. state(self.Merchant.active and I.saleAvailable()),
    }, "  /  ")
end

function B:Hint()
    if self.settings and self.settings.combined and not self.active then return L.unsupported end
    if self.active and (not C_Container.SortBags or I.sortBlocked) then
        return L.sortNow .. "  /  " .. E.L.unavailable
    end
    if self.settings and self.settings.junk and (not self.Merchant.active or not I.saleAvailable()) then
        return L.merchantUnavailable
    end
    local conflicts = {}
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        for _, other in ipairs({ "Bagnon", "Baganator", "BetterBags", "ArkInventory", "EllesmereUIBags" }) do
            if C_AddOns.IsAddOnLoaded(other) then
                conflicts[#conflicts+1] = L.conflict:format(other, L.combined)
                break
            end
        end
        for _, other in ipairs({ "Scrap", "Dejunk" }) do
            if C_AddOns.IsAddOnLoaded(other) then
                conflicts[#conflicts+1] = L.conflict:format(other, L.junk)
                break
            end
        end
    end
    return #conflicts > 0 and table.concat(conflicts, " ") or L.hint
end

SLASH_EKOBAGS1 = "/ekobags"
SlashCmdList.EKOBAGS = B.Merchant.Toggle
E.Register(B)
