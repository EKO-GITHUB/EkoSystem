local _, M = ...
local L, read = M.L, M.read

-- Find the closest place of one kind in a straight line across the player's
-- world. Everything is read on a click or command. Nothing is watched or kept.
M.targets = { { key = "flight", word = "flight", label = L.flightMaster } }
if M.services then
    for _, target in ipairs({
        { key = "innkeeper", word = "inn", label = L.oneInnkeeper },
        { key = "repair", word = "repair", label = L.oneRepair },
        { key = "mailbox", word = "mailbox", label = L.oneMailbox },
        { key = "classtrainer", word = "trainer", label = L.oneClassTrainer },
        { key = "professiontrainer", word = "profession", label = L.oneProfessionTrainer },
    }) do M.targets[#M.targets+1] = target end
end

-- Forever's fixed index lists every zone with a flight point. Retail has none,
-- so take the zones below the player's continent from the client's map tree.
local function flightMaps(zone)
    local ids = {}
    if M.services then
        for id in pairs((M.travelData())) do
            if M.zoneMap(id) then ids[#ids+1] = id end
        end
        return ids
    end
    local types = Enum and Enum.UIMapType
    if not M.table(types) or not M.number(types.Zone) or not M.number(types.Continent) then return ids end
    local root = zone
    for _ = 1, 16 do
        local info = read(C_Map.GetMapInfo, root)
        if not M.table(info) or not M.number(info.mapType) then return ids end
        if info.mapType == types.Continent then
            local maps = read(C_Map.GetMapChildrenInfo, root, nil, true)
            for _, child in ipairs(M.table(maps) and maps or {}) do
                if M.table(child) and M.id(child.mapID) and M.number(child.mapType) and child.mapType == types.Zone then
                    ids[#ids+1] = child.mapID
                end
            end
            return ids
        end
        root = info.parentMapID
        if not M.id(root) then return ids end
    end
    return ids
end

local function serviceMaps(kind)
    local ids = {}
    for id in pairs(M.services[kind]) do ids[#ids+1] = id end
    return ids
end

-- The class target means the player's own class, without pet and demon
-- trainers. Riding is not a profession.
local function services(target, id, user)
    local list = {}
    M.eachService(target.key, id, user, function(p, sub, detail)
        if target.key == "classtrainer" and (sub == "x" or sub == "y") then return end
        if target.key == "professiontrainer" then
            if detail == M.riding then return end
            p.name = M.professionName(detail)
        end
        p.name = p.name or target.label
        list[#list+1] = p
    end)
    return list
end

-- Zone maps overlap, so several can hold the same flight point. Move it to
-- the zone the client names at that spot.
local function settle(p, north, west, world)
    local info = read(C_Map.GetMapInfoAtPosition, p.id, p.x, p.y)
    local id = M.table(info) and info.mapID
    if not M.id(id) or id == p.id or not M.zoneMap(id) then return p end
    local rect = M.worldRect(id)
    if not rect or rect.world ~= world then return p end
    local moved = M.point(id, (rect.west-west)/(rect.west-rect.east), (rect.north-north)/(rect.north-rect.south))
    if not moved then return p end
    moved.name = p.name
    return moved
end

-- At sea the player can be on a continent map, which lists every flight point.
local function wide(id)
    local types = Enum and Enum.UIMapType
    local continent = M.table(types) and types.Continent
    local current = M.mapType(id)
    return current and M.number(continent) and current <= continent
end

-- Return the closest place with a plain name, or nil and the reason.
local function nearest(target)
    local zone = M.zone()
    local here, home = M.position(zone), M.worldRect(zone)
    if not here or not home then return nil, L.noPosition end
    local north, west = M.worldPoint(home, here)
    local flight = target.key == "flight"
    local ids = flight and flightMaps(zone) or serviceMaps(target.key)
    local user = not flight and M.serviceUser(target.key)
    -- Start with the current map, then keep a fixed order for equal distances.
    table.sort(ids, function(a, b)
        if (a == zone) ~= (b == zone) then return a == zone end
        return a < b
    end)
    if ids[1] ~= zone and not (flight and wide(zone)) then table.insert(ids, 1, zone) end
    local best, distance, x, y
    for _, id in ipairs(ids) do
        local rect = id == zone and home or M.worldRect(id)
        if rect and rect.world == home.world then
            for _, p in ipairs(flight and M.flightPoints(id) or services(target, id, user)) do
                local px, py = M.worldPoint(rect, p)
                local d = math.sqrt((px-north)^2 + (py-west)^2)
                -- A second map can repeat a flight point with a rounding error.
                if not best or d < distance-0.5 then best, distance, x, y = p, d, px, py end
            end
        end
    end
    if not best then return nil, L.nearestNone end
    if best.id ~= zone then
        if flight then best = settle(best, x, y, home.world) end
        -- Flight point names often include their zone. Two maps can share a name.
        local name = M.mapName(best.id)
        if name ~= M.mapName(zone) and not best.name:find(name, 1, true) then best.name = best.name .. " · " .. name end
    end
    return best
end

-- Start guidance, or return why there is nothing to follow. A failure leaves
-- the active destination and the draft alone.
function M.guideNearest(target)
    local p, reason = nearest(target)
    if p then M.navigate(p) end
    return reason
end
