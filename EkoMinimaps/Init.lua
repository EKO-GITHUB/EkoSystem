local addon, M = ...
M.name, M.L, M.scopes = addon, {}, { "account", "character" }
M.icon = [[Interface\AddOns\EkoMinimaps\Media\EkoMinimaps.tga]]
M.forever = WOW_PROJECT_CAMELOT ~= nil and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT
M.features = {}

-- A missing function, a failed call and a restricted result all read as nil.
function M.read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b = pcall(fn, ...)
    if ok and not (issecretvalue and (issecretvalue(a) or issecretvalue(b))) then return a, b end
end

function M.available(region)
    return not (issecretvalue and issecretvalue(region)) and type(region) == "table"
        and M.read(region.IsForbidden, region) == false
end

-- Each option owns its changes, so a failure releases only that option.
function M.feature(key)
    local feature = { key = key }
    M.features[#M.features+1] = feature
    return feature
end

function M.fail(feature)
    feature.failed = true
    feature.stop()
end

function M.guard(feature, event, fn)
    return EkoSystem.Diagnostics.Guard(M, feature.key, event, fn, function() M.fail(feature) end)
end

function M.listen(feature, names, fn)
    local frame = feature.events or CreateFrame("Frame")
    if not feature.events then
        feature.events = frame
        frame:SetScript("OnEvent", M.guard(feature, nil, fn))
    end
    for _, name in ipairs(names) do EkoSystem.Listen(frame, name) end
end

-- Hide native art and controls with alpha alone. Blizzard keeps their
-- visibility, anchors and input. A value that is no longer ours belongs to
-- Blizzard or another addon, so leave that region alone from then on.
local hidden, yielded = {}, {}
function M.hide(region)
    if yielded[region] or not M.available(region) then return end
    local alpha = M.read(region.GetAlpha, region)
    if hidden[region] then
        if alpha ~= nil and alpha ~= 0 then hidden[region], yielded[region] = nil, true end
    elseif type(alpha) == "number" and alpha > 0 then
        region:SetAlpha(0)
        hidden[region] = alpha
    end
end

function M.show(region)
    local alpha = hidden[region]
    hidden[region] = nil
    if alpha and M.available(region) then
        local current = M.read(region.GetAlpha, region)
        if current == 0 then region:SetAlpha(alpha)
        elseif current ~= nil then yielded[region] = true end
    end
end

function M.release(region)
    if region == nil then return end
    M.show(region)
    yielded[region] = nil
end
