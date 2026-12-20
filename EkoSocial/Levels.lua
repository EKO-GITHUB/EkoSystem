local _, S = ...
local L = S.L
local levels = {
    key = "levels", label = L.levels, help = L.levelsHint,
    events = { "PLAYER_TARGET_CHANGED", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "UNIT_LEVEL" },
}
S.levels = levels
local observed = {}

function levels.available()
    return UnitLevel and UnitIsVisible and UnitIsFriend and CheckInteractDistance
end

function levels.reset()
    observed = {}
end

local function visible(unit, guid)
    return S.read(UnitGUID, unit) == guid and S.read(UnitIsVisible, unit) == true
        and S.read(UnitIsFriend, "player", unit) == true and S.read(CheckInteractDistance, unit, 4) == true
end

function levels.handle(event, unit)
    if event == "PLAYER_TARGET_CHANGED" then unit = "target" end
    if not S.text(unit) then return end
    local offer = S.pending
    if offer and offer.source == levels and not offer.validate() then S.dismiss() end
    local previous = observed[unit]
    observed[unit] = nil
    if event == "NAME_PLATE_UNIT_REMOVED" or (event == "UNIT_LEVEL" and not previous) then return end
    local guid = S.read(UnitGUID, unit)
    if not guid or not visible(unit, guid) then return end
    local person = S.person(guid, unit)
    if not person then return end
    local level = S.read(UnitLevel, unit)
    if type(level) ~= "number" or level <= 0 then return end
    observed[unit] = { guid = guid, level = level }
    -- UNIT_LEVEL also fires when the client first learns a unit's level.
    if event == "UNIT_LEVEL" and previous.guid == guid and previous.level + 1 == level then
        S.offer(levels, person, L.levels, L.congratulate, function()
            return visible(unit, guid) and S.read(UnitLevel, unit) == level
        end)
    end
end
