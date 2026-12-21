return function(s)
    local g = s.env
    local x = { messages = {}, emotes = {}, units = { player = "Player-1", NPC = "Player-2" },
        groups = { {}, {} }, offers = {}, items = {}, timers = {}, caster = "Player-2",
        canSend = true, dead = false, friendly = true, visible = true, level = 20, inviter = "Aldric" }
    s.chatLocked, s.combat = false, false
    g.issecretvalue = function(value) return x.secret ~= nil and x.secret == value end
    g.issecrettable = function(t) return x.hidden == t end
    g.GetTime = function() return s.now end
    g.C_Timer.NewTimer = function(seconds, fn)
        local timer = { due = s.now+seconds, fn = fn }
        x.timers[timer] = true
        function timer:Cancel() x.timers[self] = nil end
        return timer
    end
    function x.advance(seconds)
        s.now = s.now+seconds
        for timer in pairs(x.timers) do
            if timer.due <= s.now then timer:Cancel() timer.fn() end
        end
    end
    g.UnitGUID = function(unit) return x.units[unit] end
    g.UnitNameFromGUID = function(guid)
        if guid == "Player-1" then return "Iris" end
        if guid == "Player-2" then return "Aldric", "Dawn" end
        if guid == "Player-3" then return "Thalion" end
    end
    g.UnitName = function(unit) return g.UnitNameFromGUID(x.units[unit]) end
    g.UnitIsDeadOrGhost = function() return x.dead end
    g.UnitLevel = function() return x.level end
    g.UnitIsFriend = function() return x.friendly end
    g.UnitIsVisible = function() return x.visible end
    g.CheckInteractDistance = function(_, index) assert(index == 4) return not x.far end
    g.LE_PARTY_CATEGORY_INSTANCE = 2
    g.IsInGroup = function(group) return next(x.groups[group]) ~= nil end
    g.C_PartyInfo = { IsGUIDInGroup = function(id, group) return x.groups[group][id] == true end }
    g.C_PlayerInfo = { GUIDIsPlayer = function(id) return id:find("^Player%-") ~= nil end }
    g.C_SocialRestrictions = { CanSendChat = function() return x.canSend end }
    g.C_ChatInfo.PerformEmote = function(token, recipient)
        table.insert(x.emotes, { token, recipient })
    end
    g.C_ChatInfo.SendChatMessage = function(text, kind)
        assert(kind == "EMOTE")
        table.insert(x.messages, text)
    end
    g.C_UnitAuras = { GetAuraCasterGUID = function(unit, id)
        assert(unit == "player" and id == 91)
        return x.caster
    end }
    g.AcceptResurrect = function() x.accepts = (x.accepts or 0)+1 end
    g.DeclineResurrect = function() x.declined = true end
    g.ResurrectGetOfferer = function() return x.inviter end
    g.ResurrectHasSickness = function() return x.sickness == true end
    g.GetPlayerTradeMoney = function() return x.payment or 0 end
    g.GetTargetTradeMoney = function() return x.money or 0 end
    g.GetTradePlayerItemInfo = function(slot) return x.offers[slot] end
    g.GetTradeTargetItemInfo = function(slot) return x.items[slot] end
    g.ERR_TRADE_COMPLETE = "Completed"
    function x.load(key)
        local E = s.load(true)
        local S = s.loadAddon("EkoSocial")
        s.fire("PLAYER_LOGIN")
        if key then E.Edit(S, "account", key, true) end
        return E, S
    end
    function x.buff(spell)
        local aura = { isHelpful = true, spellId = spell or 20217, auraInstanceID = 91, name = "Blessing of Kings" }
        s.fire("UNIT_AURA", "player", { addedAuras = { aura } })
    end
    return x
end
