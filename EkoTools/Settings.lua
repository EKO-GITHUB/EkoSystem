local _, T = ...
local E, L = EkoSystem, T.L

T.scopes = { "account", "character" }
T.options = {
    { key = "flightPaths", section = L.travel, symbol = "compass", label = L.paths, default = false, help = L.hint },
    { key = "placeBar", label = L.placement, button = L.move, help = L.moveHint, action = T.MoveBar },
    { key = "npcServices", section = L.dialogue, symbol = "EkoChat", label = L.services, default = false,
        help = L.servicesHint, keywords = L.serviceKeywords },
}
T.guidance = L.credit

function T:Hint()
    if self.servicesEnabled and not self.servicesActive then return L.services .. "   /   " .. E.L.unavailable end
    if self.enabled and not self.active then return L.paths .. "   /   " .. E.L.unavailable end
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        if self.servicesActive then
            for _, name in ipairs({ "AutoGossip", "AutoGossip-Core" }) do
                if C_AddOns.IsAddOnLoaded(name) then return L.serviceConflict:format(name, L.services) end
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
end

function T:Disable()
    T.SetServices(false)
    T.SetFlights(false)
end

E.Register(T)
