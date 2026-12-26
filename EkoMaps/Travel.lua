local _, M = ...
local L, read, W = M.L, M.read, EkoSystem.Widgets

-- Start each line of the hover readout with its marker's own symbol.
local function titled(kind, name)
    return W.GlyphText(kind) .. " · " .. name
end

local function add(list, kind, p)
    if not p then return end
    p.kind = kind
    p.name = titled(kind, p.name)
    list[#list+1] = p
end

local function mapType(id)
    if not M.id(id) then return end
    local info = read(C_Map and C_Map.GetMapInfo, id)
    if M.table(info) and M.number(info.mapType) then return info.mapType end
end

M.mapType = mapType

function M.zoneMap(id)
    local types = Enum and Enum.UIMapType
    return M.table(types) and M.number(types.Zone) and mapType(id) == types.Zone
end

local function links(id, list, pois, zone)
    local entries = read(C_Map.GetMapLinksForMap, id)
    if not M.table(entries) then return end
    for _, link in ipairs(entries) do
        -- Dungeon stairs and links to other floors are not zone crossings.
        if M.table(link) and M.id(link.areaPoiID) and not pois[link.areaPoiID]
            and M.id(link.linkedUiMapID) and link.linkedUiMapID ~= id and mapType(link.linkedUiMapID) == zone then
            local p = M.landmark(id, link)
            if p then
                p.targetMap, p.linkPOI = link.linkedUiMapID, link.areaPoiID
                add(list, "crossing", p)
            end
        end
    end
end

-- The client also lists stations most players can never use. Only druids fly
-- from Nighthaven, and on Forever nobody can learn the four PvP towers in the
-- Eastern Plaguelands. See docs/research/map-travel.md.
local forever = WOW_PROJECT_CAMELOT and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT
local function usable(node)
    if node == 62 or node == 63 then
        local _, class = read(UnitClass, "player")
        return class == "DRUID"
    end
    return not forever or node < 84 or node > 87
end

local function flights(id, faction, seen, found)
    local groups = Enum and Enum.FlightPathFaction
    local nodes = read(C_TaxiMap and C_TaxiMap.GetTaxiNodesForMap, id)
    if not M.table(groups) or not M.table(nodes) then return end
    for _, node in ipairs(nodes) do
        if M.table(node) and M.id(node.nodeID) and not seen[node.nodeID] then
            seen[node.nodeID] = true
            local side = node.faction
            if M.number(side) and (side == groups.Neutral or faction == "Alliance" and side == groups.Alliance
                or faction == "Horde" and side == groups.Horde) and usable(node.nodeID) then
                local p = M.landmark(id, node)
                -- Blizzard leaves retired stations on top of working ones. Translated
                -- names keep this prefix. See docs/research/map-travel.md.
                if p and p.name:sub(1, 5) ~= "zzOLD" then found(p) end
            end
        end
    end
end

-- A place from the fixed index, unless the client already reported it.
local function fixed(id, entry, faction, seen)
    local _, x, y, area, side, node = unpack(entry, 1, 6)
    if side and side ~= faction or seen[node] then return end
    local p, name = M.point(id, x, y), M.areaName(area)
    if p and name then
        p.name = name
        return p
    end
end

-- The flight points of the map icons with plain names, for the nearest search.
function M.flightPoints(id)
    local list, seen = {}, {}
    local faction = read(UnitFactionGroup, "player")
    local function found(p) list[#list+1] = p end
    flights(id, faction, seen, found)
    for _, entry in ipairs(M.travelData()[id] or {}) do
        local p = entry[1] == "flight" and fixed(id, entry, faction, seen)
        if p then found(p) end
    end
    return list
end

-- On a continent the piers in one harbor can be only a pixel apart.
-- Center a single marker on the available piers and keep each sailing.
local function boat(list, harbors, harbor, p)
    local marker = harbors[harbor]
    if marker then
        marker.count = marker.count + 1
        marker.x = marker.x + (p.x - marker.x)/marker.count
        marker.y = marker.y + (p.y - marker.y)/marker.count
        marker.name = marker.name .. "\n" .. titled("boat", p.name)
    else
        if harbor then harbors[harbor], p.count = p, 1 end
        add(list, "boat", p)
    end
end

-- Retail POIs sharing Menethil, Stormwind and Boralus respectively.
local shared = { [5874] = 56, [5875] = 56, [5878] = 84, [5879] = 84, [7335] = 84,
    [5880] = 1161, [6140] = 1161 }

local function transportPoint(id, poi, rect)
    local source = rect and rect[1] or id
    local p = M.landmark(source, read(C_AreaPoiInfo.GetAreaPOIInfo, source, poi))
    if not p or not rect then return p end
    local projected = M.point(id, rect[2] + p.x*rect[4], rect[3] + p.y*rect[5])
    if projected then projected.name = p.name end
    return projected
end

local function transports(id, list, pois, docks, harbors)
    local seen = {}
    local function scan(rect)
        local source = rect and rect[1] or id
        local ids = read(C_AreaPoiInfo and C_AreaPoiInfo.GetAreaPOIForMap, source)
        if not M.table(ids) then return end
        for _, poi in ipairs(ids) do
            local kind = M.id(poi) and pois[poi]
            if kind and M.travel[kind] and not seen[poi] and (not rect or kind == "boat") then
                local p = transportPoint(id, poi, rect)
                if p then
                    seen[poi] = true
                    if kind == "boat" then boat(list, harbors, docks and shared[poi], p)
                    else add(list, kind, p) end
                end
            end
        end
    end
    -- Prefer live continent pins. Only consult the reviewed port maps for
    -- boats the current character can see there. Never infer availability.
    scan()
    if M.travel.boat and docks then
        for _, rect in ipairs(docks) do scan(rect) end
    end
end

-- One entrance can lead to several instances. Give each its own line and
-- skip any the client cannot name.
local function dungeons(id, list)
    for _, entry in ipairs(M.dungeons[id] or {}) do
        local names = {}
        for i = 3, #entry do
            local name = M.cleanName(read(GetRealZoneText, entry[i]))
            if name then names[#names+1] = name end
        end
        local p = #names > 0 and M.point(id, entry[1], entry[2])
        if p then
            p.name = table.concat(names, "\n" .. titled("dungeon", ""))
            add(list, "dungeon", p)
        end
    end
end

-- Count the character's bags and personal bank, including when EkoBags
-- is absent. A failed or restricted read cannot establish a missing book.
local function ownership(item)
    local count = read(C_Item and C_Item.GetItemCount, item, true)
    if not M.number(count) or count % 1 ~= 0 then return "unknown" end
    return count > 0 and "collected" or "missing"
end

-- Keep watching uncompleted books even when every location is filtered out.
-- Only a quest flag can distinguish a hand-in from a copy still in the bank.
local function books(id, list)
    for _, entry in ipairs(M.books[id] or {}) do
        local quest, x, y, item = unpack(entry)
        local completed = read(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted, quest)
        local state = "completed"
        if completed ~= true then
            state = ownership(item)
            list.quests = list.quests or {}
            list.quests[quest] = true
            list.owned = list.owned or {}
            list.owned[item] = state
        end
        local p = M.point(id, x, y)
        if p and (not M.hideCollected or state == "missing" or state == "unknown") then
            p.item = item
            p.details = M.pair(p) .. "\n" .. L["bookAt" .. quest]
            if not M.hideCollected then
                if completed == true then p.status, p.symbol = L.bookCompleted, "check"
                elseif completed == false and state == "collected" then p.status, p.symbol = L.bookCollected, "exclamation"
                elseif completed == false and state == "missing" then p.status, p.symbol = L.bookMissing, "cross"
                else p.status = EkoSystem.L.unavailable end
            end
            p.name = p.details
            add(list, "book", p)
        end
    end
end

-- Look up a title once on hover. Opening the continent map should never
-- request every item in the region. Use the actual, unshifted coordinates.
local function title(p, item)
    local name = M.cleanName(read(C_Item and C_Item.GetItemInfo, item))
    if name then
        p.name = titled("book", name .. " · " .. p.details)
        return true
    end
end

function M.bookName(p, list)
    local item = p.item
    p.item = nil
    if not title(p, item) then
        list.pending = list.pending or {}
        list.pending[item] = p
        M.bookEvents()
    end
    return p.name
end

-- The world map and the minimap each hold their own snapshot, which carries
-- its book progress, unnamed titles and the professions that filtered its
-- trainers. They share one set of listeners.
local watched = {}
local bookEvents = { "QUEST_TURNED_IN", "BAG_UPDATE_DELAYED", "PLAYERBANKSLOTS_CHANGED", "BANKFRAME_OPENED" }
function M.bookEvents()
    local quests, pending, professions
    for _, watch in pairs(watched) do
        quests, pending = quests or watch.list.quests, pending or watch.list.pending
        professions = professions or watch.list.professions
    end
    local function listen(event, wanted)
        if wanted then EkoSystem.Listen(M.events, event) else M.events:UnregisterEvent(event) end
    end
    for _, event in ipairs(bookEvents) do listen(event, quests) end
    listen("GET_ITEM_INFO_RECEIVED", pending)
    listen("SKILL_LINES_CHANGED", professions)
end

-- Pass no list to stop. Only an owner whose own books changed is refreshed.
function M.watchBooks(owner, list, refresh, renamed)
    watched[owner] = list and { list = list, refresh = refresh, renamed = renamed } or nil
    M.bookEvents()
end

function M.checkBookCounts()
    for _, watch in pairs(watched) do
        for item, previous in pairs(watch.list.owned or {}) do
            if ownership(item) ~= previous then watch.refresh() break end
        end
    end
end

-- Every skill point sends the same event. Refresh for a new set only.
function M.checkProfessions()
    for _, watch in pairs(watched) do
        local previous = watch.list.professions
        if previous and select(2, M.professions()) ~= previous then watch.refresh() end
    end
end

function M.bookUpdate(event, id, success)
    if not M.id(id) then return end
    for _, watch in pairs(watched) do
        local list = watch.list
        if event == "QUEST_TURNED_IN" then
            if list.quests and list.quests[id] then watch.refresh() end
        elseif list.pending and list.pending[id] then
            local p = list.pending[id]
            list.pending[id] = nil
            if not next(list.pending) then list.pending = nil end
            if not M.secret(success) and success == true and title(p, id) and watch.renamed then watch.renamed() end
        end
    end
    M.bookEvents()
end

-- A snapshot belongs to one map. Zooming, resizing or walking only moves
-- existing markers. Live data takes precedence over the fixed flight nodes.
function M.travelPoints(id)
    if not M.travel or not M.id(id) then return end
    local index, pois, docks = M.travelData()
    local types = Enum and Enum.UIMapType
    local current = M.table(types) and mapType(id)
    local list, seen, harbors = {}, {}, {}
    list.continent = current and M.number(types.Continent) and current == types.Continent
    local faction = M.travel.flight and read(UnitFactionGroup, "player")
    if M.travel.flight then flights(id, faction, seen, function(p) add(list, "flight", p) end) end
    local zone = current and M.number(types.Zone) and current == types.Zone
    if M.travel.crossing and zone then
        links(id, list, pois, current)
    end
    if (M.travel.portal or M.travel.boat) and next(pois) then transports(id, list, pois, docks[id], harbors) end
    for _, entry in ipairs(index[id] or {}) do
        local kind = entry[1]
        local p = M.travel[kind] and fixed(id, entry, faction, seen)
        if p and kind == "boat" then
            local following = M.areaName(entry.following)
            if following then p.name = L.boatStops:format(p.name, following) end
            boat(list, harbors, entry.harbor, p)
        elseif p then
            if kind == "crossing" and zone and entry.targetMap ~= id and mapType(entry.targetMap) == current then
                p.targetMap = entry.targetMap
            end
            add(list, kind, p)
        end
    end
    -- Place entrances and then books last so they can clear nearby markers.
    if M.travel.dungeon and M.dungeons then dungeons(id, list) end
    if M.travel.book then books(id, list) end
    if M.services then M.servicePoints(id, list, add) end
    return list
end
