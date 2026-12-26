local _, M = ...
local E, L = EkoSystem, M.L
local W = E.Widgets

M.options = {
    { key = "scale", section = L.world, symbol = "EkoMaps", label = L.scale, default = 100,
        slider = M.Window.range, help = L.windowHint },
    { key = "opacity", label = L.opacity, default = 100,
        slider = { min = 40, max = 100, step = 5, suffix = "%" }, help = L.style },
    { key = "fade", label = L.fade, default = false, help = L.style },
    { key = "coords", label = L.coords, default = false, help = L.coordHint },
    { key = "explore", label = L.explore, default = false, help = M.zones and L.zoneHint or L.exploreHint,
        keywords = M.zones and L.zoneLevel .. " " .. L.zoneFishing },
    { key = "terrain", label = L.terrain, default = false, help = L.terrainHint },
    { key = "minimap", section = L.navigation, symbol = "compass", label = L.minimap, default = false },
    { key = "pins", label = L.pins, default = false, help = L.hint, keywords = L.search .. " " .. L.edit },
    { key = "navigation", label = L.navigation, default = false, help = L.usage,
        keywords = L.nearest .. " " .. L.place .. " " .. L.wayHelp .. " /waypoint /tomtom /tway /tomtomway" },
}
M.pageLabel = L.maps
M.subpage = {
    pageLabel = L.icons, guidance = L.travelHint,
    options = {
        { key = "flight", section = L.travel, symbol = "compass", rowSymbol = "flight", label = L.flight, default = false },
        { key = "portal", rowSymbol = "portal", label = L.portal, default = false },
        { key = "boat", rowSymbol = "boat", label = L.boat, default = false },
        { key = "crossing", rowSymbol = "crossing", label = L.crossing, default = false },
    },
}
if M.dungeons then
    table.insert(M.subpage.options, { key = "dungeon", rowSymbol = "dungeon", label = L.dungeon, default = false,
        help = L.dungeonHint, keywords = L.worldIcons })
end
if M.books then
    local book = { key = "book", section = L.collectibles, symbol = "review",
        rowSymbol = "book", label = L.book, default = false, help = L.bookHint, keywords = L.worldIcons .. " Library Books" }
    table.insert(M.subpage.options, book)
    table.insert(M.subpage.options, { key = "hideCollected", parent = book, rowSymbol = "book",
        label = L.hideCollected, default = true, help = L.hideCollectedHint, keywords = L.book })
end
table.insert(M.subpage.options, { key = "minimapIcons", section = L.display, symbol = "EkoMaps", rowSymbol = "eye",
    label = L.minimapIcons, default = true, help = L.minimapIconsHint, keywords = L.worldIcons })
local iconRange = { min = 75, max = 200, step = 5, suffix = "%" }
table.insert(M.subpage.options, { key = "iconSize", rowSymbol = "sliders", label = L.iconSize, default = 100,
    slider = iconRange, help = L.iconSizeHint, keywords = L.worldIcons })
