local fixture = dofile("tests/social/client.lua")
return function(newClient, eq)
    for _, key in ipairs({ false, true }) do
        local s = newClient()
        local x, g = fixture(s), s.env
        -- WoW forwards xpcall arguments. Plain Lua 5.1 does not.
        local passedToXpcall = false
        g.xpcall = function(fn, handler, ...)
            if fn == g.C_ChatInfo.SendChatMessage then passedToXpcall = true end
            local args, count = { ... }, select("#", ...)
            return xpcall(function() return fn(unpack(args, 1, count)) end, handler)
        end
        local E, S = x.load("buffs")
        s.bindings.R = "EKOSOCIAL_RESPOND"
        local function respond()
            if key then s.key("R") else s.clickButton(g.EkoSocialPrompt.send) end
        end

        x.groups[1]["Player-3"] = true
        x.canSend = false
        x.buff()
        eq(S.pending, nil)
        x.canSend = true
        for _, restriction in ipairs({ false, "secret", "missing" }) do
            x.buff()
            eq(S.pending ~= nil, true)
            local api = g.C_SocialRestrictions
            if restriction == "missing" then g.C_SocialRestrictions = nil
            elseif restriction == "secret" then x.secret, x.canSend = "unknown", "unknown"
            else x.canSend = false end
            respond()
            eq(S.pending, nil)
            eq(g.EkoSocialPrompt:IsVisible(), false)
            eq(next(x.timers), nil)
            eq(#x.messages, 0)
            eq(S.blocked, nil)
            g.C_SocialRestrictions, x.secret, x.canSend = api, nil, true
            x.advance(600)
        end
        eq(#E.Diagnostics.List(), 0)

        x.buff()
        local message = S.pending.message
        local attempts, visible, pending, payload, channel = 0
        g.debugstack = function()
            return "EkoSocial/Prompt.lua:23: in function 'PRIVATE'\nOtherAddon/PRIVATE.lua:42"
        end
        g.C_ChatInfo.SendChatMessage = function(text, kind)
            attempts = attempts + 1
            if attempts > 1 then return end
            visible, pending, payload, channel = g.EkoSocialPrompt:IsVisible(), S.pending, text, kind
            respond() -- nested input must not send the same preview again
            local action = key and "C_ChatInfo.SendChatMessage" or "SendChatMessage(" .. text .. ")"
            s.fire("ADDON_ACTION_BLOCKED", "EkoSocial", action)
            -- The client can return normally despite a synchronous block.
        end
        respond()
        eq(passedToXpcall, false)
        eq(visible, true)
        eq(pending, nil)
        eq(payload, message)
        eq(channel, "EMOTE")
        eq(S.blocked, true)
        eq(S.buffs.active, false)
        eq(g.EkoSocialPrompt:IsVisible(), false)
        eq(next(x.timers), nil)
        E.Refresh()
        x.advance(600)
        x.buff()
        respond()
        eq(S.pending, nil)
        eq(attempts, 1)
        local record = E.Diagnostics.List()[1]
        eq(record.feature, "SendChatMessage")
        eq(record.stack, "EkoSocial/Prompt.lua:23")
        eq(E.Diagnostics.Report(record):find("PRIVATE", 1, true), nil)
        eq(E.Diagnostics.Report(record):find("Aldric", 1, true), nil)
        eq(#s.errors, 0)
    end
end
