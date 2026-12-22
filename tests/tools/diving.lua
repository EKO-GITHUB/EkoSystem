-- A breath bar on a simulated clock. Values are milliseconds, as in the
-- client, and move by scale for each elapsed millisecond.
return function(s)
    local g = s.env
    local dive = { now = 0, sounds = {}, timers = {}, starts = 0, paused = 0 }
    g.SOUNDKIT = { RAID_WARNING = 8959 }
    g.PlaySound = function(kit, channel)
        table.insert(dive.sounds, { kit, channel })
        if dive.silent then error("sound unavailable") end
    end
    g.issecretvalue = function(value) return dive.secret ~= nil and value == dive.secret end
    g.C_Timer.NewTimer = function(seconds, fn)
        assert(seconds > 0)
        dive.starts = dive.starts+1
        local timer = { at = dive.now+seconds, fn = fn }
        function timer:Cancel() self.cancelled = true end
        table.insert(dive.timers, timer)
        return timer
    end
    g.GetMirrorTimerInfo = function(i)
        if i == 2 and dive.max then return "BREATH", dive.max, dive.max, dive.scale, dive.paused, "Breath", 0 end
        return "UNKNOWN", 0, 0, 0, 0, "", 0
    end
    g.GetMirrorTimerProgress = function(name)
        if name == "BREATH" then return dive.unreadable or dive.value end
    end
    g.MirrorTimerContainer = g.CreateFrame("Frame", nil, g.UIParent)
    g.MirrorTimerContainer.GetCenter = function() return 960, dive.height or 900 end
    g.MirrorTimerContainer.GetEffectiveScale = g.UIParent.GetEffectiveScale

    function dive.start(value, scale, max)
        dive.value, dive.scale, dive.max, dive.paused = value, scale or -1, max or 60000, 0
        s.fire("MIRROR_TIMER_START", "BREATH", value, dive.max, dive.scale, 0, "Breath")
    end
    function dive.stop()
        dive.max = nil
        s.fire("MIRROR_TIMER_STOP", "BREATH")
    end
    function dive.pause(state)
        dive.paused = state
        s.fire("MIRROR_TIMER_PAUSE", "BREATH", state)
    end
    function dive.pending()
        local count = 0
        for _, timer in ipairs(dive.timers) do if not timer.cancelled then count = count+1 end end
        return count
    end
    function dive.advance(seconds)
        dive.now = dive.now+seconds
        if dive.max and dive.paused == 0 then
            dive.value = math.max(0, math.min(dive.max, dive.value+dive.scale*seconds*1000))
        end
        local due = {}
        for i = #dive.timers, 1, -1 do
            local timer = dive.timers[i]
            if timer.cancelled or timer.at <= dive.now then
                table.remove(dive.timers, i)
                if not timer.cancelled then table.insert(due, timer) end
            end
        end
        for _, timer in ipairs(due) do timer.fn() end
    end
    function dive.load(enable)
        local E = s.load(true)
        local T = s.loadAddon("EkoTools")
        s.fire("PLAYER_LOGIN")
        if enable then E.Edit(T, "account", "breath", true) end
        return E, T
    end
    return dive
end
