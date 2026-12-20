local _, M = ...
local L, read = M.L, M.read

local function add(list, kind, p)
    if not p then return end
    p.kind = kind
    p.name = L[kind] .. " · " .. p.name
    list[#list+1] = p
end

local function isZone(id)
    if not M.id(id) then return false end
    local info = read(C_Map and C_Map.GetMapInfo, id)
    local zone = Enum and Enum.UIMapType and Enum.UIMapType.Zone
    return M.number(zone) and M.table(info) and M.number(info.mapType) and info.mapType == zone
end

local function links(id, list, pois)
    if not isZone(id) then return end
    local entries = read(C_Map.GetMapLinksForMap, id)
    if not M.table(entries) then return end
    for _, link in ipairs(entries) do
        -- Dungeon stairs and links to other floors are not zone crossings.
        if M.table(link) and M.id(link.areaPoiID) and not pois[link.areaPoiID]
            and M.id(link.linkedUiMapID) and link.linkedUiMapID ~= id and isZone(link.linkedUiMapID) then
            add(list, "crossing", M.landmark(id, link))
        end
    end
end

local function flights(id, list, faction, seen)
    local groups = Enum and Enum.FlightPathFaction
    local nodes = read(C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap, id)
    if not M.table(groups) or not M.table(nodes) then return end
    for _, node in ipairs(nodes) do
        if M.table(node) and M.id(node.nodeID) and not seen[node.nodeID] then
            seen[node.nodeID] = true
            local side = node.faction
            if M.number(side) and (side == groups.Neutral or faction == "Alliance" and side == groups.Alliance
                or faction == "Horde" and side == groups.Horde) then
                add(list, "flight", M.landmark(id, node))
            end
        end
    end
end

local function transports(id, list, pois)
    local ids = read(C_AreaPoiInfo and C_AreaPoiInfo.GetAreaPOIForMap, id)
    if not M.table(ids) then return end
    for _, poi in ipairs(ids) do
        -- Only classify reviewed IDs. Client names and descriptions are localized.
        local kind = M.id(poi) and pois[poi]
        if kind and M.travel[kind] then
            add(list, kind, M.landmark(id, read(C_AreaPoiInfo.GetAreaPOIInfo, id, poi)))
        end
    end
end

-- A snapshot belongs to the displayed map. Zooming or resizing only moves
-- existing markers. Live data takes precedence over the fixed flight nodes.
function M.travelPoints(id)
    if not M.travel or not M.id(id) then return end
    local index, pois = M.travelData()
    local list, seen = {}, {}
    local faction = M.travel.flight and read(UnitFactionGroup, "player")
    if M.travel.flight then flights(id, list, faction, seen) end
    if M.travel.crossing then links(id, list, pois) end
    if (M.travel.portal or M.travel.boat) and next(pois) then transports(id, list, pois) end
    for _, entry in ipairs(index[id] or {}) do
        local kind, x, y, area, side, node = unpack(entry, 1, 6)
        if M.travel[kind] and (not side or side == faction) and not seen[node] then
            local p, name = M.point(id, x, y), M.areaName(area)
            if p and name then
                p.name = name
                add(list, kind, p)
            end
        end
    end
    return list
end
