local _, M = ...
local E, L = EkoSystem, M.L
local W, read = E.Widgets, M.read

-- Keep all positions normalized until formatting or reading a percentage field.
local function unit(value)
    return M.number(value) and value <= 1
end

function M.point(id, x, y)
    if M.id(id) and unit(x) and unit(y) then return { id = id, x = x, y = y } end
end

local function vector(id, position)
    if M.table(position) then return M.point(id, read(position.GetXY, position)) end
end

function M.zone()
    local id = read(C_Map and C_Map.GetBestMapForUnit, "player")
    if M.id(id) then return id end
end

function M.position(id)
    if M.id(id) then return vector(id, read(C_Map and C_Map.GetPlayerMapPosition, id, "player")) end
end

-- World X points north and world Y points west, both signed and in yards.
-- The edges of a map run along these axes, so two corners place every point.
local function corner(id, n)
    local point = read(CreateVector2D, n, n)
    if not M.table(point) then return end
    local world, pos = read(C_Map and C_Map.GetWorldPosFromMapPos, id, point)
    if not M.number(world) or not M.table(pos) then return end
    local north, west = read(pos.GetXY, pos)
    if type(north) == "number" and type(west) == "number" and math.abs(north) < 40000 and math.abs(west) < 40000 then
        return world, north, west
    end
end

function M.worldRect(id)
    if not M.id(id) then return end
    local world, north, west = corner(id, 0)
    local other, south, east = corner(id, 1)
    if not world or other ~= world or north <= south or west <= east then return end
    return { world = world, north = north, west = west, south = south, east = east }
end

function M.worldPoint(rect, p)
    return rect.north + p.y*(rect.south-rect.north), rect.west + p.x*(rect.east-rect.west)
end

function M.shownMap()
    local map = WorldMapFrame
    if M.secret(map) then return end
    if not map then return M.zone() end
    if not M.available(map) then return end
    local visible = read(map.IsVisible, map)
    if visible == false then return M.zone() end
    if visible ~= true then return end
    local id = read(map.GetMapID, map)
    if M.id(id) then return id end
end

local function text(s)
    if M.secret(s) or type(s) ~= "string" or s:find("[|%c]") then return end
    return s:match("^%s*(%S.-)%s*$")
end
M.cleanName = text

function M.mapName(id)
    if not M.id(id) then return E.L.unavailable end
    local info = read(C_Map and C_Map.GetMapInfo, id)
    return M.table(info) and text(info.name) or "#" .. id
end

function M.pair(p)
    return p and ("%.1f, %.1f"):format(p.x*100, p.y*100) or "—"
end

function M.areaName(id)
    if M.id(id) then return text(read(C_Map and C_Map.GetAreaInfo, id)) end
end

-- The same choice as Blizzard's own zone label, which has no range to color
-- on Forever. Without a color the numbers keep the normal text color.
local function levelColor(low, high)
    local level = read(UnitLevel, "player")
    if not M.id(level) then return end
    if level < low then return (read(GetQuestDifficultyColor, low)) end
    if level > high then return (read(GetQuestDifficultyColor, high-2)) end
    if M.table(QuestDifficultyColors) then return QuestDifficultyColors.difficult end
end

-- Add the level range and fishing skill of a Forever zone to its name. Leave
-- out the levels once the client has its own, since its label shows them.
local function zoneInfo(id, name)
    local zone = M.zones and M.id(id) and M.zones[id]
    if not zone then return name end
    local low, high, start, sure = zone[1], zone[2], zone[3], zone[4]
    if low then
        local from, to = read(C_Map.GetMapLevels, id)
        if not (M.number(from) and M.number(to) and from > 0 and to > 0) then
            local range = low == high and low or low .. "–" .. high
            name = L.zoneLevel:format(name, W.ColorText(range, levelColor(low, high)))
        end
    end
    return start and name .. "\n" .. L.zoneFishing:format(start, sure) or name
end

