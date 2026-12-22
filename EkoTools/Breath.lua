local _, T = ...
local E, L = EkoSystem, T.L
local W, secret = E.Widgets, T.secret
local events = CreateFrame("Frame")
T.breathEvents = events
local threshold = 0.25
-- One dive. sounded stays set until breath rises above the threshold or the timer ends.
local breath, timer, sounded, blocked

local function finite(value)
    return not secret(value) and type(value) == "number" and value > -math.huge and value < math.huge
end

local function quiet()
    if timer then timer:Cancel() end
    timer = nil
    if T.breathAlert then T.breathAlert:Hide() end
end

local function clear()
    quiet()
    breath, sounded = nil, nil
end

-- Follow the breath bar placed in Edit Mode without touching it. Stay on
-- the side with more room and fall back near the top if it has no position.
local function place(alert)
    local bar = MirrorTimerContainer
    alert:ClearAllPoints()
    if not secret(bar) and type(bar) == "table" and T.read(bar.IsForbidden, bar) == false then
        local _, y = T.read(bar.GetCenter, bar)
        local scale, screen = T.read(bar.GetEffectiveScale, bar), UIParent:GetEffectiveScale()
        if T.number(y) and T.number(scale) and T.number(screen) then
            local above = y*scale < UIParent:GetHeight()*screen/2
            if pcall(alert.SetPoint, alert, above and "BOTTOM" or "TOP", bar, above and "TOP" or "BOTTOM", 0, above and 8 or -8) then
                return
            end
            alert:ClearAllPoints()
        end
    end
    alert:SetPoint("TOP", UIParent, "TOP", 0, -140)
end

local function warn()
    if not T.breathAlert then T.breathAlert = W.Alert() end
    local alert = T.breathAlert
    if not alert:IsShown() and alert:Display(L.breathAlert) then
        place(alert)
        alert:Show()
    end
    if sounded then return end
    sounded = true
    -- Other sounds can be turned down. A missing sound leaves the visual intact.
    if PlaySound and SOUNDKIT and SOUNDKIT.RAID_WARNING then
        E.Diagnostics.Call(T.name, "breath", "PlaySound", PlaySound, SOUNDKIT.RAID_WARNING, "Master")
    end
end

local check
-- The client moves the bar by scale, in milliseconds per millisecond.
-- Wait once for the moment it reaches the threshold instead of polling.
local function update(value)
    if not T.number(value) then return clear() end
    local limit = breath.max*threshold
    if value > limit then sounded = nil end
    if breath.paused or breath.scale >= 0 then return quiet() end
    if value <= limit then
        if timer then timer:Cancel() end
        timer = nil
        return warn()
    end
    quiet()
    timer = C_Timer.NewTimer(math.max(0.05, (value-limit)/-breath.scale/1000), check)
end

local function progress()
    return T.read(GetMirrorTimerProgress, "BREATH")
end

local function disable()
    T.breathActive = false
    events:UnregisterAllEvents()
    clear()
end

local function suspend()
    blocked = true
    disable()
end

check = E.Diagnostics.Guard(T, "breath", "Timer", function()
    timer = nil
    if T.breathActive and breath then update(progress()) end
end, suspend)

-- Both clients declare a number. Zero is running.
local function isPaused(value)
    return value ~= nil and value ~= 0 and value ~= false
end

local function start(value, max, scale, paused)
    if not finite(max) or max <= 0 or not finite(scale) or secret(paused) then return clear() end
    breath = { max = max, scale = scale, paused = isPaused(paused) }
    update(value)
end

-- Pick up a dive already under way after a reload, a loading screen or
-- turning the option on underwater.
local function resume()
    clear()
    for i = 1, 3 do
        local ok, name, _, max, scale, paused = pcall(GetMirrorTimerInfo, i)
        if ok and not secret(name) and name == "BREATH" then return start(progress(), max, scale, paused) end
    end
end

local function onEvent(_, event, name, ...)
    if event == "PLAYER_ENTERING_WORLD" then
        resume()
    elseif event == "PLAYER_LEAVING_WORLD" or event == "PLAYER_DEAD" then
        clear()
    elseif secret(name) or name ~= "BREATH" then
        return
    elseif event == "MIRROR_TIMER_START" then
        start(...)
    elseif event == "MIRROR_TIMER_STOP" then
        clear()
    elseif breath then
        local paused = ...
        if secret(paused) then return clear() end
        breath.paused = isPaused(paused)
        update(progress())
    end
end

function T.SetBreath(enabled)
    T.breathEnabled = enabled
    if not enabled or blocked or not GetMirrorTimerInfo or not GetMirrorTimerProgress
        or not C_Timer or not C_Timer.NewTimer then return disable() end
    if T.breathActive then return end
    events:SetScript("OnEvent", E.Diagnostics.Guard(T, "breath", nil, onEvent, suspend))
    for _, event in ipairs({ "MIRROR_TIMER_START", "MIRROR_TIMER_PAUSE", "MIRROR_TIMER_STOP",
        "PLAYER_ENTERING_WORLD", "PLAYER_LEAVING_WORLD", "PLAYER_DEAD" }) do
        if not E.Listen(events, event) then return disable() end
    end
    T.breathActive = true
    resume()
end
