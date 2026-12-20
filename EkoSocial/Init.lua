local addon, S = ...
local E = EkoSystem
S.name, S.L, S.scopes = addon, {}, { "account", "character" }
S.icon = [[Interface\AddOns\EkoSocial\Media\EkoSocial.tga]]

-- An unavailable read is different from a negative answer.
function S.read(fn, ...)
    if not fn then return end
    local ok, a, b = pcall(fn, ...)
    if ok and not issecretvalue(a) and not issecretvalue(b) then return a, b end
end

function S.text(value)
    return not issecretvalue(value) and type(value) == "string" and value ~= ""
        and value ~= UNKNOWNOBJECT and not value:find("[%c|%%/]")
end

function S.ready()
    return S.read(InCombatLockdown) == false and S.read(C_ChatInfo.InChatMessagingLockdown) == false
end

function S.outside(person)
    if not person.guid then
        -- A resurrection request can supply only a name. Never guess which
        -- roster it belongs to while a home or instance group exists.
        return S.read(IsInGroup, LE_PARTY_CATEGORY_HOME) == false
            and S.read(IsInGroup, LE_PARTY_CATEGORY_INSTANCE) == false
    end
    return S.read(C_PartyInfo.IsGUIDInGroup, person.guid, LE_PARTY_CATEGORY_HOME) == false
        and S.read(C_PartyInfo.IsGUIDInGroup, person.guid, LE_PARTY_CATEGORY_INSTANCE) == false
end

function S.person(guid, unit)
    local me = E.context.keys.character
    if not me or not S.text(guid) or guid == me or S.read(C_PlayerInfo.GUIDIsPlayer, guid) ~= true then return end
    local first, second
    if unit then
        first, second = S.read(UnitName, unit)
    else
        first, second = S.read(UnitNameFromGUID, guid)
    end
    if not S.text(first) then return end
    local name, full = first, first
    if second and second ~= "" then
        if not S.text(second) then return end
        if E.context.client == "Forever" then
            name = S.read(NameUtil and NameUtil.GetFullNameWithoutRealm, first, second) or (first .. " " .. second)
            full = name
        else
            full = first .. "-" .. second
        end
    end
    local person = { guid = guid, name = name, full = full }
    if S.outside(person) then return person end
end

function S.matches(person, target)
    return S.text(target) and (target == person.name or target == person.full)
end