function M.region(p, terrain)
    if not p then return end
    if terrain then
        local target = M.objectiveAt(p, terrain)
        if target then return target end
    end
    local v = read(CreateVector2D, p.x, p.y)
    if M.table(v) then
        local areas = read(C_MapExplorationInfo and C_MapExplorationInfo.GetExploredAreaIDsAtPosition, p.id, v)
        if M.table(areas) then
            for _, id in ipairs(areas) do
                local area = M.areaName(id)
                if area then return L.explored:format(area) end
            end
        end
    end
    if terrain then
        local name = M.terrainName(p, terrain)
        if name or not M.explore then return name end
    end
    -- A missing area is inconclusive, including on maps without exploration.
    local info = read(C_Map and C_Map.GetMapInfoAtPosition, p.id, p.x, p.y)
    local name = M.table(info) and text(info.name)
    return name and zoneInfo(info.mapID, name) or nil
end

function M.landmark(id, info)
    if not M.table(info) then return end
    local name, p = text(info.name), vector(id, info.position)
    if p and name then
        p.name = name
        return p
    end
end

-- This guide is a snapshot of the displayed map. Never cache client data in
-- SavedVariables unless the player explicitly copies one entry to their pins.
function M.guide(id)
    local list = {}
    if M.id(id) then
        local function add(info)
            local p = M.landmark(id, info)
            if p then list[#list+1] = p end
        end
        for _, fn in pairs({ C_Map and C_Map.GetMapLinksForMap,
            C_EncounterJournal and C_EncounterJournal.GetDungeonEntrancesForMap }) do
            local entries = read(fn, id)
            if M.table(entries) then
                for _, entry in ipairs(entries) do add(entry) end
            end
        end
        local ids = read(C_AreaPoiInfo and C_AreaPoiInfo.GetAreaPOIForMap, id)
        if M.table(ids) then
            for _, poi in ipairs(ids) do
                if M.id(poi) then add(read(C_AreaPoiInfo.GetAreaPOIInfo, id, poi)) end
            end
        end
        table.sort(list, function(a, b) return a.name < b.name end)
    end
    return list
end

-- Commands allow a trailing name. The editor has a separate name field.
function M.splitPair(pair)
    if M.secret(pair) or type(pair) ~= "string" then return end
    pair = pair:match("^%s*(.-)%s*$")
    if pair:match("^%S*,,") then return end
    -- Prefer two space-separated numbers, so 42,5 61,2 stays decimal.
    pair = pair .. " "
    local x, y, name = pair:match("^(%d+[.,]?%d*),?%s+(%d+[.,]?%d*)%s+(.-)%s*$")
    if not x then x, y, name = pair:match("^(%d+%.?%d*),(%d+%.?%d*)%s+(.-)%s*$") end
    return x, y, name
end

local function percent(s)
    if M.secret(s) or type(s) ~= "string" then return end
    local number = s:match("^%s*(%d+[.,]?%d*)%s*$")
    local value = number and tonumber((number:gsub(",", ".")))
    if value then return value/100 end
end

function M.parse(id, x, y)
    return M.point(id, percent(x), percent(y))
end

function M.pinName(s)
    s = text(s)
    if not s then return end
    local _, characters = s:gsub("[^\128-\191]", "")
    if characters >= 1 and characters <= 48 then return s end
end

-- Account-wide, copy on edit. The core retains the previous array for Undo.
function M.places()
    local pins = E.Profiles.get(E.db, E.context, M.name, "account", "places")
    local list = {}
    if M.table(pins) then
        for _, p in ipairs(pins) do
            if M.table(p) and M.id(p.id) and unit(p.x) and unit(p.y) and M.pinName(p.name) then
                list[#list+1] = p
            end
        end
    end
    return list
end

function M.change(previous, point, name)
    if not M.editable() or not M.pins then return end
    local pins, replacement = M.places()
    if point then
        replacement = M.point(point.id, point.x, point.y)
        if not replacement then return end
        replacement.name = M.pinName(name)
        if not replacement.name then return end
    end
    if previous then
        local index
        for i, p in ipairs(pins) do if p == previous then index = i break end end
        if not index then return end
        if replacement then pins[index] = replacement else table.remove(pins, index) end
    elseif replacement then
        table.insert(pins, 1, replacement)
    else
        return
    end
    E.Edit(M, "account", "places", pins)
    return true
end
