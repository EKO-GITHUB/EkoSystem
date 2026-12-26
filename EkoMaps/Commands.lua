local _, M = ...
local E, L = EkoSystem, M.L
local function message(text)
    E.Widgets.Message(M.name, text)
end

-- Use the client's localized map tree on demand. An exact match outranks
-- a substring, but never choose between equally good maps by list order.
local function resolve(zone)
    if not C_Map then return end
    local id = tonumber(zone:match("^#(%d+)$"))
    if id then
        if M.id(id) and M.table(M.read(C_Map.GetMapInfo, id)) then return id end
        return
    end
    local query = zone:gsub("%s", "")
    if query == "" or query:find("[#|%c]") then return end
    local best, rank
    local function consider(info)
        if not M.table(info) or not M.id(info.mapID) or M.secret(info.name) or type(info.name) ~= "string" then return end
        local name = info.name:gsub("%s", "")
        if name == "" or not E.Matches(name, query) then return end
        local score = E.Matches(query, name) and 2 or 1
        if not rank or rank < score then
            best, rank = info.mapID, score
        elseif rank == score and best ~= info.mapID then
            best = nil
        end
    end
    local root = M.read(C_Map.GetFallbackWorldMapID) or M.zone()
    if not M.id(root) then return end
    for _ = 1, 16 do
        local info = M.read(C_Map.GetMapInfo, root)
        consider(info)
        if not M.table(info) or not M.id(info.parentMapID) or info.parentMapID == root then break end
        root = info.parentMapID
    end
    local maps = M.read(C_Map.GetMapChildrenInfo, root, nil, true)
    if M.table(maps) then
        for _, info in ipairs(maps) do consider(info) end
    end
    return best
end

local function target(input, native)
    local zone, pair
    if input:match("^%d") then pair = input
    else zone, pair = input:match("^(.-)%s+(%d.*)$") end
    local x, y, name = M.splitPair(pair)
    if not x or name ~= "" and (not M.pinName(name) or native and tonumber(name)) then return end
    local id
    if zone then
        id = resolve(zone)
        if not id then return nil, L.unknownMap end
    elseif native then id = M.shownMap()
    else id = M.zone() end
    local p = M.parse(id, x, y)
    if p then p.name = name ~= "" and name or M.mapName(id) .. "   ·   " .. M.pair(p) end
    return p
end

local function reset(filter)
    if filter == "" or filter == "all" then return M.navigate(nil) end
    local other = filter:match("^not (.+)$")
    local id
    if filter == "away" then id = M.zone()
    else id = resolve(other or filter) end
    if not id then return message(L.unknownMap) end
    if not M.destination then return end
    local elsewhere = other ~= nil or filter == "away"
    if (M.destination.id ~= id) == elsewhere then M.navigate(nil) end
end

-- The words that work on this client.
local function words()
    local list = {}
    for i, target in ipairs(M.targets) do list[i] = target.word end
    return L.nearest .. "   ·   /ekomap nearest " .. table.concat(list, " · ")
end

local aliases = { "way", "waypoint", "tomtom", "tway", "tomtomway", "wayb", "wayback" }
local owned = {}

local function command(alias, input)
    if not E.context or M.failed or M.secret(input) then return end
    if InCombatLockdown() then return message(E.L.locked) end
    input = (input or ""):match("^%s*(.-)%s*$")
    local native = alias == "ekomap"
    if native and input == "" then return M.open() end
    if alias == "tomtom" and input == "" then return M.settings() end
    if alias == "tomtom" then
        local verb, args = input:match("^/?(%S+)%s+(.*)$")
        if verb and (verb:lower() == "way" or verb:lower() == "waypoint") then input = args end
    end
    local action = input:lower():gsub("%s+", " ")
    if action == "help" or action == "" and alias ~= "wayb" and alias ~= "wayback" then
        message(L.usage)
        if not M.navigation then return end
        message(L.wayHelp)
        message(words())
        local names = {}
        for _, name in ipairs(aliases) do
            if owned["EKOMAPS" .. name:upper()] then names[#names+1] = "/" .. name end
        end
        if #names > 0 then message(table.concat(names, " · ")) end
        return message("/ekomap list · /ekomap local · /ekomap arrow clear · /ekomap reset all")
    end
    if not M.navigation then return message(L.navigation .. "   /   " .. E.L.no) end
    if input:find("[|%c]") then return message(L.invalid) end
    if alias == "wayb" or alias == "wayback" then
        local p = M.position(M.zone())
        if not p then return message(E.L.unavailable) end
        p.name = input == "" and L.here or M.pinName(input)
        if not p.name then return message(L.invalid) end
        return M.navigate(p)
    end
    if action == "clear" or action == "arrow clear" or action == "arrow remove" then return M.navigate(nil) end
    if action == "reset" or action:match("^reset ") then return reset(action:sub(7)) end
    if action == "nearest" or action:match("^nearest ") then
        for _, target in ipairs(M.targets) do
            if action == "nearest " .. target.word then
                local reason = M.guideNearest(target)
                return reason and message(reason)
            end
        end
        return message(words())
    end
    if action == "arrow" or action == "list" or action == "local" then
        local p = M.destination
        if not p or action == "local" and M.zone() ~= p.id then return message(L.noWaypoint) end
        return message(M.placeText(p))
    end
    local p, err = target(input, native)
    if not p then return message(err or (native and L.usage or L.wayHelp)) end
    M.navigate(p)
end

local function handler(alias, key)
    local fn
    fn = E.Diagnostics.Guard(M, "navigation", "Slash", function(input)
        if not key or owned[key] == fn then command(alias, input) end
    end)
    return fn
end

SLASH_EKOMAPS1 = "/ekomap"
SlashCmdList.EKOMAPS = handler("ekomap")
M.commands = { { "/ekomap", L.usage } }

-- Before chat's first import, commands live in SlashCmdList. Afterwards
-- dispatch and completion use separate uppercase lookup tables.
function M.updateCommands()
    if not M.navigation and not next(owned) then return end
    local pending = {}
    for key, fn in pairs(SlashCmdList) do
        if type(key) == "string" and owned[key] ~= fn then
            local i = 1
            while true do
                local tag = _G["SLASH_" .. key .. i]
                if M.secret(tag) or type(tag) ~= "string" then break end
                pending[tag:upper()] = true
                i = i+1
            end
        end
    end
    local tomtom = M.read(C_AddOns and C_AddOns.IsAddOnLoaded, "TomTom")
    for _, alias in ipairs(aliases) do
        local key, tag = "EKOMAPS" .. alias:upper(), "/" .. alias:upper()
        local slot = "SLASH_" .. key .. "1"
        local fn = owned[key]
        local cached = hash_SlashCmdList and hash_SlashCmdList[tag]
        local owner = hash_ChatTypeInfoList and hash_ChatTypeInfoList[tag]
        if not M.navigation or tomtom and alias ~= "waypoint" or pending[tag]
            or cached and cached ~= fn or owner and owner ~= key or M.read(IsSecureCmd, tag) then
            if fn then
                if SlashCmdList[key] == fn then SlashCmdList[key] = nil end
                if cached == fn then hash_SlashCmdList[tag] = nil end
                if owner == key then hash_ChatTypeInfoList[tag] = nil end
                if _G[slot] == "/" .. alias then _G[slot] = nil end
                owned[key] = nil
            end
        elseif not fn and not _G[slot] then
            owned[key] = handler(alias, key)
            _G[slot] = "/" .. alias
            SlashCmdList[key] = owned[key]
        end
    end
end
