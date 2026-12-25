return function(s)
    local g = s.env
    local map = g.CreateFrame("Frame", "WorldMapFrame", g.UIParent)
    map:Hide()
    map:SetSize(800, 560)
    map:SetPoint("TOPLEFT", g.UIParent, "TOPLEFT", 20, -64)
    local scroll = g.CreateFrame("Frame", nil, map)
    local canvas = g.CreateFrame("Frame", nil, scroll)
    scroll:SetSize(720, 480)
    canvas:SetSize(1000, 660)
    scroll.Child, map.ScrollContainer = canvas, scroll
    map.id, map.full, map.x, map.y = 12, false, 0.125, 0.25
    function map:GetCanvas() return canvas end
    function map:GetNormalizedCursorPosition() return self.x, self.y end
    function map:GetMapID() return self.id end
    function map:IsMaximized() return self.full end
    function map:OnMapChanged() self.changes = (self.changes or 0)+1 end
    function map:OnCanvasScaleChanged() self.zooms = (self.zooms or 0)+1 end
    map.flightLevel = 2017
    function map:GetPinFrameLevelsManager()
        return { GetFrameLevelStart = function(_, level)
            if level == "PIN_FRAME_LEVEL_FLIGHT_POINT" then return self.flightLevel end
            assert(level == "PIN_FRAME_LEVEL_WAYPOINT_LOCATION")
            return 3200
        end }
    end
    function scroll:IsMouseOver() return true end
    function canvas:IsMouseOver() return not s.outside end
    s.player, s.zone = { [12] = { 0.1, 0.2 }, [23] = { 0.4, 0.6 } }, 23
    s.mouseFocus, s.modified = scroll, false
    g.IsModifierKeyDown = function() return s.modified end
    g.IsPlayerMoving = function() return s.moving == true end
    g.UnitOnTaxi = function() return s.taxi end
    g.CreateVector2D = function(x, y)
        return { GetXY = function() return x, y end }
    end
    local function landmark(name, x, y)
        return { name = name, position = g.CreateVector2D(x, y) }
    end
    local function forbidden() error("Unexpected native tracking change") end
    g.C_Map = {
        GetBestMapForUnit = function(unit) assert(unit == "player") return s.zone end,
        GetPlayerMapPosition = function(id, unit)
            assert(unit == "player")
            local p = s.player[id]
            if p then return g.CreateVector2D(p[1], p[2]) end
        end,
        GetMapWorldSize = function() return 1000, 500 end,
        GetMapInfo = function(id) return { name = "Zone " .. id } end,
        GetMapLinksForMap = function(id) return { landmark("Portal " .. id, 0.25, 0.75) } end,
        -- The displayed map itself, unless a test hovers over another zone.
        GetMapInfoAtPosition = function(id) return { mapID = s.hovered or id, name = "Forest" } end,
        GetMapLevels = function() return 0, 0, 0, 0 end,
        GetAreaInfo = function(area) if area == 81 then return "North" end end,
        SetUserWaypoint = forbidden, ClearUserWaypoint = forbidden,
    }
    g.C_SuperTrack = { SetSuperTrackedUserWaypoint = forbidden }
    g.C_EncounterJournal = { GetDungeonEntrancesForMap = function()
        return { landmark("Dungeon", 0.65, 0.65) }
    end }
    g.C_AreaPoiInfo = {
        GetAreaPOIForMap = function() return { 5, 6 } end,
        GetAreaPOIInfo = function(_, id) if id == 5 then return landmark("Camp", 0.35, 0.54) end end,
    }
    g.C_MapExplorationInfo = { GetExploredAreaIDsAtPosition = function(id, v)
        local x, y = v:GetXY()
        if id == 12 and x == 0.125 and y == 0.25 then return { 81 } end
    end }
    return map, scroll, canvas
end
