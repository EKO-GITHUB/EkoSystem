local setup = dofile("tests/maps/map.lua")
-- What a player would type for a level and for the Fishing skill.
local words = {
    enUS = { "level", "fishing" }, deDE = { "Stufe", "Angeln" }, esES = { "nivel", "pesca" }, esMX = { "nivel", "pesca" },
    frFR = { "niveau", "pêche" }, itIT = { "livello", "pesca" }, koKR = { "레벨", "낚시" }, ptBR = { "nível", "pesca" },
    ptPT = { "nível", "pesca" }, ruRU = { "УРОВЕНЬ", "рыбная ловля" }, zhCN = { "等级", "钓鱼" }, zhTW = { "等級", "釣魚" },
}

-- Forever's zones show their level range and fishing skill in the map readout.
return function(newClient, eq, forever)
    local s = newClient()
    local map = setup(s)
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local L, W = M.L, E.Widgets
    local locale = words[g.GetLocale()] and g.GetLocale() or "enUS"
    local zone, reads = "Duskwood", 0
    g.UnitLevel = function(unit)
        eq(unit, "player")
        reads = reads+1
        return 25
    end
    g.QuestDifficultyColors = { difficult = { r = 1, g = 0.82, b = 0 } }
    g.GetQuestDifficultyColor = function() return { r = 0.5, g = 0.5, b = 0.5 } end
    g.C_Map.GetMapInfoAtPosition = function(id) return { mapID = s.hovered or id, name = zone } end
    g.C_Map.GetMapLevels = function()
        reads = reads+1
        return 0, 0, 0, 0
    end

    s.fire("PLAYER_LOGIN")
    W.ApplyFont(nil, 20)
    g.SlashCmdList.EKOMAPS("")
    local settings = g.EkoSystemOptions
    local function find(word)
        settings.search:SetText("EkoMaps " .. word)
        for _, result in ipairs(settings.results) do
            if result:IsVisible() and result.result and result.result.key == "explore" then return result end
        end
    end
    eq(#M.options, 9)
    -- Portuguese also finds its word for level inside "unavailable" on Retail.
    if forever then eq(find(words[locale][1]) ~= nil, true) end
    eq(find(words[locale][2]) ~= nil, forever)
    s.clickButton(find(L.explore))
    local help = forever and L.zoneHint or L.exploreHint
    for _, size in ipairs({ 12, 20 }) do
        W.ApplyFont(nil, size)
        eq(settings.hint.text, help)
        eq(settings.hint:GetStringHeight() <= settings.hint:GetHeight(), true)
    end
    local row = settings.rows[M.name][5]
    eq(row.focus:IsVisible(), true)
    eq(row.value, false)
    s.clickButton(row.toggle)
    eq(M.explore, true)

    -- The continent map has no explored areas of its own.
    map.id, map.x, map.y = 1415, 0.5, 0.5
    map:Show()
    local info = M.view.info
    local function hover(id, name)
        s.hovered, zone = id, name
        M.view.root.handlers.OnUpdate(M.view.root, 0.2)
        return info:IsShown() and info.label.text
    end
    if not forever then
        -- Blizzard's own label already has the range there.
        eq(M.zones, nil)
        eq(hover(1431, "Duskwood"), "Duskwood")
        eq(hover(47, "Duskwood"), "Duskwood")
        eq(reads, 0)
        return
    end

    local yellow, gray = "|cffffd100%s|r", "|cff808080%s|r"
    local duskwood = L.zoneLevel:format("Duskwood", yellow:format("19–30")) .. "\n" .. L.zoneFishing:format(55, 150)
    eq(hover(1431, "Duskwood"), duskwood)
    if locale == "enUS" then
        eq(duskwood, "Duskwood · Level |cffffd10019–30|r\nFishing: 55 to start, 150 to catch every fish")
    end
    eq(hover(1429, "Elwynn"), L.zoneLevel:format("Elwynn", gray:format("1–10")) .. "\n" .. L.zoneFishing:format(1, 25))
    -- Leave out whatever is unknown, together with its line or separator.
    eq(hover(1453, "Stormwind"), "Stormwind\n" .. L.zoneFishing:format(1, 75))
    eq(hover(1418, "Badlands"), L.zoneLevel:format("Badlands", gray:format("36–45")))
    eq(hover(2652, "Shen'dralas"), "Shen'dralas")
    eq(hover(1459, "Alterac Valley"), "Alterac Valley")
    local single = M.zones[1418]
    M.zones[1418] = { 25, 25 }
    eq(hover(1418, "Badlands"), L.zoneLevel:format("Badlands", yellow:format("25")))
    M.zones[1418] = single

    -- Each part stays on one line inside the readout, whatever the font size.
    for _, size in ipairs({ 12, 20 }) do
        W.ApplyFont(nil, size)
        for id, data in pairs(M.zones) do
            local text = hover(id, "Contraforte de Eira dos Montes")
            local _, breaks = text:gsub("\n", "")
            eq(breaks, data[3] and 1 or 0)
            eq(info.label:GetStringHeight(), info.label.fontSize*(breaks+1))
            eq(info.label:GetUnboundedStringWidth() <= info.label:GetWidth(), true)
            eq(info:GetWidth() <= M.view.scroll:GetWidth()-64, true)
            eq(info:GetHeight() >= info.label:GetStringHeight()+10, true)
        end
    end
    eq(#E.Diagnostics.List(), 0)
end
