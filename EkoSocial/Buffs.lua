local _, S = ...
local L = S.L
local buffs = {
    key = "buffs", label = L.buffs, help = L.buffsHint,
    events = { "UNIT_AURA", "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_SUCCEEDED" },
}
S.buffs = buffs

-- Match individual spell ranks. Exclude greater blessings, prayers, auras,
-- procs, consumables, world effects and other group-wide applications.
local replies = {}
local function ranks(phrase, ...)
    for _, spell in ipairs({ ... }) do replies[spell] = phrase end
end
ranks(L.kings, 20217)
ranks(L.might, 19740, 19834, 19835, 19836, 19837, 19838, 25291)
ranks(L.wisdom, 19742, 19850, 19852, 19853, 19854, 25290)
ranks(L.fortitude, 1243, 1244, 1245, 2791, 10937, 10938)
ranks(L.spirit, 14752, 14818, 14819, 27841)
ranks(L.mark, 1126, 5232, 6756, 5234, 8907, 9884, 9885)
ranks(L.thorns, 467, 782, 1075, 8914, 9756, 9910)
ranks(L.intellect, 1459, 1460, 1461, 10156, 10157)
ranks(L.breath, 5697)
ranks(L.water, 546)

function buffs.available()
    return C_UnitAuras and C_UnitAuras.GetAuraCasterGUID and UnitNameFromGUID and issecrettable
end

local function readable(t)
    return not issecretvalue(t) and type(t) == "table" and not issecrettable(t)
end

local function incoming(update)
    if not readable(update) or issecretvalue(update.isFullUpdate) or update.isFullUpdate
        or not readable(update.addedAuras) then return end
    -- Updated instance IDs include refreshes. Only genuinely added effects
    -- may open the prompt, never a full scan on login or reload.
    for _, aura in ipairs(update.addedAuras) do
        if readable(aura) and not issecretvalue(aura.isHelpful) and aura.isHelpful == true
            and not issecretvalue(aura.spellId) and replies[aura.spellId]
            and not issecretvalue(aura.auraInstanceID) and type(aura.auraInstanceID) == "number"
            and S.text(aura.name) then
            local guid = S.read(C_UnitAuras.GetAuraCasterGUID, "player", aura.auraInstanceID)
            local person = S.person(guid)
            if person then
                S.offer(buffs, person, aura.name, replies[aura.spellId])
                if S.pending then return end
            end
        end
    end
end

local function returnedTo(person, target)
    if S.matches(person, target) then return true end
    if S.text(target) and (target == "target" or target == "focus" or target == "mouseover"
        or target:match("^nameplate%d+$")) then
        return S.read(UnitGUID, target) == person.guid
    end
    return false
end

function buffs.handle(event, _, a, b, c)
    local offer = S.pending
    if event == "UNIT_AURA" then
        if not offer then incoming(a) end
    elseif offer and offer.source == buffs then
        if event == "UNIT_SPELLCAST_SENT" then
            if not issecretvalue(c) and replies[c] and returnedTo(offer.person, a) and S.text(b) then
                offer.cast, offer.spell = b, c
            end
        elseif S.text(a) and offer.cast == a and not issecretvalue(b) and offer.spell == b then
            S.dismiss()
        end
    end
end
