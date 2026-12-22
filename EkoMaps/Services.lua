local _, M = ...
if not M.services then return end
local L, read = M.L, M.read

-- Keep a dense city bounded even if a later index adds many positions.
M.serviceLimit = 240

local function profession(line)
    return M.cleanName(read(C_TradeSkillUI and C_TradeSkillUI.GetTradeSkillDisplayName, line))
end

-- Decode only the displayed map. Never guess a side or class that the
-- client withholds. Such a record stays hidden until the next map refresh.
function M.servicePoints(id, list, add)
    local side = read(UnitFactionGroup, "player")
    side = side == "Alliance" and "A" or side == "Horde" and "H" or nil
    local _, class = read(UnitClass, "player")
    local left = M.serviceLimit
    for _, kind in ipairs(M.serviceKinds) do
        local records = M.travel[kind] and M.services[kind][id]
        local types, names = M.serviceTypes[kind], {}
        for owner, sub, x, y in (records or ""):gmatch("(%u)(%l?)(%d%d%d%d)(%d%d%d%d)") do
            if left == 0 then return end
            if (owner == "B" or owner == side) and (kind ~= "classtrainer" or types[sub] == class) then
                if types and names[sub] == nil then
                    local name
                    if kind == "professiontrainer" then name = profession(types[sub])
                    elseif kind == "station" then name = L[types[sub]]
                    elseif sub == "x" then name = L.petTrainer
                    elseif sub == "y" then name = L.demonTrainer end
                    names[sub] = name or false
                end
                local p = M.point(id, tonumber(x)/10000, tonumber(y)/10000)
                if p then
                    -- The symbol alone cannot name a marker. Keep a word beside it.
                    p.name = (names[sub] or L[kind]) .. " · " .. M.pair(p)
                    p.service = true
                    add(list, kind, p)
                    left = left-1
                end
            end
        end
    end
end
