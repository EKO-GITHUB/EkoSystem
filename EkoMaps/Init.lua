local addon, M = ...
M.name = addon
M.L = {}
M.icon = [[Interface\AddOns\EkoMaps\Media\EkoMaps.tga]]
M.scopes = { "account", "character" }

function M.secret(value)
    return issecretvalue and issecretvalue(value)
end

function M.table(value)
    return not M.secret(value) and type(value) == "table" and not (issecrettable and issecrettable(value))
end

function M.read(fn, ...)
    if M.secret(fn) or type(fn) ~= "function" then return end
    local ok, a, b = pcall(fn, ...)
    if ok and not M.secret(a) and not M.secret(b) then return a, b end
end

function M.number(value)
    return not M.secret(value) and type(value) == "number" and value >= 0 and value < math.huge
end

function M.id(value)
    return M.number(value) and value > 0 and value == math.floor(value) and value < 2147483648
end

function M.available(frame)
    return M.table(frame) and M.read(frame.IsForbidden, frame) == false
end

-- PLAYER_REGEN_DISABLED arrives just before lockdown begins. M.starting makes
-- that last moment count as combat.
function M.locked()
    return M.starting or InCombatLockdown()
end

-- Drawing continues in combat. Anything the player can change waits.
function M.drawable()
    return M.active and not M.failed and EkoSystem.context
end

function M.editable()
    return M.drawable() and not M.locked()
end

-- WoW can refuse a change in combat that it allows otherwise. Such a part only
-- pauses during combat, without another attempt in the next fight. A refusal
-- outside combat stops the part for the session. A session table keeps a
-- small part from marking the whole module unavailable.
M.blocked, M.refused = {}, {}
function M.block(key, session)
    local list = M.locked() and M.refused or session or M.blocked
    list[key] = true
end

function M.paused(key)
    return M.refused[key] and M.locked()
end

function M.stopped(key, session)
    return (session or M.blocked)[key] or M.paused(key)
end
