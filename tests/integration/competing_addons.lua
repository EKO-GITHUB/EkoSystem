-- Each module names the addons that do the same job, only while its own
-- feature is on. The folder names repeat the reviewed list on purpose.
local setupMap = dofile("tests/maps/map.lua")
local setupMinimap = dofile("tests/minimaps/client.lua")
local setupSocial = dofile("tests/social/client.lua")
local tools = {
    { dofile("tests/tools/gossip.lua"), "npcServices", "services", "serviceConflict", { "AutoGossip", "AutoGossip-Core" } },
    { dofile("tests/tools/spellbook.lua"), "spellRanks", "ranks", "ranksConflict",
        { { "AutoSpellRanks", "Auto Spell Ranks" }, "Polestar" } },
    { dofile("tests/tools/diving.lua"), "breath", "breath", "breathConflict", { "RXPGuides", "EllesmereUIResourceBars" } },
    { dofile("tests/tools/flights.lua"), "flightPaths", "paths", "conflict",
        { "InFlight", "InFlight_Load", "TaxiTimer", "ForeverFlightPath", "FlyTravelTimes",
            { "STBU_OpenMapFlightmap", "OpenMap Flightmap" },
            { "EllesmereUIForeverEssentials", "EllesmereUI Forever Essentials" } } },
}
local bags = { "Bagnon", "Bagnonium", "Baganator", "BetterBags", "ArkInventory", "Baggins", "BagSmith",
    { "EllesmereUIBags", "EllesmereUI" }, { "ControllerForever", "Controller Forever" },
    { "ForeverBagMover", "Forever Bag Mover" } }
local vendors = { { "Leatrix_Plus", "Leatrix Plus" }, { "EnhanceQoL", "Enhance QoL" }, "Scrap",
    { "OneForAll", "OneForAll", "OneForAll" }, "Polestar", { "NaowhForever", "Naowh Forever" }, "FlowUp",
    { "DugisGuideViewerZ", "Dugi Guides" }, { "LootAppraiserReloaded", "LootAppraiser" }, "GearMatic",
    { "MagicEraser", "Magic Eraser" }, { "ControllerForever", "Controller Forever" } }
local sellers = { "Dejunk", { "GoldCapped", "Gold Capped" }, { "HorizonSuite", "Horizon Suite" },
    { "Auctionator_VendorSniper", "Auctionator: Profiteer" }, "ArkInventory", "BagSmith" }
local restockers = { { "OneForAll", "OneForAll", "OneForAll" }, "Polestar" }
local shops = { { "Krowi_ExtendedVendorUI", "Krowi’s Extended Vendor UI" }, "TradeSkillMaster",
    { "ElvUI_WindTools", "ElvUI WindTools" } }
local maps = { { "Leatrix_Maps", "Leatrix Maps" }, "Mapster", "OpenMap", "MapUtils", "BlizzMove", "Carbonite",
    { "HighFidelityWorldMap", "High Fidelity World Map" }, "BetterMaps", "MapWise", "Wowdee", "FrameUnlocker", "DeModal",
    "Offhand", { "WaypointTracker", "Waypoint Tracker" },
    { "EllesmereUIForeverEssentials", "EllesmereUI Forever Essentials" }, "TomTom", "HandyNotes", "Questie" }
local minimaps = { "SexyMap", "BasicMinimap", { "Leatrix_Plus", "Leatrix Plus" }, "HidingBar", "MinimapButtonButton",
    { "MBB", "MinimapButtonBag" }, { "MinimapButtonForever", "Minimap Button: Forever" }, "ForeverSquareMinimap",
    "ForeverMinimap", { "OpenMap_MiniMap", "OpenMap - MiniMap" }, { "EUIStandaloneMinimap", "EllesmereUI Minimap" }, "Mappy",
    { "EllesmereUIMinimap", "EllesmereUI" }, { "HorizonSuite", "Horizon Suite" }, "LuckyoneUI",
    { "ElvUI_WindTools", "ElvUI WindTools" }, "FarmHud", { "OneForAll", "One For All", "One For All" } }
