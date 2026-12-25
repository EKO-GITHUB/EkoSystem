local _, T = ...
local E, read, secret = EkoSystem, T.read, T.secret
local events = CreateFrame("Frame")
local hooked, blocked, seen, continuing, pending, selecting

-- Base textures only. A custom icon on a story option cannot identify a
-- service. See docs/research/npc-services.md for the two client contracts.
local services = {
    [132050] = true, -- Banker
    [132057] = true, -- Flight master
    [132058] = true, -- Trainer
    [132060] = true, -- Merchant
}

-- GossipOptionUIInfo has no fee or confirmation field. Reject unfamiliar
-- metadata and leave any prompt following an ordinary request to Blizzard.
local fields = {
    gossipOptionID = true, name = true, icon = true, rewards = true, status = true,
    spellID = true, flags = true, overrideIconID = true, selectOptionWhenOnlyOption = true,
    orderIndex = true, failureDescription = true,
}

local function readable(value)
    return not secret(value) and type(value) == "table" and not issecrettable(value)
end

local function ordinaryOption(api)
    if read(api.GetNumActiveQuests) ~= 0 or read(api.GetNumAvailableQuests) ~= 0 then return end
    local options = read(api.GetOptions)
    if not readable(options) or next(options) ~= 1 or next(options, 1) ~= nil then return end
    local option = options[1]
    if not readable(option) then return end
    for key, value in pairs(option) do
        if secret(key) or secret(value) or not fields[key] then return end
    end
    if not services[option.icon] or (option.overrideIconID ~= nil and option.overrideIconID ~= option.icon)
        or option.status ~= Enum.GossipOptionStatus.Available
        or (option.flags ~= 0 and option.flags ~= Enum.GossipOptionRecFlags.HideOptionIDFromClient)
        or option.spellID ~= nil or (option.failureDescription ~= nil and option.failureDescription ~= "")
        or not readable(option.rewards) or next(option.rewards) ~= nil
        or not T.number(option.orderIndex) or option.orderIndex % 1 ~= 0
        or (option.gossipOptionID ~= nil and type(option.gossipOptionID) ~= "number") then return end
    local force = read(api.ForceGossip)
    if type(force) ~= "boolean" or type(option.selectOptionWhenOnlyOption) ~= "boolean" then return end
    -- GossipFrameSharedMixin:HandleShow already submits this case.
    if not force and option.selectOptionWhenOnlyOption then return end
    return option
end

local restrictions = { "Combat", "Encounter", "ChallengeMode", "PvPMatch", "Map" }
local function candidate()
    if read(InCombatLockdown) ~= false or read(IsShiftKeyDown) ~= false
        or read(IsInInstance) ~= false or read(StaticPopup_IsAnyDialogShown) ~= false then return end
    for _, key in ipairs(restrictions) do
        local kind = Enum.AddOnRestrictionType[key]
        if not kind or read(C_RestrictedActions.IsAddOnRestrictionActive, kind) ~= false then return end
    end
    local guid = read(UnitGUID, "npc")
    if type(guid) ~= "string" or guid == "" then return end
    return ordinaryOption(C_GossipInfo), guid
end

local function cancel()
    if pending and pending.timer then pending.timer:Cancel() end
    pending = nil
end

local function disable()
    T.servicesActive, seen, continuing = false, false, false
    events:UnregisterAllEvents()
    cancel()
end

local function suspend()
    blocked = true
    disable()
end

function T.IsServiceAction(action)
    return selecting or (not secret(action) and type(action) == "string" and action:find("SelectOptionByIndex", 1, true))
end

local function visible()
    local frame = GossipFrame
    return readable(frame) and read(frame.IsForbidden, frame) == false and read(frame.IsVisible, frame) == true
end

local function interacting()
    return read(C_PlayerInteractionManager.IsInteractingWithNpcOfType, Enum.PlayerInteractionType.Gossip) == true
end

local function selected()
    if not T.servicesActive or selecting then return end
    cancel()
    -- Another listener can run before ours in the same GOSSIP_SHOW.
    if visible() or interacting() then seen = true end
end

