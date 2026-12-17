local _, T = ...
local E = EkoSystem
local function secret(value)
    return issecretvalue and issecretvalue(value)
end
T.secret = secret

local function number(value)
    return not secret(value) and type(value) == "number" and value >= 0 and value < math.huge
end
T.number = number

local function id(value)
    return number(value) and value > 0 and value % 1 == 0
end
T.id = id

local function read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b = pcall(fn, ...)
    if ok and not secret(a) and not secret(b) then return a, b end
end
T.read = read

-- Store each speed separately. An unavailable Adventure tree must not turn
-- into a positive or negative Frequent Flier observation.
local function speed()
    if E.context.client ~= "Forever" then return 1, "base" end
    local tree = Constants and Constants.LegacyConsts and Constants.LegacyConsts.LEGACY_TREE_ADVENTURE_ID
    local config = id(tree) and read(C_Traits and C_Traits.GetConfigIDByTreeID, tree)
    local node = id(config) and read(C_Traits.GetNodeInfo, config, 110300)
    if type(node) ~= "table" or not number(node.activeRank) then return 1, "unknown" end
    if node.activeRank > 0 then return 1.2, "fast" end
    return 1, "base"
end

-- Map pins and legacy buttons use temporary slot indices. Only node IDs
-- identify routes in the community data. Cache the index for this map layer.
function T.Map(mapID)
    if not number(mapID) then mapID = read(GetTaxiMapID) end
    local map = { nodes = {}, mapID = mapID }
    if number(mapID) then
        local nodes = read(C_TaxiMap and C_TaxiMap.GetAllTaxiNodes, mapID)
        if type(nodes) == "table" then
            for _, node in ipairs(nodes) do
                if not secret(node) and type(node) == "table" and id(node.slotIndex) then
                    map.nodes[node.slotIndex] = node
                end
            end
        end
        map.width, map.height = read(C_Map and C_Map.GetMapWorldSize, mapID)
    end
    return map
end

local function validState(map, slot, state, legacy)
    local node = map.nodes[slot]
    if node and secret(node.state) then return false end
    if node and Enum.FlightPathState and node.state ~= nil then
        return node.state == Enum.FlightPathState[state] and not secret(node.isMapLayerTransition)
            and not node.isMapLayerTransition
    end
    return read(TaxiNodeGetType, slot) == legacy
end

local function coordinates(map, slot, useMap)
    if not useMap then return read(TaxiNodePosition, slot) end
    local node = map.nodes[slot]
    local pos = node and node.position
    if not secret(pos) and type(pos) == "table" then return read(pos.GetXY, pos) end
end

-- Sum the actual hops in a single coordinate space. Use the classic map's
-- approximate square scale only when no complete world-space route is known.
local function distance(map, slots, useMap)
    local w, h = 23000, 23000
    if useMap then
        w, h = map.width, map.height
        if not number(w) or not number(h) or w == 0 or h == 0 then return end
    end
    local length, x, y = 0
    for _, slot in ipairs(slots) do
        local u, v = coordinates(map, slot, useMap)
        if not number(u) or u > 1 or not number(v) or v > 1 then return end
        if x then
            local dx, dy = (u-x)*w, (v-y)*h
            length = length + math.sqrt(dx*dx+dy*dy)
        end
        x, y = u, v
    end
    if length > 0 then return length end
end

local function recorded(key)
    local times = E.db.flightTimes
    local value = type(times) == "table" and times[key]
    if number(value) and value >= 1 and value < 3600 then return value end
end

local function estimate(map, slots, keys, prefix, faction, rate)
    local times = T.Timings()
    local function known(a, b)
        local routes = times[faction] and times[faction][a]
        local shared = times.Neutral and times.Neutral[a]
        local seconds = (routes and routes[b]) or (shared and shared[b])
        if seconds then return seconds / rate end
    end
    local sum = 0
    for i = 2, #keys do
        local a, b = keys[i-1], keys[i]
        local seconds = recorded(prefix .. a .. "/" .. b) or known(a, b)
        if not seconds then sum = nil break end
        sum = sum + seconds
    end
    if sum then return sum end
    local total = known(keys[1], keys[#keys])
    if total then return total end
    local yards = distance(map, slots, true) or distance(map, slots, false)
    -- Straight segments omit climbs and bends. Allow 15% for detours.
    if yards then return yards * 1.15 / (30.3 * rate) end
end

function T.Route(map, slot)
    if not id(slot) or not validState(map, slot, "Reachable", "REACHABLE") then return end
    local count = read(GetNumRoutes, slot)
    if not id(count) or count > 100 then return end
    local slots, keys, name = {}, {}
    for i = 1, count do
        local a, b = read(TaxiGetNodeSlot, slot, i, true), read(TaxiGetNodeSlot, slot, i, false)
        if not id(a) or not id(b) or a == b or (i > 1 and a ~= slots[i]) then return end
        slots[i], slots[i+1] = a, b
    end
    if slots[#slots] ~= slot or not validState(map, slots[1], "Current", "CURRENT") then return end
    for i, index in ipairs(slots) do
        local node = map.nodes[index]
        name = node and node.name
        if secret(name) or (node and secret(node.nodeID)) then return end
        if type(name) ~= "string" or name == "" then name = read(TaxiNodeName, index) end
        if type(name) ~= "string" or name == "" then return end
        -- Older maps can provide names without IDs. Never treat a button
        -- number as a node ID, even when it happens to match a known route.
        keys[i] = node and id(node.nodeID) and node.nodeID or ("@" .. name)
    end
    local faction = read(UnitFactionGroup, "player")
    if faction ~= "Alliance" and faction ~= "Horde" then faction = "Neutral" end
    local rate, speedKey = speed()
    local prefix = faction .. "/" .. speedKey .. "/"
    local key = prefix .. table.concat(keys, "/")
    local seconds = recorded(key) or estimate(map, slots, keys, prefix, faction, rate)
    if seconds then seconds = math.max(1, math.floor(seconds + 0.5)) end
    return { key = key, slot = slot, name = name, seconds = seconds }
end

function T.Record(route, elapsed)
    if not number(elapsed) or elapsed < 1 or elapsed >= 3600 then return end
    local times = E.db.flightTimes
    if type(times) ~= "table" then
        times = {}
        E.db.flightTimes = times
    end
    if not times[route.key] then
        local count = 0
        for key in pairs(times) do
            count = count + 1
            if count >= 1024 then times[key] = nil break end
        end
    end
    times[route.key] = math.floor(elapsed + 0.5)
end
