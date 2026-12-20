local _, S = ...
local E, L, W = EkoSystem, S.L, EkoSystem.Widgets
local panel, timer, last
local recent = {}

function S.dismiss()
    if timer then timer:Cancel() timer = nil end
    S.pending = nil
    if panel and panel:IsShown() then panel:Hide() end
end

local function respond()
    local offer = S.pending
    if not offer or not panel:IsVisible() then return end
    S.dismiss()
    if not offer.source.active or S.blocked or not S.ready() or S.read(UnitIsDeadOrGhost, "player") ~= false
        or GetTime() >= offer.expires or not S.outside(offer.person) then return end
    if panel.preview:IsTruncated() or (offer.validate and not offer.validate()) then return end
    -- Only a button click or an assigned key reaches this point. The API
    -- returns no delivery receipt. Never retry or fall back to another channel.
    if not E.Diagnostics.Call(S.name, "emote", "SendChatMessage", C_ChatInfo.SendChatMessage,
            offer.message, "EMOTE") then S.stop() end
end

BINDING_NAME_EKOSOCIAL_RESPOND = L.respond
E.Bindings.SocialRespond = E.KeyBinding(respond, S)

local function build()
    panel = W.Panel("EkoSocialPrompt", 456, 158, S.name, S.icon)
    panel:ClearAllPoints()
    panel:SetPoint("TOP", UIParent, "TOP", 0, -100)
    panel.title:SetSize(344, 32)
    panel.preview = W.Label(panel, 16, 48, 424, 62, W.font.body, W.white, "CENTER")
    panel.preview:SetWordWrap(true)
    panel.preview:SetNonSpaceWrap(true)
    panel.send = W.Button(panel, 92, 114, 272, 32, L.respond, respond):SetVariant("primary")
    W.SetFittedText(panel.send.label, L.respond, 264)
    panel.onClose = S.dismiss
end

function S.offer(source, person, title, phrase, validate)
    if S.pending or not person or S.blocked or not source.active or not S.ready()
        or S.read(UnitIsDeadOrGhost, "player") ~= false then return end
    local now, id = GetTime(), person.guid or person.name
    if last and now - last < 15 then return end
    for key, time in pairs(recent) do if now - time >= 600 then recent[key] = nil end end
    if recent[id] then return end
    local message = phrase:format(person.name)
    if #message > 255 then return end
    if not panel then build() end
    W.SetFittedText(panel.title, title, 344)
    panel.preview:SetText("/e " .. message)
    if panel.preview:IsTruncated() then return end
    local offer = { source = source, person = person, message = message, expires = now+8, validate = validate }
    S.pending, recent[id], last = offer, now, now
    timer = C_Timer.NewTimer(8, function() if S.pending == offer then S.dismiss() end end)
    panel:Show()
end
