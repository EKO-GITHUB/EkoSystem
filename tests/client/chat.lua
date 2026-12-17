return function(s)
    local env = s.env
    env.Enum.RegisterAddonMessagePrefixResult = { Success = 0, DuplicatePrefix = 1, MaxPrefixes = 3 }
    env.Enum.SendAddonMessageResult = { Success = 0, AddOnMessageLockdown = 11 }
    s.now, s.sent = 100000, {}
    env.GetServerTime = function() return s.now end
    env.IsTrialAccount = function() return s.trial end
    env.IsVeteranTrialAccount = function() return s.veteran end
    env.IsInGuild = function() return s.guild end
    env.LE_PARTY_CATEGORY_HOME = 1
    env.IsInGroup = function(category) assert(category == 1) return s.party or s.raid end
    env.IsInRaid = function(category) assert(category == 1) return s.raid end
    env.C_ChatInfo = {
        InChatMessagingLockdown = function() return s.chatLocked end,
        RegisterAddonMessagePrefix = function(key)
            assert(#key <= 16)
            s.prefix = key
            return s.registration or 0
        end,
        SendAddonMessage = function(key, text, channel)
            assert(key == s.prefix)
            s.sent[#s.sent+1] = { key, text, channel }
            return s.sendResult or 0
        end,
    }
end
