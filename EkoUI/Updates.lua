local addon, E = ...
local chat, prefix = C_ChatInfo, "EkoSystemVer1"
local listener = CreateFrame("Frame")
local installed, current, registered, blocked
local joined, pending, lastSend = {}, {}, {}

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

-- Match the release tool's numeric ordering. Never store or display arbitrary peer text.
local function parse(text)
    if secret(text) or type(text) ~= "string" or #text > 32 then return end
    local major, minor, patch, suffix = text:match("^(%d+)%.(%d+)%.(%d+)(.*)$")
    if not major then return end
    local rank, build = 2, "0"
    if suffix ~= "" then
        local stage, n = suffix:match("^%-(%a+)%.(%d+)$")
        if stage ~= "alpha" and stage ~= "beta" then return end
        rank, build = stage == "alpha" and 0 or 1, n
    end
    if math.max(#major, #minor, #patch, #build) > 6 then return end
    return { tonumber(major), tonumber(minor), tonumber(patch), rank, tonumber(build) }
end

local function newer(a, b)
    for i = 1, 5 do
        if a[i] ~= b[i] then return a[i] > b[i] end
    end
    return false
end

local function notify()
    local db = E.db
    if not db.newerVersion or InCombatLockdown() then return end
    local now = GetServerTime()
    if type(db.updateNotice) == "number" and now - db.updateNotice < 86400 then return end
    db.updateNotice = now
    E.Widgets.Message(addon, E.L.updateAvailable:format(db.newerVersion))
end

local function member(channel)
    if channel == "GUILD" then
        local guild = IsInGuild and IsInGuild()
        return not secret(guild) and guild
    end
    if channel ~= "PARTY" and channel ~= "RAID" then return false end
    if not (LE_PARTY_CATEGORY_HOME and IsInGroup and IsInRaid) then return false end
    local group, raid = IsInGroup(LE_PARTY_CATEGORY_HOME), IsInRaid(LE_PARTY_CATEGORY_HOME)
    return not secret(group) and not secret(raid) and group and channel == (raid and "RAID" or "PARTY")
end

local function send(channel, request)
    if blocked or not E.db.shareVersions or InCombatLockdown() or chat.InChatMessagingLockdown()
        or IsTrialAccount() or IsVeteranTrialAccount() or not member(channel) then return end
    local now = GetServerTime()
    local key = request and "?" .. channel or channel
    if lastSend[key] and now - lastSend[key] < 15 then return end
    lastSend[key] = now
    local ok, result = E.Diagnostics.Call(addon, "updates", "SendAddonMessage", chat.SendAddonMessage,
        prefix, request and "?" .. installed or installed, channel)
    -- Drop transient rejections without retrying. A blocked action stops sends for this session.
    if not ok or secret(result) or result == Enum.SendAddonMessageResult.AddOnMessageLockdown then blocked = true end
end

local function announce()
    for _, channel in ipairs({ "GUILD", "PARTY", "RAID" }) do
        if not member(channel) then
            joined[channel], pending[channel] = nil, nil
        elseif not joined[channel] and not InCombatLockdown() and not chat.InChatMessagingLockdown() then
            joined[channel] = true
            send(channel, true)
        end
    end
end

local function receive(key, text, channel)
    if secret(key) or key ~= prefix or secret(channel) or secret(text) or type(text) ~= "string"
        or chat.InChatMessagingLockdown() or not member(channel) then return end
    local request = text:sub(1, 1) == "?"
    local version = request and text:sub(2) or text
    local peer = parse(version)
    if not peer then return end
    if newer(current, peer) then
        -- Stagger replies. Hearing an equal or newer copy cancels our response.
        if not request or pending[channel] or blocked or InCombatLockdown() then return end
        local token = {}
        pending[channel] = token
        C_Timer.After(0.5 + math.random() * 2, function()
            if pending[channel] ~= token then return end
            pending[channel] = nil
            send(channel, false)
        end)
        return
    end
    pending[channel] = nil
    if not newer(peer, parse(E.db.newerVersion) or current) then return end
    E.db.newerVersion = version
    notify()
    E.Redraw()
end

listener:SetScript("OnEvent", E.Diagnostics.Guard(E, "updates", nil, function(_, event, first, second, channel)
    if event == "CHAT_MSG_ADDON" then
        receive(first, second, channel)
    elseif event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        if not secret(first) and first == addon and not secret(second) and type(second) == "string"
            and second:find("AddonMessage", 1, true) then blocked = true end
    else
        if event == "PLAYER_REGEN_ENABLED" then notify() end
        announce()
    end
end, function()
    blocked, listener.failed = true, true
    listener:UnregisterAllEvents()
end))

function E.SetupUpdates()
    listener:UnregisterAllEvents()
    joined, pending = {}, {}
    installed = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(addon, "Version")
    current = parse(installed)
    E.canShareVersions = not not (current and chat and chat.RegisterAddonMessagePrefix and chat.SendAddonMessage
        and chat.InChatMessagingLockdown and Enum and Enum.RegisterAddonMessagePrefixResult
        and Enum.SendAddonMessageResult and GetServerTime and IsTrialAccount and IsVeteranTrialAccount)
    local db = E.db
    if listener.failed then E.canShareVersions = false return end
    local known = parse(db.newerVersion)
    if db.shareVersions ~= true or not current or not known or not newer(known, current) then
        db.newerVersion, db.updateNotice = nil, nil
    end
    if db.shareVersions ~= true or not E.canShareVersions then return end
    notify()
    E.Listen(listener, "PLAYER_REGEN_ENABLED")
    E.Listen(listener, "ADDON_ACTION_BLOCKED")
    E.Listen(listener, "ADDON_ACTION_FORBIDDEN")
    if not registered then
        local ok, result = pcall(chat.RegisterAddonMessagePrefix, prefix)
        local codes = Enum.RegisterAddonMessagePrefixResult
        registered = ok and not secret(result) and (result == codes.Success or result == codes.DuplicatePrefix)
    end
    if not registered or not E.Listen(listener, "CHAT_MSG_ADDON") then
        E.canShareVersions = false
        return
    end
    E.Listen(listener, "PLAYER_ENTERING_WORLD")
    E.Listen(listener, "PLAYER_GUILD_UPDATE")
    E.Listen(listener, "GROUP_ROSTER_UPDATE")
    announce()
end

function E.ToggleUpdates(enabled)
    local db = E.db
    if InCombatLockdown() or (enabled and not E.canShareVersions) or enabled == (db.shareVersions == true) then return end
    local old, version, notice = db.shareVersions, db.newerVersion, db.updateNotice
    E.undo = function()
        db.shareVersions, db.newerVersion, db.updateNotice = old, version, notice
        E.SetupUpdates()
    end
    db.shareVersions = enabled
    E.SetupUpdates()
    E.Redraw()
end