local function submit(opening)
    if pending ~= opening then return end
    local option, guid = candidate()
    if not option or guid ~= opening.guid or option.orderIndex ~= opening.index
        or option.icon ~= opening.icon or option.gossipOptionID ~= opening.id
        or not visible() or not interacting() or pending ~= opening then return end
    pending, selecting = nil, true
    -- As on a normal button click, pass only orderIndex, never text or confirmed.
    local ok = E.Diagnostics.Call(T.name, "npcServices", "SelectOptionByIndex",
        C_GossipInfo.SelectOptionByIndex, opening.index)
    selecting = false
    if not ok then suspend() end
end

local function onEvent(_, event, first, action)
    if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        if not secret(first) and first == T.name and not T.RankAction(action)
            and (T.IsServiceAction(action) or secret(action) or not action) then
            suspend()
        end
    elseif event == "GOSSIP_SHOW" then
        local skip = seen or selecting
        seen = true
        if skip then return cancel() end
        -- Allow the normal UI and other listeners to handle the opening first.
        -- Only this first page can arm a request, even on a bypassed visit.
        local opening = {}
        pending = opening
        local option, guid = candidate()
        if pending ~= opening then return end
        if not option then return cancel() end
        opening.guid, opening.index, opening.icon, opening.id = guid, option.orderIndex, option.icon, option.gossipOptionID
        opening.timer = C_Timer.NewTimer(0, E.Diagnostics.Guard(T, "npcServices", "Opening", function()
            submit(opening)
            if pending == opening then pending = nil end
        end, suspend))
    elseif event == "GOSSIP_CLOSED" then
        cancel()
        continuing = secret(first) or first == true
        seen = continuing
    elseif event == "GOSSIP_CONFIRM" or event == "GOSSIP_ENTER_CODE" then
        seen = true
        cancel()
    elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
        if secret(first) or first ~= Enum.PlayerInteractionType.Gossip then cancel() end
    elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
        cancel()
        if continuing and not secret(first) and first ~= Enum.PlayerInteractionType.Gossip then
            seen, continuing = false, false
        end
    elseif event == "PLAYER_LEAVING_WORLD" then
        cancel()
        seen, continuing = false, false
    else
        cancel()
    end
end

local function available()
    local api = C_GossipInfo
    return not blocked and api and api.GetOptions and api.GetNumActiveQuests and api.GetNumAvailableQuests
        and api.ForceGossip and api.SelectOption and api.SelectOptionByIndex and hooksecurefunc
        and Enum.GossipOptionStatus and Enum.GossipOptionStatus.Available
        and Enum.GossipOptionRecFlags and Enum.GossipOptionRecFlags.HideOptionIDFromClient
        and Enum.PlayerInteractionType and Enum.PlayerInteractionType.Gossip
        and C_PlayerInteractionManager and C_PlayerInteractionManager.IsInteractingWithNpcOfType
        and Enum.AddOnRestrictionType and C_RestrictedActions and C_RestrictedActions.IsAddOnRestrictionActive
        and issecretvalue and issecrettable and InCombatLockdown and IsInInstance and IsShiftKeyDown and UnitGUID
        and StaticPopup_IsAnyDialogShown and C_Timer and C_Timer.NewTimer
end

function T.SetServices(enabled)
    T.servicesEnabled = enabled
    if not enabled or not available() then return disable() end
    if T.servicesActive then return end
    if not hooked then
        for _, name in ipairs({ "SelectOption", "SelectOptionByIndex" }) do
            if not pcall(hooksecurefunc, C_GossipInfo, name, selected) then return suspend() end
        end
        hooked = true
    end
    events:SetScript("OnEvent", E.Diagnostics.Guard(T, "npcServices", nil, onEvent, suspend))
    for _, event in ipairs({
        "GOSSIP_SHOW", "GOSSIP_CLOSED", "GOSSIP_CONFIRM", "GOSSIP_ENTER_CODE", "GOSSIP_OPTIONS_REFRESHED",
        "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_HIDE",
        "PLAYER_REGEN_DISABLED", "PLAYER_DEAD", "PLAYER_LEAVING_WORLD",
        "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN",
    }) do
        if not E.Listen(events, event) then return disable() end
    end
    seen = visible() or interacting()
    T.servicesActive = true
end
