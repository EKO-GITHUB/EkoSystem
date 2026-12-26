local _, M = ...
if not M.services then return end
local L, read = M.L, M.read

-- Keep a dense city bounded even if a later index adds many positions.
M.serviceLimit = 240

function M.professionName(line)
    return M.cleanName(read(C_TradeSkillUI and C_TradeSkillUI.GetTradeSkillDisplayName, line))
end

-- Keep every return. A profession slot can be empty before a filled one.
local function pack(ok, ...)
    if ok then return { n = select("#", ...), ... } end
end

local function returns(fn, ...)
    if not M.secret(fn) and type(fn) == "function" then return pack(pcall(fn, ...)) end
end

-- Forever reports the profession itself. Resolve a client that reports an
-- expansion's line instead. A skill without a parent stands for itself.
local lines = {}
for _, line in pairs(M.serviceTypes.professiontrainer) do lines[line] = true end
local function baseLine(line)
    if not M.id(line) then return end
    if lines[line] then return line end
    local info = read(C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID, line)
    local parent = M.table(info) and info.parentSkillLineID
    if not M.number(parent) then return end
    return parent == 0 and line or lines[parent] and parent or nil
end

-- The character's skill lines once both primary professions are taken, and a
-- text to compare them by. Anything uncertain returns no set, which shows
-- every trainer.
function M.professions()
    local slots = returns(GetProfessions)
    local known, sorted, primary = {}, {}, 0
    for i = 1, slots and slots.n or 0 do
        local index = slots[i]
        if M.secret(index) then return nil, "" end
        if index ~= nil then
            local info = M.id(index) and returns(GetProfessionInfo, index)
            local line = info and baseLine(info[7])
            if not line then return nil, "" end
            if not known[line] then sorted[#sorted+1] = line end
            known[line] = true
            if i <= 2 then primary = primary+1 end
        end
    end
    if primary < 2 then return nil, "" end
    table.sort(sorted)
    return known, table.concat(sorted, " ")
end

-- Riding shares the trainer data but is not a profession.
M.riding = 762

-- Read once per category or search. Never guess a side or class that the
-- client withholds. Its records stay hidden until the next refresh.
function M.serviceUser(kind)
    local side = read(UnitFactionGroup, "player")
    local _, class = read(UnitClass, "player")
    local user = { side = side == "Alliance" and "A" or side == "Horde" and "H" or nil, class = class }
    if kind == "professiontrainer" and M.knownProfessions then user.known, user.professions = M.professions() end
    return user
end

-- Pass each place the character can use to found(p, letter, detail), until it
-- returns false. The map icons and the nearest search share these rules.
function M.eachService(kind, id, user, found)
    local types, known = M.serviceTypes[kind], user.known
    for owner, sub, x, y in (M.services[kind][id] or ""):gmatch("(%u)(%l?)(%d%d%d%d)(%d%d%d%d)") do
        local detail = types and types[sub]
        if (owner == "B" or owner == user.side) and (kind ~= "classtrainer" or detail == user.class)
            and (not known or known[detail] or detail == M.riding) then
            local p = M.point(id, tonumber(x)/10000, tonumber(y)/10000)
            if p and found(p, sub, detail) == false then return end
        end
    end
end

-- Decode only the displayed map.
function M.servicePoints(id, list, add)
    local left = M.serviceLimit
    for _, kind in ipairs(M.serviceKinds) do
        if left == 0 then return end
        if M.travel[kind] and M.services[kind][id] then
            local user, names = M.serviceUser(kind), {}
            list.professions = user.professions or list.professions
            M.eachService(kind, id, user, function(p, sub, detail)
                if detail and names[sub] == nil then
                    local name
                    if kind == "professiontrainer" then name = M.professionName(detail)
                    elseif kind == "station" then name = L[detail]
                    elseif sub == "x" then name = L.petTrainer
                    elseif sub == "y" then name = L.demonTrainer end
                    names[sub] = name or false
                end
                -- The symbol alone cannot name a marker. Keep a word beside it.
                p.name = (names[sub] or L[kind]) .. " · " .. M.pair(p)
                p.service = true
                add(list, kind, p)
                left = left-1
                return left > 0
            end)
        end
    end
end
