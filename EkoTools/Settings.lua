local _, T = ...
local E, L = EkoSystem, T.L

T.scopes = { "account", "character" }
local ranks = { key = "spellRanks", label = L.ranks, default = false, help = L.ranksHint, keywords = L.rankKeywords }
T.options = {
    { key = "flightPaths", section = L.travel, symbol = "compass", label = L.paths, default = false, help = L.hint },
    { key = "placeBar", label = L.placement, button = L.move, help = L.moveHint, action = T.MoveBar },
    { key = "npcServices", section = L.automation, symbol = "sliders", label = L.services, default = false,
        help = L.servicesHint, keywords = L.serviceKeywords },
    ranks,
    { key = "upgradeRanks", parent = ranks, label = L.ranksLower, button = L.ranksUpgrade, help = L.ranksUpgradeHint,
        action = T.UpgradeRanks },
    { key = "breath", section = L.warnings, symbol = "warning", label = L.breath, default = false,
        help = L.breathHint, keywords = L.breathKeywords },
}
T.guidance = L.credit

function T:Hint()
    if self.servicesEnabled and not self.servicesActive then return L.services .. "   /   " .. E.L.unavailable end
    if self.ranksEnabled and (self.ranksStopped or not self.ranksActive) then return L.ranks .. "   /   " .. E.L.unavailable end
    if self.breathEnabled and not self.breathActive then return L.breath .. "   /   " .. E.L.unavailable end
    if self.enabled and not self.active then return L.paths .. "   /   " .. E.L.unavailable end
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        if self.servicesActive then
            for _, name in ipairs({ "AutoGossip", "AutoGossip-Core" }) do
                if C_AddOns.IsAddOnLoaded(name) then return L.serviceConflict:format(name, L.services) end
            end
        end
        if self.ranksActive and C_AddOns.IsAddOnLoaded("AutoSpellRanks") then
            return L.ranksConflict:format("AutoSpellRanks", L.ranks)
        end
        if self.breathActive then
            for _, name in ipairs({ "RXPGuides", "EllesmereUIResourceBars" }) do
                if C_AddOns.IsAddOnLoaded(name) then return L.breathConflict:format(name, L.breath) end
            end
        end
        if self.active then
            for _, name in ipairs({ "InFlight", "InFlight_Load", "TaxiTimer", "ForeverFlightPath" }) do
                if C_AddOns.IsAddOnLoaded(name) then return L.conflict:format(name, L.paths) end
            end
        end
    end
    return L.credit
end

function T:Apply(settings)
    T.SetFlights(settings.flightPaths == true)
    T.SetServices(settings.npcServices == true)
    T.SetRanks(settings.spellRanks == true)
    -- Off starts afresh next time. Disable and failures keep the saved ranks.
    if settings.spellRanks ~= true then T.ForgetRanks() end
    T.SetBreath(settings.breath == true)
end

function T:Disable()
    T.SetBreath(false)
    T.SetRanks(false)
    T.SetServices(false)
    T.SetFlights(false)
end

E.Register(T)
