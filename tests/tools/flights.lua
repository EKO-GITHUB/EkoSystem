-- Keep map data, timers and the actual taxi flag independent. Native event
-- order can vary and selecting a destination need not start a flight.
return function(s)
    local g, clock = s.env, 100
    local callbacks = {}
    local F = { faction = "Alliance", rank = 0, requests = 0, riding = false, stops = { 1, 2 }, mapID = 12 }
    g.GetTime = function() return clock end
    g.C_Timer.NewTimer = function(seconds, fn)
        local timer = { due = clock+seconds, fire = fn }
        function timer:Cancel() callbacks[self] = nil end
        callbacks[timer] = true
        return timer
    end
    function F.idle() return next(callbacks) == nil end
    function F.advance(seconds)
        clock = clock+seconds
        local due = {}
        for timer in pairs(callbacks) do
            if timer.due <= clock then due[#due+1] = timer end
        end
        for _, timer in ipairs(due) do
            if callbacks[timer] then
                timer:Cancel()
                timer.fire()
            end
        end
        local eventFrame = F.tools.events
        if eventFrame.handlers.OnUpdate then eventFrame.handlers.OnUpdate(eventFrame, seconds) end
    end
    g.Constants.LegacyConsts = { LEGACY_TREE_ADVENTURE_ID = 1188 }
    g.C_Traits.GetConfigIDByTreeID = function(tree) assert(tree == 1188) return 7 end
    g.C_Traits.GetNodeInfo = function(config, id)
        assert(config == 7 and id == 110300)
        return { activeRank = F.rank }
    end
    g.UnitFactionGroup = function(unit) assert(unit == "player") return F.faction, "Localized" end
    g.UnitOnTaxi = function(unit) assert(unit == "player") return F.riding end
    g.TakeTaxiNode = function(slot)
        F.requests, F.request = F.requests+1, slot
        if F.syncClose then F.close() end
    end
    g.TaxiRequestEarlyLanding = function() F.landing = true end
    g.Enum.FlightPathState = { Current = 0, Reachable = 1, Unreachable = 2 }
    local function node(index, id, name, x, y, state)
        return { slotIndex = index, nodeID = id, name = name, state = state,
            position = { GetXY = function() return x, y end } }
    end
    F.nodes = {
        node(1, 2, "West", 0.1, 0.1, 0),
        node(2, 6, "East", 0.4, 0.5, 1),
        node(3, 38005, "South", 0.4, 0.1, 1),
        node(4, 38006, "Far", 0.1, 0.2, 2),
    }
    g.GetTaxiMapID = function() return F.mapID end
    g.C_TaxiMap = { GetAllTaxiNodes = function(mapID) assert(mapID == F.mapID) return F.nodes end }
    g.C_Map = { GetMapWorldSize = function(mapID) assert(mapID == F.mapID) return 3031, 3031 end }
    g.GetNumRoutes = function() return #F.stops-1 end
    g.TaxiGetNodeSlot = function(_, hop, start) return F.stops[hop+(start and 0 or 1)] end
    g.TaxiNodeName = function(slot) return F.nodes[slot].name end
    g.TaxiNodeGetType = function(slot)
        return ({ [0] = "CURRENT", "REACHABLE", "UNREACHABLE" })[F.nodes[slot].state]
    end
    g.TaxiNodePosition = function(slot) return F.nodes[slot].position:GetXY() end
    g.TaxiFrame = g.CreateFrame("Frame", nil, g.UIParent)
    g.TaxiFrame:Hide()
    local buttons = {}
    for i = 1, 4 do
        buttons[i] = g.CreateFrame("Button", "TaxiButton"..i, g.TaxiFrame)
        buttons[i].id = i
    end
    function F.open(modern)
        s.fire("TAXIMAP_OPENED")
        F.modern = modern
        if modern then
            if not g.FlightMapFrame then
                g.FlightMapFrame = g.CreateFrame("Frame", nil, g.UIParent)
                function g.FlightMapFrame:GetMapID() return F.mapID end
                F.pin = g.CreateFrame("Frame", nil, g.FlightMapFrame)
                F.pin.owner = {}
            end
            g.FlightMapFrame:Show()
        else
            g.TaxiFrame:Show()
        end
    end
    function F.close()
        g.GameTooltip:Hide()
        if F.modern then g.FlightMapFrame:Hide() else g.TaxiFrame:Hide() end
        s.fire("TAXIMAP_CLOSED")
    end
    function F.hover(slot, owner)
        if F.modern then
            F.pin.taxiNodeData = F.nodes[slot]
            F.pin.owner.slotIndexToPin = { [slot] = F.pin }
        end
        local tip = g.GameTooltip
        tip:Hide()
        tip:ClearLines()
        tip:SetOwner(owner or (F.modern and F.pin or buttons[slot]))
        tip:AddLine("Native fare")
        tip:Show()
        return tip.hint
    end
    function F.load()
        local E = s.load(true)
        F.tools = s.loadAddon("EkoTools")
        s.fire("PLAYER_LOGIN")
        return E, F.tools
    end
    function F.enable()
        local E, T = F.load()
        E.Edit(T, "account", "flightPaths", true)
        return E, T
    end
    function F.fly(modern)
        F.open(modern)
        F.hover(2)
        g.TakeTaxiNode(2)
        F.close()
        F.riding = true
        s.fire("PLAYER_CONTROL_LOST")
    end
    function F.land()
        F.riding = false
        s.fire("PLAYER_CONTROL_GAINED")
    end
    return F
end
