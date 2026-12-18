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

function M.editable()
    return M.active and not M.failed and EkoSystem.context and not InCombatLockdown()
end
