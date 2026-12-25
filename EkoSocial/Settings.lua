local _, S = ...
local E, L = EkoSystem, S.L
local sources = { S.buffs, S.resurrection, S.gifts, S.levels }
local common = CreateFrame("Frame")

S.guidance = L.guidance
S.options = {
    { key = "mode", label = L.mode, help = L.guidance, default = "ask", section = E.L.general, symbol = "sliders",
        choices = { { "ask", L.ask, help = L.askHint }, { "automatic", E.L.auto, help = L.automaticHint } } },
}
for _, source in ipairs(sources) do
    source.option = { key = source.key, label = source.label, help = source.help, default = false }
    table.insert(S.options, source.option)
end
S.buffs.option.section, S.buffs.option.symbol = L.gratitude, "EkoSocial"
S.levels.option.section, S.levels.option.symbol = L.milestones, "up"

-- In 0.32 each switch held false, true (Ask) or "automatic". Resolve old
-- character overrides before replacing the account's values with booleans.
local function legacyMode(profile, account)
    local mode
    for _, source in ipairs(sources) do
        local value = profile[source.key]
        if value == nil and account then value = account[source.key] end
        if value == true then return "ask" end -- Mixed modes always require confirmation.
        if value == "automatic" then mode = "automatic" end
    end
    return mode
end

local function migrate(profile, mode, inherited)
    if mode and mode ~= inherited then profile.mode = mode end
    for _, source in ipairs(sources) do
        local value = profile[source.key]
        if value ~= nil then profile[source.key] = value == true or value == "automatic" end
    end
end

if E.db then
    local values = E.db.values
    local account = values.account and values.account.account and values.account.account[S.name] or {}
    if account.mode == nil then
        local mode = legacyMode(account) or "ask"
        for _, row in pairs(values.character or {}) do
            local profile = row[S.name]
            if profile and profile.mode == nil then migrate(profile, legacyMode(profile, account), mode) end
        end
        migrate(account, mode, "ask")
    end
end

local function disable(source)
    if source.frame then source.frame:UnregisterAllEvents() end
    if source.reset then source.reset() end
    if S.pending and S.pending.source == source then S.dismiss() end
    source.active, source.mode = false, nil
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
        and LE_PARTY_CATEGORY_HOME and LE_PARTY_CATEGORY_INSTANCE and C_ChatInfo
        and C_ChatInfo.InChatMessagingLockdown and C_SocialRestrictions and C_SocialRestrictions.CanSendChat
        and issecretvalue and InCombatLockdown and UnitIsDeadOrGhost
        and UnitGUID and UnitName and GetTime and C_Timer and C_Timer.NewTimer
end

local function enable(source, mode)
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
    source.active, source.mode = true, mode
    if source == S.levels and S.ready() then source.handle("PLAYER_TARGET_CHANGED") end
end

local function interrupt(_, event, addon)
    if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        if issecretvalue(addon) then
            if S.sending then S.stop() end
        elseif addon == S.name then S.stop() end
        return
    end
    for _, source in ipairs(sources) do if source.reset then source.reset() end end
    if event ~= "GROUP_ROSTER_UPDATE" or (S.pending and not S.outside(S.pending.person)) then S.dismiss() end
end

function S:Apply(settings)
    if not available() then return self:Disable() end
    self.settings = settings
    local mode = settings.mode
    local supported = (mode == "ask" and C_ChatInfo.SendChatMessage)
        or (mode == "automatic" and C_ChatInfo.PerformEmote)
    local active
    for _, source in ipairs(sources) do
        local enabled = settings[source.key] == true and supported
        -- Discard the previous mode's preview, trade, level or resurrection observation.
        if source.mode ~= mode or not enabled then disable(source) end
        if enabled then enable(source, mode) end
        active = active or source.active
    end
    if not active then return common:UnregisterAllEvents() end
    common:SetScript("OnEvent", E.Diagnostics.Guard(S, "emote", nil, interrupt))
    for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_DEAD", "PLAYER_LEAVING_WORLD",
        "GROUP_ROSTER_UPDATE", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
        if not E.Listen(common, event) then return self:Disable() end
    end
end

-- Folder names of addons that thank players for buffs, with the name to show if it differs.
local others = { { "TFTB", "Thanks for the Buff" }, "BuffTap", "Manners" }

function S:Hint()
    if self.blocked then return E.L.unavailable end
    for _, source in ipairs(sources) do
        if E.Profiles.option(E.db, E.context, S.name, source.option) and not source.active then
            return source.label .. "   /   " .. E.L.unavailable
        end
    end
    local name = S.buffs.active and E.Competing(others)[1]
    if name then return L.buffsConflict:format(name, L.buffs), true end
    return self.guidance
end

E.Register(S)
