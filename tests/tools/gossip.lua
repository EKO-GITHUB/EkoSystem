-- Native gossip can close, enter a follow-up page or wait for the server
-- inside a selection. Keep the interaction and visible frame independent.
return function(s)
    local g = s.env
    local npc = {
        guid = "Creature-0-0-0-0-1289-1", options = {}, requests = {}, shift = false,
        active = 0, available = 0, force = false, instance = false, popup = false,
    }
    local guid = g.UnitGUID
    g.UnitGUID = function(unit)
        if unit == "npc" then return npc.guid end
        return guid(unit)
    end
    s.combat = false
    g.GossipFrame = g.CreateFrame("Frame", nil, g.UIParent)
    g.GossipFrame:Hide()
    g.Enum.PlayerInteractionType.Gossip = 3
    g.Enum.GossipOptionStatus = { Available = 0, Unavailable = 1, Locked = 2, AlreadyComplete = 3 }
    g.Enum.GossipOptionRecFlags = { QuestLabelPrepend = 1, HideOptionIDFromClient = 2, PlayMovieLabelPrepend = 4 }
    g.Enum.AddOnRestrictionType = { Combat = 0, Encounter = 1, ChallengeMode = 2, PvPMatch = 3, Map = 4 }
    g.C_RestrictedActions = { IsAddOnRestrictionActive = function(kind) return npc.restricted == kind end }
    g.IsInInstance = function() return npc.instance, "none" end
    g.issecretvalue = function(value) return npc.secret ~= nil and value == npc.secret end
    g.issecrettable = function(value) return value == npc.hiddenTable end
    g.StaticPopup_IsAnyDialogShown = function() return npc.popup end
    g.IsShiftKeyDown = function() return npc.shift end
    local interaction = g.C_PlayerInteractionManager.IsInteractingWithNpcOfType
    g.C_PlayerInteractionManager.IsInteractingWithNpcOfType = function(kind)
        if kind == 3 then return npc.live end
        return interaction(kind)
    end
    g.C_Timer.NewTimer = function(seconds, fn)
        assert(seconds == 0)
        local timer = {}
        function timer:Cancel() self.cancelled = true end
        g.C_Timer.After(0, function() if not timer.cancelled then fn() end end)
        return timer
    end
    g.C_GossipInfo = {
        GetOptions = function() return npc.options end,
        GetNumActiveQuests = function() return npc.active end,
        GetNumAvailableQuests = function() return npc.available end,
        ForceGossip = function() return npc.force end,
        SelectOption = function(id) npc.manual = id end,
        SelectOptionByIndex = function(index, ...)
            assert(select("#", ...) == 0)
            table.insert(npc.requests, index)
            if npc.onSelect then npc.onSelect() end
        end,
    }

    function npc.option(icon, index)
        return { name = "…", icon = icon or 132060, status = 0, flags = 0, rewards = {},
            orderIndex = index or 0, selectOptionWhenOnlyOption = false }
    end
    function npc.open(option)
        npc.options = { option or npc.option() }
        npc.live = true
        g.GossipFrame:Show()
        s.fire("GOSSIP_SHOW")
    end
    function npc.close(continuing)
        npc.live = false
        g.GossipFrame:Hide()
        s.fire("GOSSIP_CLOSED", continuing or false)
    end
    function npc.load(enable)
        local E = s.load(true)
        local T = s.loadAddon("EkoTools")
        s.fire("PLAYER_LOGIN")
        if enable then E.Edit(T, "account", "npcServices", true) end
        return E, T
    end
    return npc
end