if M.services then
    -- The first group is the original page. Retail keeps just that page.
    local function page(label, symbol, sections)
        local options = {}
        for _, section in ipairs(sections) do
            for i, key in ipairs(section.keys) do
                options[#options+1] = { key = key, rowSymbol = key, label = L[key], default = false,
                    section = i == 1 and section.label or nil, symbol = section.symbol,
                    help = key == "classtrainer" and L.classHint or L.servicesHint, keywords = L.worldIcons }
                if key == "professiontrainer" then
                    local parent = options[#options]
                    options[#options+1] = { key = "knownProfessions", parent = parent, rowSymbol = key,
                        label = L.knownProfessions, default = true, help = L.knownProfessionsHint, keywords = L[key] }
                end
            end
        end
        return { pageLabel = L.icons, groupLabel = label, groupSymbol = symbol, guidance = L.servicesHint, options = options }
    end
    M.subpage.groupLabel, M.subpage.groupSymbol = L.travel, "compass"
    M.subpage.groups = {
        M.subpage,
        page(L.servicesGroup, "innkeeper", {
            { label = L.servicesGroup, symbol = "innkeeper", keys = { "innkeeper", "mailbox", "banker", "auctioneer", "repair",
                "stable", "battlemaster", "spirithealer", "meetingstone" } },
        }),
        page(L.trainers, "classtrainer", {
            { label = L.trainers, symbol = "classtrainer", keys = { "classtrainer", "professiontrainer", "weaponmaster" } },
            { label = L.crafting, symbol = "station", keys = { "station" } },
        }),
        page(L.vendors, "EkoMerchants", {
            { label = L.vendors, symbol = "EkoMerchants", keys = { "reagents", "food", "ammo", "tradegoods", "supplies" } },
        }),
    }
    M.serviceKinds = {}
    for i = 2, #M.subpage.groups do
        for _, option in ipairs(M.subpage.groups[i].options) do
            if not option.parent then table.insert(M.serviceKinds, option.key) end
        end
    end
end
M.guidance = L.hint
M.deferDisable = true

-- Folder names of other map addons, with the name to show if it differs.
local others = { { "Leatrix_Maps", "Leatrix Maps" }, "Mapster", "OpenMap", "MapUtils", "BlizzMove", "Carbonite",
    { "HighFidelityWorldMap", "High Fidelity World Map" }, "BetterMaps", "MapWise", "Wowdee", "FrameUnlocker",
    "DeModal", "Offhand", { "WaypointTracker", "Waypoint Tracker" },
    { "EllesmereUIForeverEssentials", "EllesmereUI Forever Essentials" }, "TomTom", "HandyNotes", "Questie" }
if M.dungeons then table.insert(others, { "ForeverDungeonJournal", "DungeonJournal" }) end
if M.books then table.insert(others, "Library Books") end

function M:Hint()
    if next(M.blocked) or M.minimap and not M.available(Minimap) or M.world and not M.available(WorldMapFrame) then
        return E.L.unavailable
    end
    -- With every feature off, nothing of ours can overlap.
    local names = (M.worldEnabled or M.minimap) and E.Competing(others) or {}
    if #names > 0 then return L.conflict:format(E.NameList(names)), true end
    return L.hint
end

local function coordinates()
    if not M.minimap or not M.available(Minimap) then
        M.minimapStyle(false)
        if M.mini then M.mini:Hide() end
        return
    end
    if not M.mini then
        local f = CreateFrame("Frame", nil, Minimap)
        f:EnableMouse(false)
        f:SetPoint("TOP", Minimap, "BOTTOM", 0, -4)
        W.Fill(f, W.ink)
        W.Glyph(f, 6, 4, 16, "EkoMaps")
        f.label = W.Label(f, 26, 0, 1, 24, W.font.small, W.white, "CENTER")
        f.label:SetWordWrap(false)
        M.mini = f
    end
    local p = M.position(M.zone())
    M.minimapStyle(p ~= nil)
    M.mini:SetShown(p ~= nil)
    if p then
        local label = M.mini.label
        label:SetText(M.pair(p))
        local width = math.ceil(label:GetUnboundedStringWidth())+2
        label:SetSize(width, 24)
        M.mini:SetSize(width+34, 24)
    end
end

local events = CreateFrame("Frame")
M.events = events
local elapsed = 0
local tick = E.Diagnostics.Guard(M, "position", "OnUpdate", function(_, dt)
    elapsed = elapsed + dt
    if elapsed < 0.2 then return end
    elapsed = 0
    coordinates()
    M.updateRoute()
end)

local function travel()
    coordinates()
    M.updateRoute()
    local live = M.drawable() and (M.destination or M.minimap and M.available(Minimap))
        and (M.moving or M.read(UnitOnTaxi, "player"))
    events:SetScript("OnUpdate", live and tick or nil)
end

function M.refresh()
    M.starting = nil -- A failed combat handler can leave it set.
    -- Keep the open picker available between switching the last layer off
    -- and selecting another one. Dismissal restores the native map.
    M.world = M.worldEnabled or (M.view ~= nil and M.view.travelButton.menu:IsVisible())
    M.active = M.world or M.minimap
    events:UnregisterAllEvents()
    -- Combat can delay the last native changes even after the features are off.
    if M.active or M.locked() then E.Listen(events, "PLAYER_REGEN_ENABLED") end
    if M.active then
        for _, name in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_ENTERING_WORLD",
            "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED", "PLAYER_MAP_CHANGED", "ZONE_CHANGED_NEW_AREA" }) do
            E.Listen(events, name)
        end
        if M.world then E.Listen(events, "MAP_EXPLORATION_UPDATED") end
        if M.travel and M.travel.flight then E.Listen(events, "TAXI_NODE_STATUS_CHANGED") end
        if M.travel and (M.travel.portal or M.travel.boat) then
            local _, pois = M.travelData()
            if next(pois) then E.Listen(events, "AREA_POIS_UPDATED") end
        end
        if M.world and not M.view then E.Listen(events, "ADDON_LOADED") end
        if M.pins or M.navigation then E.Listen(events, "GLOBAL_MOUSE_DOWN") end
        if M.minimap or M.destination or M.fade then
            for _, name in ipairs({ "PLAYER_STARTED_MOVING", "PLAYER_STOPPED_MOVING", "PLAYER_CONTROL_GAINED",
                "PLAYER_CONTROL_LOST", "PLAYER_MOUNT_DISPLAY_CHANGED" }) do E.Listen(events, name) end
        end
        if M.world then E.Listen(events, "INPUT_DEVICE_INTERFACE_TRANSITION") end
        E.Listen(events, "ADDON_ACTION_BLOCKED")
        E.Listen(events, "ADDON_ACTION_FORBIDDEN")
    end
    M.moving = M.active and M.read(IsPlayerMoving) == true
    M.worldChanged()
    M.bookEvents()
    if M.navigation then E.Listen(events, "ADDON_LOADED")
    elseif M.view then events:UnregisterEvent("ADDON_LOADED") end
    M.refreshPanel()
    M.link = nil -- Give a refused projection another try.
    travel()
