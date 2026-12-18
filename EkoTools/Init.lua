local addon, T = ...
T.name = addon
T.L = {}
T.icon = [[Interface\AddOns\EkoTools\Media\EkoTools.tga]]

function T.secret(value)
    return issecretvalue and issecretvalue(value)
end

function T.number(value)
    return not T.secret(value) and type(value) == "number" and value >= 0 and value < math.huge
end

function T.read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b = pcall(fn, ...)
    if ok and not T.secret(a) and not T.secret(b) then return a, b end
end
