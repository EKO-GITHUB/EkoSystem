local _, S = ...
local E, L, W = EkoSystem, S.L, EkoSystem.Widgets
local panel, timer, last
local recent = {}

function S.dismiss()
    if timer then timer:Cancel() timer = nil end
    S.pending = nil
    if panel and panel:IsShown() then panel:Hide() end
end

local function canSend()
    return S.ready() and S.read(UnitIsDeadOrGhost, "player") == false
        and S.read(C_SocialRestrictions and C_SocialRestrictions.CanSendChat) == true
end

local function request(action, fn, ...)
    S.sending = true
    local ok = E.Diagnostics.Call(S.name, "emote", action, fn, ...)
    S.sending = nil
    if not ok and not S.blocked then S.stop() end
end

local function send(offer)
    if not canSend() or GetTime() >= offer.expires or not S.outside(offer.person) then return end
    if panel.preview:IsTruncated() or (offer.validate and not offer.validate()) then return end
    if S.blocked or offer.source.mode ~= "ask" or not panel:IsVisible() then return end
    -- Request the displayed emote directly in the input handler, before
    -- any OnHide scripts run. A normal return does not confirm delivery.
    C_ChatInfo.SendChatMessage(offer.message, "EMOTE")
end

local function respond()
    local offer = S.pending
    if not offer or not panel:IsVisible() then return end
    S.pending = nil -- Consume before any callback can re-enter this handler.
    request("SendChatMessage", send, offer)
    S.dismiss()
end

BINDING_NAME_EKOSOCIAL_RESPOND = L.respond
E.Bindings.SocialRespond = E.KeyBinding(respond, S)

local function build()
    panel = W.Panel("EkoSocialPrompt", 456, 158, S.name, S.icon)
    panel:ClearAllPoints()
    panel:SetPoint("TOP", UIParent, "TOP", 0, -100)
    panel.title:SetSize(344, 32)
    panel.previews = {}
    panel.send = W.Button(panel, 92, 114, 272, 32, L.respond, respond):SetVariant("primary")
    W.SetFittedText(panel.send.label, L.respond, 264)
    panel.onClose = S.dismiss
end

local function preview(name, message)
    local font = name:find("[\128-\255]") and W.font.multilingual or W.font.body
    local label = panel.previews[font]
    if not label then
        label = W.Label(panel, 16, 48, 424, 62, font, W.white, "CENTER")
        label:SetWordWrap(true)
        label:SetNonSpaceWrap(true)
        panel.previews[font] = label
    end
    if panel.preview and panel.preview ~= label then panel.preview:Hide() end
    panel.preview = label
    label:SetText("/e " .. message)
    label:Show()
end

local function perform(token, recipient)
    -- Blizzard's caller and declaration disagree on the return value.
    -- Request one directed emote without changing target or retrying.
    C_ChatInfo.PerformEmote(token, recipient)
end

function S.offer(source, person, title, phrase, validate)
    if S.pending or S.sending or not person or S.blocked or not source.active or not canSend() then return end
    local now, recipient = GetTime(), person.full or person.name
    if not S.text(recipient) then return end
    if last and now - last < 15 then return end
    for key, time in pairs(recent) do if now - time >= 600 then recent[key] = nil end end
    -- Solo resurrection can identify the same person only by name. Keep the
    -- realm on Retail so namesakes from other realms have distinct cooldowns.
    local id = person.guid or recipient
    if recent[id] or recent[recipient] then return end
    if source.mode == "automatic" then
        if not S.outside(person) or (validate and not validate()) then return end
        if S.blocked or source.mode ~= "automatic" or not C_ChatInfo.PerformEmote then return end
        last, recent[id], recent[recipient] = now, now, now
        request("PerformEmote", perform, source == S.levels and "CONGRATULATE" or "THANK", recipient)
        return true
    end
    if source.mode ~= "ask" then return end
    local message = phrase:format(person.name)
    if #message > 255 then return end
    if not panel then build() end
    W.SetFittedText(panel.title, title, 344)
    preview(person.name, message)
    if panel.preview:IsTruncated() then return end
    local offer = { source = source, person = person, message = message, expires = now+8, validate = validate }
    S.pending, last, recent[id], recent[recipient] = offer, now, now, now
    timer = C_Timer.NewTimer(8, function() if S.pending == offer then S.dismiss() end end)
    panel:Show()
    return true
end