end

events:SetScript("OnEvent", E.Diagnostics.Guard(M, "events", nil, function(_, event, first, action)
    if event == "ADDON_LOADED" and M.navigation then
        M.updateCommands()
        if M.view then return end
    end
    if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        if M.secret(first) or first ~= M.name or M.secret(action) or type(action) ~= "string" then return end
        if action:find("SetMapID", 1, true) then M.block("MapID") end
        if action:find("SetTextColor", 1, true) then M.block("Skin") end
        if action:find("CreateTexture", 1, true) or action:find("SetAlpha", 1, true) then
            M.block("Skin")
            M.stopTerrain()
        end
        for _, key in ipairs({ "Scale", "Alpha", "Point" }) do
            if action:find("Set" .. key, 1, true) then M.block(key) end
        end
    elseif event == "TAXI_NODE_STATUS_CHANGED" or event == "AREA_POIS_UPDATED" then
        M.refreshTravel()
        M.refreshIcons()
    elseif event == "BAG_UPDATE_DELAYED" or event == "PLAYERBANKSLOTS_CHANGED" or event == "BANKFRAME_OPENED" then
        M.checkBookCounts()
    elseif event == "SKILL_LINES_CHANGED" then
        M.checkProfessions()
    elseif event == "QUEST_TURNED_IN" or event == "GET_ITEM_INFO_RECEIVED" then
        M.bookUpdate(event, first, action)
    elseif event == "MAP_EXPLORATION_UPDATED" or event == "CRITERIA_UPDATE" then
        local view = M.view
        if view and view.visible and (M.terrain or view.eye:IsVisible()) then
            M.updateTerrain()
        end
    elseif event == "GLOBAL_MOUSE_DOWN" then
        M.pick(first)
    elseif event == "PLAYER_REGEN_DISABLED" then
        -- Close every editor. The map stays drawn and a drag is discarded.
        if M.panel then M.panel:Hide() end
        if M.view then M.view.travelButton.menu:Hide() end
        M.starting = true
        M.worldChanged()
        M.starting = nil
    elseif event == "PLAYER_STARTED_MOVING" or event == "PLAYER_STOPPED_MOVING" then
        M.moving = event == "PLAYER_STARTED_MOVING"
        M.style()
        travel()
    elseif event ~= "ADDON_LOADED" or M.available(WorldMapFrame) then
        M.refresh()
        -- The minimap can hold an earlier drawing from before the
        -- professions arrived at login.
        if event == "PLAYER_ENTERING_WORLD" then M.checkProfessions() end
    end
end))

local function percent(value, low, high)
    return M.number(value) and value >= low and value <= high and value or 100
end

function M:Apply(settings)
    local range = M.Window.range
    M.scale, M.opacity = percent(settings.scale, range.min, range.max), percent(settings.opacity, 40, 100)
    M.fade, M.coords, M.explore = settings.fade == true, settings.coords == true, settings.explore == true
    M.pins, M.navigation, M.minimap = settings.pins == true, settings.navigation == true, settings.minimap == true
    M.terrain = settings.terrain == true
    -- The size alone changes nothing, so it never turns the map features on.
    M.iconScale = percent(settings.iconSize, iconRange.min, iconRange.max)/100
    M.travel = nil
    M.hideCollected = settings.hideCollected ~= false
    M.knownProfessions = settings.knownProfessions ~= false
    M.minimapIcons = settings.minimapIcons ~= false
    for i, page in ipairs(E.Pages(M)) do
        for _, option in ipairs(i > 1 and page.options or {}) do
            -- Symbols start off. The other options filter, place or size them.
            if option.default == false and settings[option.key] == true then
                M.travel = M.travel or {}
                M.travel[option.key] = true
            end
        end
    end
    M.worldEnabled = M.scale ~= 100 or M.opacity ~= 100 or M.fade or M.coords or M.explore or M.terrain or M.pins or M.navigation
        or M.travel ~= nil
    if not M.navigation then
        M.destination, M.destinationLabel = nil, nil
        M.endSample()
    end
    M.updateCommands()
    M.refresh()
    M.refreshIcons()
end

-- After a failure in combat, Disable restores the native frames at the end of
-- combat. Remove our own drawings now, because nothing updates them anymore.
function M:Suspend()
    events:SetScript("OnUpdate", nil)
    if M.mini then M.mini:Hide() end
    M.updateRoute()
    M.refreshIcons()
    M.clearMap()
    if M.view and M.view.skin then M.freezeStyle(M.view) end
end

function M:Disable()
    if M.view then M.view.travelButton.menu:Hide() end
    self:Apply({})
end

E.Register(M)
