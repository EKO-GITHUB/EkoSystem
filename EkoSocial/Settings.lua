local _, S = ...
local E, L = EkoSystem, S.L
local sources = { S.buffs, S.resurrection, S.gifts, S.levels }
local common = CreateFrame("Frame")

S.options, S.guidance = {}, L.guidance
for i, source in ipairs(sources) do
    S.options[i] = { key = source.key, label = source.label, help = source.help, default = false }
end
S.options[1].section, S.options[1].symbol = L.gratitude, "EkoSocial"
S.options[4].section, S.options[4].symbol = L.milestones, "up"

local function disable(source)
    if source.frame then source.frame:UnregisterAllEvents() end
    if source.reset then source.reset() end
    if S.pending and S.pending.source == source then S.dismiss() end
    source.active = false
end

function S:Disable()
    common:UnregisterAllEvents()
    self.settings = nil
    for _, source in ipairs(sources) do disable(source) end
end

function S.stop()
    S.blocked = true
    S:Disable()
    E.Redraw()
end

local function available()
    return not S.blocked and C_PartyInfo and C_PartyInfo.IsGUIDInGroup and C_PlayerInfo and C_PlayerInfo.GUIDIsPlayer
        and LE_PARTY_CATEGORY_HOME and LE_PARTY_CATEGORY_INSTANCE and C_ChatInfo and C_ChatInfo.SendChatMessage
        and C_ChatInfo.InChatMessagingLockdown and C_SocialRestrictions and C_SocialRestrictions.CanSendChat
        and issecretvalue and InCombatLockdown and UnitIsDeadOrGhost
        and UnitGUID and UnitName and GetTime and C_Timer and C_Timer.NewTimer
end

local function enable(source)
    if source.active or not source.available() then return end
    local frame = source.frame or CreateFrame("Frame")
    source.frame = frame
    frame:SetScript("OnEvent", E.Diagnostics.Guard(S, source.key, nil, function(_, event, ...)
        if source == S.buffs then
            local unit = ...
            if issecretvalue(unit) or unit ~= "player" then return end
        end
        if not S.ready() then
            if source.reset then source.reset() end
            S.dismiss()
            return
        end
        source.handle(event, ...)
    end, function() disable(source) end))
    for _, event in ipairs(source.events) do
        if not E.Listen(frame, event) then return disable(source) end
    end
    source.active = true
    if source == S.levels and S.ready() then source.handle("PLAYER_TARGET_CHANGED") end
end

local function interrupt(_, event, addon)
    if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        if not issecretvalue(addon) and addon == S.name then S.stop() end
        return
    end
    for _, source in ipairs(sources) do if source.reset then source.reset() end end
    if event ~= "GROUP_ROSTER_UPDATE" or (S.pending and not S.outside(S.pending.person)) then S.dismiss() end
end

function S:Apply(settings)
    if not available() then return self:Disable() end
    self.settings = settings
    local active
    for _, source in ipairs(sources) do
        if settings[source.key] then enable(source) else disable(source) end
        active = active or source.active
    end
    if not active then return common:UnregisterAllEvents() end
    common:SetScript("OnEvent", E.Diagnostics.Guard(S, "emote", nil, interrupt))
    for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_DEAD", "PLAYER_LEAVING_WORLD",
        "GROUP_ROSTER_UPDATE", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
        if not E.Listen(common, event) then return self:Disable() end
    end
end

function S:Hint()
    if self.blocked then return E.L.unavailable end
    for index, source in ipairs(sources) do
        if E.Profiles.option(E.db, E.context, S.name, S.options[index]) and not source.active then
            return source.label .. "   /   " .. E.L.unavailable
        end
    end
    return self.guidance
end

E.Register(S)
