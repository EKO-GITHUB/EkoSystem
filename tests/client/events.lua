return function(s)
    local env = s.env
    s.timers, s.errors = {}, {}

    function s.fire(event, ...)
        local count = #s.frames
        for i = 1, count do
            local f = s.frames[i]
            if f.events[event] then f.handlers.OnEvent(f, event, ...) end
        end
    end

    function s.tick()
        local batch = s.timers
        s.timers = {}
        for _, fn in ipairs(batch) do fn() end
    end

    env.geterrorhandler = function() return function(err) s.errors[#s.errors+1] = err end end
    env.C_Timer = { After = function(_, fn) s.timers[#s.timers+1] = fn end }
    function env.hooksecurefunc(target, key, hook)
        if type(target) == "string" then target, key, hook = env, target, key end
        local original = assert(target[key])
        target[key] = function(...)
            original(...)
            hook(...)
        end
    end
end
