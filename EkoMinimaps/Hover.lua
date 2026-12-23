local _, M = ...
local E = EkoSystem
local read, available = M.read, M.available
local groups, hooked = {}, {}
local over, watching

local function playing(button, key)
    return available(button) and type(button[key]) == "table" and read(button[key].IsPlaying, button[key]) == true
end

-- find returns the region to hide and, if different, the control inside it.
-- needed keeps a control visible when it asks for attention.
local function group(key, targets)
    local G = M.feature(key)
    G.targets = targets
    groups[#groups+1] = G
    return G
end

local header = group("header", {
    { find = function() return MinimapCluster.ZoneTextButton end },
    { find = function() return MinimapCluster.Tracking, MinimapCluster.Tracking and MinimapCluster.Tracking.Button end },
    { find = function() return GameTimeFrame end,
        needed = function() return (read(C_Calendar and C_Calendar.GetNumPendingInvites) or 0) > 0 end },
    { find = function() return AddonCompartmentFrame end, needed = function() return M.buttons.holding() end },
    { find = function() return TimeManagerClockButton end,
        needed = function() return TimeManagerClockButton.alarmFiring == true end },
})
local other
if M.forever then
    other = group("dial", { { find = function() return MinimapCluster.DielFrame end } })
else
    other = group("expansion", { { find = function() return ExpansionLandingPageMinimapButton end,
        needed = function()
            return playing(ExpansionLandingPageMinimapButton, "MinimapLoopPulseAnim")
                or playing(ExpansionLandingPageMinimapButton, "MinimapAlertAnim")
        end } })
end

local function each(G, fn)
    if not available(MinimapCluster) then return end
    for _, target in ipairs(G.targets) do
        local region, control = target.find()
        if available(region) then fn(region, available(control) and control or region, target) end
    end
end

function M.hoverSupported(G)
    local found = false
    each(G, function() found = true end)
    return found and available(Minimap) and type(Minimap.IsMouseOver) == "function"
end

-- An unreadable pointer counts as present, so nothing stays hidden by mistake.
local function pointing()
    local result = read(MinimapCluster.IsMouseOver, MinimapCluster) ~= false
        or read(Minimap.IsMouseOver, Minimap) ~= false
    for _, G in ipairs(groups) do
        if G.active and not result then
            each(G, function(region, control)
                -- Forever's tracking button is larger than its container.
                result = result or read(region.IsMouseOver, region) ~= false or read(control.IsMouseOver, control) ~= false
                    -- Blizzard's own hover state also covers a gamepad focus.
                    or read(control.IsOver, control) == true or read(control.IsMenuOpen, control) == true
            end)
        end
    end
    return result
end

local function refresh(G)
    if not G.active then return end
    each(G, function(region, _, target)
        if over or target.needed and target.needed() then M.show(region) else M.hide(region) end
    end)
end

-- A group that fails gives its controls back. The other one keeps working.
function M.refreshHover()
    for _, G in ipairs(groups) do
        if G.active and not E.Diagnostics.Call(M.name, G.key, "Refresh", refresh, G) then
            E.Diagnostics.Call(M.name, G.key, "Disable", M.fail, G)
        end
    end
end

local function anyActive()
    for _, G in ipairs(groups) do if G.active then return true end end
    return false
end

local function guard(event, fn)
    return E.Diagnostics.Guard(M, "hover", event, fn, function()
        for _, G in ipairs(groups) do M.fail(G) end
    end)
end

-- Buttons of other addons cover the map without telling us when the pointer
-- leaves. Check three times a second, only while the controls are revealed.
local watch
local check = guard("After", function()
    watching = nil
    if not anyActive() then return end
    if pointing() then return watch() end
    over = false
    M.refreshHover()
end)
function watch()
    if watching then return end
    watching = true
    C_Timer.After(0.3, check)
end

local entered = guard("OnEnter", function()
    if not anyActive() then return end
    if not over then
        over = true
        M.refreshHover()
    end
    watch()
end)

-- Hooking a mouse script can enable mouse input, so skip frames without it.
local function hook(frame)
    if hooked[frame] or read(frame.IsMouseEnabled, frame) ~= true then return end
    hooked[frame] = true
    frame:HookScript("OnEnter", entered)
end

for _, G in ipairs(groups) do
    local later = M.guard(G, "After", function() refresh(G) end)
    local function changed() if G.active then C_Timer.After(0, later) end end

    local function prepare()
        hook(Minimap)
        hook(MinimapCluster)
        each(G, function(_, control) hook(control) end)
        if G == header then
            -- Loaded on demand with the clock.
            for _, name in ipairs({ "TimeManager_FireAlarm", "TimeManager_TurnOffAlarm" }) do
                if not hooked[name] and type(_G[name]) == "function" then
                    hooked[name] = true
                    hooksecurefunc(name, changed)
                end
            end
        elseif not M.forever then
            for _, key in ipairs({ "MinimapLoopPulseAnim", "MinimapAlertAnim" }) do
                local animation = ExpansionLandingPageMinimapButton[key]
                if type(animation) == "table" and not hooked[animation] then
                    hooked[animation] = true
                    for _, script in ipairs({ "OnPlay", "OnStop", "OnFinished" }) do animation:HookScript(script, changed) end
                end
            end
        end
    end

    function G.apply(on)
        if on ~= true or not M.hoverSupported(G) then return G.stop() end
        G.active = true
        prepare()
        M.listen(G, G == header and { "ADDON_LOADED", "CALENDAR_UPDATE_PENDING_INVITES" } or {}, function(_, event)
            if event == "ADDON_LOADED" then prepare() end
            refresh(G)
        end)
        over = pointing()
        if over then watch() end
        M.refreshHover()
    end

    function G.stop()
        G.active = false
        if G.events then G.events:UnregisterAllEvents() end
        each(G, function(region) M.release(region) end)
    end
end
M.header, M.extra = header, other
