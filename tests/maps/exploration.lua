-- Map, art, world, opposite corners from UiMapAssignment, then achievement
-- and required criteria. Each case starts with every native texture known.
local foreverMaps = {
    {1420, 2126, 0, 3837.5, 3033.33, 825, -1485.42, 768, 1045},
    {1426, 2151, 0, -3877.08, 1802.08, -7160.42, -3122.92, 627, 519},
    {1429, 2153, 0, -7939.58, 1535.42, -10254.17, -1935.42, 776, 1149},
    {1434, 2160, 0, -11168.75, 2220.83, -15422.92, -4160.42, 781, 1222},
    {1447, 2168, 1, 5341.67, -3277.08, 1960.42, -8347.92, 852, 1434},
    {1438, 2180, 1, 11831.25, 3814.58, 8437.5, -1277.08, 842, 1308},
    {1445, 2173, 1, -2033.33, -975, -5533.33, -6225, 850, 1363, 1364, 1396, 1361, 1362, 1397},
    {1450, 2175, 1, 8491.67, -1381.25, 6952.08, -3689.58, 855, 1464},
    {1452, 2185, 1, 8533.33, -316.67, 3800, -7416.67, 857, 1480},
}
local retailMaps = {
    {36, 37, 0, -6985.42, -464.58, -9085.42, -3616.67, 775, 1138},
    {76, 81, 1, 5381.25, -3372.92, 1704.17, -8887.5, 852, 1439, 1442},
    {109, 114, 530, 5456.25, 5483.33, 1739.58, -91.67, 843, 1780, 1781},
    {122, 127, 530, 13568.75, -5302.08, 11350, -8629.17, 868, 1791, 1792, 1793, 1794, 1795},
    {207, 212, 646, 2795.83, 3052.08, -604.17, -2047.92, 4864, 13780},
    {376, 388, 870, 1095.83, 2679.17, -1520.83, -1245.83, 6969, 22138},
    {1525, 1306, 2222, -343.75, 9416.67, -4095.83, 3789.58, 14306,
        48556, 48557, 48558, 48559, 48560, 48561, 48562, 48563, 48564,
        48565, 48566, 48567, 48568, 48569, 48570, 48571, 48572, 48573},
    {2151, 1781, 2444, 8204.17, -933.33, 5168.75, -5485.42, 17534, 58512, 58515},
    {2371, 1923, 2738, 3214.58, 5235.42, -2300, -3035.42, 42740, 106262, 106269, 106267},
}

return function(newClient, eq, forever)
    local s = newClient()
    local g, E = s.env, s.load(true)
    local M = s.loadAddon("EkoMaps")
    local map, _, canvas = dofile("tests/maps/map.lua")(s)
    local pin = g.CreateFrame("Frame", nil, canvas)
    function pin:GetMap() return map end
    function map:EnumeratePinsByTemplate() return next, { [pin] = true } end
    g.issecretvalue = function() return false end
    g.issecrettable = function() return false end
    g.Enum.UIMapType = { Zone = 3 }
    g.C_Map.GetMapInfo = function() return { mapType = 3 } end
    g.C_MapExplorationInfo.GetExploredAreaIDsAtPosition = function() return { 81 } end
    for _, case in ipairs(forever and foreverMaps or retailMaps) do
        local id, artID, world, x1, y1, x2, y2, achievement = unpack(case)
        map.id = id
        local art, textures = M.terrainIndex()[artID], {}
        eq(#art.objectives, #case-8)
        for _, row in ipairs(art) do
            if row[5] then textures[#textures+1] = { fileDataIDs = { row[5] } } end
        end
        if art.emptyOverlays then
            for _, rect in ipairs(art.emptyOverlays) do
                textures[#textures+1] = { offsetX=rect[1], offsetY=rect[2], textureWidth=rect[3],
                    textureHeight=rect[4], fileDataIDs={} }
            end
        end
        g.C_MapExplorationInfo.GetExploredMapTextures = function() return textures end
        g.C_Map.GetMapArtID = function() return artID end
        g.C_Map.GetMapArtLayers = function()
            return { { layerWidth=art.width, layerHeight=art.height, tileWidth=256, tileHeight=256 } }
        end
        g.C_Map.GetWorldPosFromMapPos = function(_, point)
            if point:GetXY() == 0 then return world, g.CreateVector2D(x1, y1) end
            return world, g.CreateVector2D(x2, y2)
        end
        local missing, reads
        g.GetAchievementNumCriteria = function(key)
            assert(key == achievement)
            reads = reads+1
            return #case-8
        end
        g.GetAchievementCriteriaInfo = function(key, i)
            assert(key == achievement)
            local criterion = case[#case+1-i]
            return "Goal " .. criterion, 43, criterion ~= missing, nil, nil, nil, nil, nil, nil, criterion
        end
        for _, row in ipairs(art.objectives) do
            missing, reads = row.criterion, 0
            local count, data = M.ShowTerrain(map, true)
            eq(reads, 1)
            eq(count, 1)
            local rows = M.terrainChecklist({terrain=data})
            eq(rows[1].name, "Goal " .. missing)
            eq(rows[1].done, false)
            local box = row.fallback
            local p = {id=id, x=(box.x+box.w/2)/art.width, y=(box.y+box.h/2)/art.height}
            -- Undercity is underground. Its marker points to the entrance.
            if id ~= 1420 then eq(M.cellAt(data.grid, p), row.index) end
            eq(M.region(p, data), rows[1].name)
            if id == 1420 then
                -- The blue Undercity entrance covers the optional ruins.
                local surface = M.cellAt(data.grid, p)
                eq(art[surface].ids[1], 153)
                local image = table.remove(textures, surface)
                local both, overlap = M.ShowTerrain(map, true)
                eq(both, 2)
                eq(overlap.optional[art[surface]], M.L.mapOnly)
                eq(M.region(p, overlap), "Goal 1045")
                table.insert(textures, surface, image)
                M.ShowTerrain(map, true)
            end
            local visible = false
            for _, t in ipairs(pin.children) do
                if t.color and t:IsShown() then
                    eq(t.layer, "OVERLAY")
                    visible = true
                end
            end
            eq(visible, true)
        end
        missing = nil
        eq(M.ShowTerrain(map, true), 0)
        for _, t in ipairs(pin.children) do
            if t.color then eq(t:IsShown(), false) end
        end
        -- Azshara's image can still be unexplored when the achievement is
        -- complete. Preview its tiles without resetting achievement credit.
        if artID == 2168 then
            local objective = art.objectives[1]
            table.remove(textures, objective.index)
            M.terrain = true
            eq(M.ShowTerrain(map, true), 0)
            local found = false
            for _, t in ipairs(pin.children) do
                if t.texture == objective[5] and t:IsShown() then
                    eq(t:GetAlpha(), 0.55)
                    found = true
                end
            end
            eq(found, true)
            M.terrain = false
        end
    end
    eq(#E.Diagnostics.List(), 0)
end