local thanks = { { "TFTB", "Thanks for the Buff" }, "BuffTap", "Manners" }

local function parts(entry)
    if type(entry) == "table" then return entry[1], entry[2], entry[3] end
    return entry, entry
end

return function(newClient, eq, forever)
    local function set(s, entry, on)
        local folder, _, title = parts(entry)
        s.loaded[folder], s.titles[folder] = on or nil, on and title or nil
    end
    local function hint(module, text, overlap)
        local got, only = module:Hint()
        eq(got, text)
        eq(only, overlap)
    end
    -- Every entry alone, then all of them for the order.
    local function first(s, module, list, text)
        for _, entry in ipairs(list) do
            set(s, entry, true)
            hint(module, text(select(2, parts(entry))), true)
            set(s, entry, nil)
        end
        for _, entry in ipairs(list) do set(s, entry, true) end
        hint(module, text(select(2, parts(list[1]))), true)
        for _, entry in ipairs(list) do set(s, entry, nil) end
    end
    local function fits(E, f, text)
        for _, size in ipairs({ 12, 20 }) do
            E.Widgets.ApplyFont(nil, size)
            f.hint:SetText(text)
            eq(f.hint:GetStringHeight() <= f.hint:GetHeight(), true)
        end
        E.Widgets.ApplyFont(nil, nil)
    end
    local function longest(list)
        local names = {}
        for _, entry in ipairs(list) do names[#names+1] = select(2, parts(entry)) end
        table.sort(names, function(a, b) return #a > #b end)
        return names
    end
    local function open(s, E, module)
        E.OpenModule(module)
        return s.env.EkoSystemOptions
    end

    -- Bags and merchants name the first match.
    local s = newClient()
    local E, B, M = s.load()
    s.fire("PLAYER_LOGIN")
    local f, L = open(s, E, B), M.L
    first(s, B, bags, function(name) return B.L.conflict:format(name, "EkoBags") end)
    hint(B, B.L.hint)
    fits(E, f, B.L.conflict:format(longest(bags)[1], "EkoBags"))
    s.loaded.Bagnon = true
    E.Redraw()
    eq(f.hint.text, B.L.conflict:format("Bagnon", "EkoBags"))
    local row = f.rows.EkoBags[1]
    row.handlers.OnEnter(row)
    eq(f.hint.text, B.options[1].help)
    row.handlers.OnLeave(row)
    f.search:SetText("Bagnon " .. B.L.columns)
    eq(f.results[1].result.key, "columns")
    f.search:SetText("")
    B.Inventory.sortBlocked = true
    hint(B, B.L.sortNow .. "  /  " .. E.L.unavailable)
    B.Inventory.sortBlocked = nil
    B:Disable()
    B.settings = nil
    hint(B, B.L.hint)

    local function change(key, value) E.Edit(M, "account", key, value) end
    local function sells(name) return L.conflict:format(name, L.quick) end
    local function repairs(name) return L.conflict:format(name, L.repair) end
    local function changes(name) return L.shopConflict:format(name, "EkoMerchants") end
    local ellesmere = { "EllesmereUIQoL", "EllesmereUI" }
    -- Repair is on and selling off after installation.
    hint(M, L.quickHint)
    first(s, M, vendors, repairs)
    first(s, M, { ellesmere }, repairs)
    first(s, M, shops, changes)
    for _, entry in ipairs(sellers) do
        set(s, entry, true)
        hint(M, L.quickHint)
        set(s, entry, nil)
    end
    s.loaded.OneForAll, s.titles.OneForAll = true, "One For All"
    hint(M, L.quickHint)
    s.loaded.OneForAll = nil
    -- A repair overlap comes before the shop window, selling before both.
    s.loaded.TradeSkillMaster, s.loaded.EllesmereUIQoL = true, true
    hint(M, repairs("EllesmereUI"), true)
    change("quick", true)
    hint(M, repairs("EllesmereUI"), true)
    s.loaded.BagSmith = true
    hint(M, sells("BagSmith"), true)
    s.loaded.Scrap = true
    hint(M, sells("Scrap"), true)
    change("quick", false)
    hint(M, repairs("Scrap"), true)
    change("repair", false)
    hint(M, changes("TradeSkillMaster"), true)
    s.loaded.TradeSkillMaster = nil
    hint(M, L.quickHint)
    s.loaded.Scrap, s.loaded.BagSmith, s.loaded.EllesmereUIQoL = nil, nil, nil
    change("quick", true)
    first(s, M, vendors, sells)
    first(s, M, sellers, sells)
    s.loaded.EllesmereUIQoL = true
    hint(M, L.quickHint)
    s.loaded.Scrap = true
    M.Inventory.saleBlocked = true
    hint(M, L.merchantUnavailable)
    M.Inventory.saleBlocked = nil
    hint(M, sells("Scrap"), true)
    s.loaded.Scrap, s.loaded.EllesmereUIQoL = nil, nil
    -- Restocking comes after selling and repairs, before the shop window.
    local function restocks(name) return L.conflict:format(name, L.restock) end
    change("quick", false)
    change("repair", false)
    hint(M, L.quickHint)
    s.loaded.Polestar = true
    hint(M, L.quickHint)
    s.loaded.Polestar = nil
    change("restock", true)
    hint(M, L.restock .. "   /   " .. E.L.unavailable)
    s.env.BuyMerchantItem = function() end
    hint(M, L.quickHint)
    first(s, M, restockers, restocks)
    s.loaded.Scrap = true
    hint(M, L.quickHint)
    s.loaded.Scrap, s.loaded.TradeSkillMaster, s.loaded.Polestar = nil, true, true
    hint(M, restocks("Polestar"), true)
    change("repair", true)
    hint(M, repairs("Polestar"), true)
    change("quick", true)
    hint(M, sells("Polestar"), true)
    s.loaded.TradeSkillMaster, s.loaded.Polestar = nil, nil
    f = open(s, E, M)
    for _, text in ipairs({ repairs(longest(vendors)[1]), sells(longest(sellers)[1]), changes(longest(shops)[1]),
        restocks("OneForAll") }) do
        fits(E, f, text)
    end
    M:Disable()
    hint(M, L.quickHint)
    eq(#E.Diagnostics.List(), 0)

    -- Each tool answers for its own switch.
    for _, case in ipairs(tools) do
        local fixture, key, label, text, list = unpack(case)
        s = newClient()
        local tool = fixture(s)
        local T
        if tool.enable then E, T = tool.enable() else E, T = tool.load(true) end
        f = open(s, E, T)
        hint(T, T.L.credit)
        first(s, T, list, function(name) return T.L[text]:format(name, T.L[label]) end)
        fits(E, f, T.L[text]:format(longest(list)[1], T.L[label]))
        for _, entry in ipairs(list) do set(s, entry, true) end
        E.Edit(T, "account", key, false)
        hint(T, T.L.credit)
        eq(#E.Diagnostics.List(), 0)
    end

    -- Maps and minimaps can overlap with several addons at once.
    s = newClient()
    setupMap(s)
    E = s.load(true)
    M = s.loadAddon("EkoMaps")
    s.fire("PLAYER_LOGIN")
    L = M.L
    f = open(s, E, M)
    local list = { unpack(maps) }
    if forever then
        list[#list+1] = { "ForeverDungeonJournal", "DungeonJournal" }
        list[#list+1] = "Library Books"
    else
        change("pins", true)
        s.loaded.ForeverDungeonJournal, s.loaded["Library Books"] = true, true
        hint(M, L.hint)
        s.loaded.ForeverDungeonJournal, s.loaded["Library Books"] = nil, nil
        change("pins", false)
    end
    s.loaded.Questie = true
    hint(M, L.hint)
    change("iconSize", 150)
    hint(M, L.hint)
    s.loaded.Questie = nil
    local function map(names) return L.conflict:format(names) end
    for key, value in pairs({ minimap = true, pins = true, scale = 120, boat = true }) do
        change(key, value)
        first(s, M, { "Questie" }, map)
        change(key, nil)
    end
    change("pins", true)
    hint(M, L.hint)
    for _, entry in ipairs(list) do first(s, M, { entry }, map) end
    s.loaded.Questie, s.loaded.Mapster, s.loaded.Leatrix_Maps = true, true, true
    hint(M, map("Leatrix Maps, Mapster, Questie"), true)
    for _, entry in ipairs(list) do set(s, entry, true) end
    local text = map("Leatrix Maps, Mapster, OpenMap +" .. #list-3)
    hint(M, text, true)
    fits(E, f, map(E.NameList(longest(list))))
    E.Redraw()
    eq(f.hint.text, text)
    -- The subpage and its groups show it too, below their own help.
    s.clickButton(f.pageTabs[2])
    for i, page in ipairs(M.subpage.groups or { M.subpage }) do
        if i > 1 then s.clickButton(f.groupTabs.EkoMaps.buttons[i]) end
        eq(f.hint.text, text)
        for n, option in ipairs(page.options) do
            if option.help then
                row = f.rows[page][n]
                eq(row:IsVisible(), true)
                row.handlers.OnEnter(row)
                eq(f.hint.text, option.help)
                row.handlers.OnLeave(row)
            end
        end
        eq(f.hint.text, text)
    end
    f.search:SetText("Mapster " .. L.crossing)
    local found
    for _, button in ipairs(f.results) do
        if button:IsVisible() and button.result.key == "crossing" then found = button end
    end
    s.clickButton(found)
    eq(f.rows[M.subpage][4].focus:IsVisible(), true)
    M.blocked.Scale = true
    hint(M, E.L.unavailable)
    M.blocked.Scale = nil
    eq(#E.Diagnostics.List(), 0)

    s = newClient()
    local x = setupMinimap(s, forever)
    E, M = x.load()
    L = M.L
    f = open(s, E, M)
    s.loaded.SexyMap = true
    hint(M, L.guidance)
    change("header", true)
    hint(M, map("SexyMap"), true)
    s.loaded.SexyMap = nil
    for _, entry in ipairs(minimaps) do first(s, M, { entry }, map) end
    s.loaded.OneForAll, s.titles.OneForAll = true, "OneForAll"
    hint(M, L.guidance)
    for _, entry in ipairs(minimaps) do set(s, entry, true) end
    hint(M, map("SexyMap, BasicMinimap, Leatrix Plus +" .. #minimaps-3), true)
    fits(E, f, map(E.NameList(longest(minimaps))))
    -- An owner of the shape stops Square minimap, so it stays above help.
    s.env.GetMinimapShape = function() return "SQUARE" end
    s.env.issecurevariable = function() return false, "Leatrix_Plus" end
    change("square", true)
    hint(M, L.shapeConflict:format("Leatrix_Plus"))
    row = f.rows.EkoMinimaps[1]
    row.handlers.OnEnter(row)
    eq(f.hint.text, L.shapeConflict:format("Leatrix_Plus"))
    row.handlers.OnLeave(row)
    s.env.GetMinimapShape = nil
    x.setRotation(true)
    hint(M, L.rotating)
    eq(#E.Diagnostics.List(), 0)

    -- Thanks for buffs, in either mode. The other responses don't overlap.
    s = newClient()
    x = setupSocial(s)
    E, M = x.load("gifts")
    L = M.L
    f = open(s, E, M)
    s.loaded.TFTB = true
    hint(M, L.guidance)
    s.loaded.TFTB = nil
    change("buffs", true)
    for _, mode in ipairs({ "automatic", "ask" }) do
        change("mode", mode)
        hint(M, L.guidance)
        first(s, M, thanks, function(name) return L.buffsConflict:format(name, L.buffs) end)
    end
    fits(E, f, L.buffsConflict:format(longest(thanks)[1], L.buffs))
    s.loaded.Manners = true
    M.stop()
    hint(M, E.L.unavailable)
    eq(#E.Diagnostics.List(), 0)
end
