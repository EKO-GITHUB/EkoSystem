local _, T = ...
local E, L = EkoSystem, T.L
local read, secret = T.read, T.secret
local events = CreateFrame("Frame")
local session, recent, pending, timeout, trip
local saved, leaving
local hooked, blocked
T.events = events

local function stop()
    if timeout then timeout:Cancel() end
    timeout, pending, trip = nil, nil, nil
    saved, leaving = nil, nil
    events:SetScript("OnUpdate", nil)
    if T.bar then T.bar:Hide() end
end

local function disable()
    T.active, session, recent = false, nil, nil
    events:UnregisterAllEvents()
    stop()
    T.CancelSample()
end

local function suspend()
    blocked = true
    disable()
end

local function guard(event, fn)
    return E.Diagnostics.Guard(T, "flightPaths", event, fn, suspend)
end

local function visible(frame)
    return not secret(frame) and type(frame) == "table" and read(frame.IsForbidden, frame) == false
        and read(frame.IsVisible, frame) == true
end

-- Both native maps finish their hover tooltip with GameTooltip:Show().
-- Read the live owner each time, since FlightMap recycles pins across layers.
local function destination(owner)
    if not visible(owner) then return end
    if visible(TaxiFrame) then
        local slot = read(owner.GetID, owner)
        if T.id(slot) and owner == _G["TaxiButton"..slot] then return slot end
    elseif visible(FlightMapFrame) then
        local data = owner.taxiNodeData
        if secret(data) or type(data) ~= "table" or secret(data.state)
            or not Enum.FlightPathState or data.state ~= Enum.FlightPathState.Reachable
            or secret(data.isMapLayerTransition) or data.isMapLayerTransition then return end
        local provider = owner.owner
        if secret(provider) or type(provider) ~= "table" or not T.id(data.slotIndex) then return end
        local pins = provider.slotIndexToPin
        if not secret(pins) and type(pins) == "table" and not secret(pins[data.slotIndex]) and pins[data.slotIndex] == owner then
            return data.slotIndex, read(FlightMapFrame.GetMapID, FlightMapFrame)
        end
    end
end

local function hover(tip)
    if not session or not visible(tip) then return end
    local slot, layer = destination(read(tip.GetOwner, tip))
    if not slot then return end
    if not session.map or session.layer ~= layer then
        session.map, session.layer = T.Map(layer), layer
    end
    local route = T.Route(session.map, slot)
    session.last = route
    if route then
        local color = E.Widgets.accent
        tip:AddLine(route.seconds and L.estimate:format(T.Time(route.seconds)) or L.unknown,
            color[1], color[2], color[3], true)
        tip:Show()
    end
end

local function coordinate(value)
    return not secret(value) and type(value) == "number" and math.abs(value) < math.huge
end

-- A teleport or a correction can look like a fast flight. For unusual
-- speeds, require two similar velocities in a row.
local function measuredSpeed(vx, vy, lastVX, lastVY)
    local value = math.sqrt(vx*vx + vy*vy)
    if not T.number(value) then return end
    if value <= 200 then return math.floor(value + 0.5) end
    if lastVX then
        local dx, dy = vx-lastVX, vy-lastVY
        if dx*dx + dy*dy <= (value/4)^2 then return math.floor(value + 0.5), vx, vy end
    end
    return nil, vx, vy
end

-- UnitPosition gives signed world yards. Its third result is a placeholder
-- for altitude. Compare only horizontal movement within one world, including
-- map 0 (Eastern Kingdoms). A bad sample breaks the pair.
local function speed(trip, elapsed)
    if trip.noPosition then return end
    local dt = trip.sampled and elapsed - trip.sampled
    if dt and dt >= 0 and dt < 0.5 then return trip.speed end
    local lastVX, lastVY = trip.fastVX, trip.fastVY
    trip.sampled, trip.speed, trip.fastVX, trip.fastVY = elapsed, nil, nil, nil
    local ok, x, y, z, map = pcall(UnitPosition, "player")
    if not ok then
        trip.noPosition = true
        return
    end
    if not coordinate(x) or not coordinate(y) or not coordinate(z) or not T.number(map) or map % 1 ~= 0 then
        trip.map = nil
        return
    end
    if dt and dt > 0 and dt <= 1.5 and map == trip.map then
        local vx, vy = (x-trip.x)/dt, (y-trip.y)/dt
        trip.speed, trip.fastVX, trip.fastVY = measuredSpeed(vx, vy, lastVX, lastVY)
    end
    trip.x, trip.y, trip.map = x, y, map
    return trip.speed
end

-- Control and mount events may precede the taxi flag, including after a
-- reload. Give the flag the same bounded wait in both cases.
local function update(returned)
    local riding, now = read(UnitOnTaxi, "player"), read(GetTime)
    if type(riding) ~= "boolean" or not T.number(now) then return stop() end
    if pending then
        if now >= pending.expires then return stop() end
        if not riding then
            if not timeout then
                timeout = C_Timer.NewTimer(0.1, guard("Takeoff", function()
                    timeout = nil
                    update()
                end))
            end
            return
        end
        if timeout then timeout:Cancel() end
        trip = { route = pending, started = pending.started or now, noPosition = type(UnitPosition) ~= "function" }
        pending, timeout = nil, nil
        T.CancelSample()
        local tick = guard("OnUpdate", update)
        events:SetScript("OnUpdate", function(_, elapsed)
            trip.delay = (trip.delay or 0) + elapsed
            if trip.delay >= 0.1 then
                trip.delay = 0
                tick()
            end
        end)
    end
    if not trip then return end
    if returned then trip.returned = now end
    local elapsed = now - trip.started
    if not riding then
        -- The flag and PLAYER_CONTROL_GAINED may arrive in either order.
        -- Hide immediately, but allow a short gap to confirm the observation.
        if trip.returned and now - trip.returned < 0.5 then
            -- Only uninterrupted flights carry a route key for learning.
            if trip.route.key then T.Record(trip.route, trip.duration or elapsed) end
            stop()
        elseif not trip.duration then
            trip.duration = elapsed
            events:SetScript("OnUpdate", nil)
            T.bar:Hide()
            timeout = C_Timer.NewTimer(0.5, guard("Landing", stop))
        end
    elseif trip.duration or elapsed < 0 or elapsed >= 3600 then
        stop()
    else
        local current = speed(trip, elapsed)
        if trip then T.Display(trip.route, elapsed, current) end
    end
end

local function selected(slot)
    if not T.active or not T.id(slot) or trip then return end
    stop()
    local route
    if session then
        route = T.Route(session.map or T.Map(), slot)
        if not route and session.last and session.last.slot == slot then route = session.last end
    elseif recent and recent.slot == slot then
        -- TAXIMAP_CLOSED can fire synchronously inside TakeTaxiNode. Accept
        -- only the hovered destination of that dispatch, never a later click.
        route = recent
    end
    recent = nil
    local now = read(GetTime)
    if not route or not T.active or not T.number(now) then return end
    pending = route
    pending.expires = now + 5
    update()
end

-- The taxi flag can already be unavailable at shutdown. Only a confirmed,
-- still active trip qualifies. Keep speed samples and route keys in memory.
local function snapshot()
    if not trip or trip.duration then return end
    local character = E.context.keys.character
    local now, server = read(GetTime), read(GetServerTime)
    if type(character) ~= "string" or character == "" or not T.number(now) or not T.id(server)
        or (trip.returned and now - trip.returned < 0.5) then return end
    local elapsed = now - trip.started
    if elapsed < 0 or elapsed >= 3600 then return end
    return { character = character, savedAt = server, elapsed = elapsed,
        name = trip.route.name, seconds = trip.route.seconds }
end

local function resume(flight, initial, reloading)
    if secret(initial) or secret(reloading) or initial ~= false or reloading ~= true
        or secret(flight) or type(flight) ~= "table" or (issecrettable and issecrettable(flight)) then return end
    if secret(flight.character) or type(flight.character) ~= "string" or flight.character == ""
        or flight.character ~= E.context.keys.character then return end
    local name, seconds = flight.name, flight.seconds
    if secret(name) or type(name) ~= "string" or name == "" or name:find("[%c|]") then return end
    if secret(seconds) or (seconds ~= nil and (not T.id(seconds) or seconds >= 3600)) then return end
    if not T.id(flight.savedAt) or not T.number(flight.elapsed) then return end
    local now, server = read(GetTime), read(GetServerTime)
    if not T.number(now) or not T.id(server) then return end
    local age = server - flight.savedAt
    if age < 0 or age > 300 or flight.elapsed + age >= 3600 then return end
    pending = { name = name, seconds = seconds, started = now - flight.elapsed - age, expires = now + 5 }
    update()
end

local function onEvent(_, event, name, action)
    if event == "TAXIMAP_OPENED" then
        stop()
        session, recent = {}, nil
    elseif event == "TAXIMAP_CLOSED" then
        if session then
            recent, session = session.last, nil
            C_Timer.After(0, function() recent = nil end)
        end
    elseif event == "PLAYER_CONTROL_GAINED" then
        if trip then
            update(true)
        elseif pending then
            stop()
        end
    elseif event == "PLAYER_CONTROL_LOST" or event == "PLAYER_MOUNT_DISPLAY_CHANGED" then
        if pending then update() end
    elseif event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" then
        if T.bar then T.bar.dirty = true end
    elseif event == "PLAYER_ENTERING_WORLD" then
        local flight = saved
        saved, leaving = nil, nil
        resume(flight, name, action)
    elseif event == "PLAYER_LEAVING_WORLD" then
        -- A zone change can look like a reload until PLAYER_LOGOUT follows.
        local flight = snapshot()
        session, recent = nil, nil
        stop()
        leaving = flight
    elseif event == "PLAYER_LOGOUT" or event == "PLAYER_DEAD" then
        if event == "PLAYER_LOGOUT" then E.db.flightResume = leaving or snapshot() end
        session, recent = nil, nil
        stop()
    elseif (event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN")
        and not secret(name) and name == T.name and not T.IsServiceAction(action) and not T.RankAction(action) then
        suspend()
    end
end

local function available()
    return not blocked and GameTooltip and GameTooltip.GetOwner and GameTooltip.HookScript and GameTooltip.AddLine
        and hooksecurefunc and TakeTaxiNode and TaxiRequestEarlyLanding and UnitOnTaxi
        and GetNumRoutes and TaxiGetNodeSlot and GetTime and C_Timer and C_Timer.NewTimer and C_Timer.After
end

local function enable()
    if not available() then return disable() end
    if not hooked then
        local guardedHover = guard("Tooltip", hover)
        GameTooltip:HookScript("OnShow", function(tip)
            if session then guardedHover(tip) end
        end)
        hooksecurefunc("TakeTaxiNode", guard("TakeTaxiNode", selected))
        hooksecurefunc("TaxiRequestEarlyLanding", guard("TaxiRequestEarlyLanding", function()
            if T.active then stop() end
        end))
        hooked = true
    end
    events:SetScript("OnEvent", guard(nil, onEvent))
    for _, event in ipairs({
        "TAXIMAP_OPENED", "TAXIMAP_CLOSED", "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED",
        "PLAYER_MOUNT_DISPLAY_CHANGED", "PLAYER_DEAD", "PLAYER_LEAVING_WORLD",
        "PLAYER_LOGOUT", "PLAYER_ENTERING_WORLD",
        "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN",
    }) do
        if not E.Listen(events, event) then return disable() end
    end
    T.active = true
    if visible(TaxiFrame) or visible(FlightMapFrame) then session = {} end
end

function T.SetFlights(enabled)
    if T.enabled == nil then
        saved, E.db.flightResume = E.db.flightResume, nil
    end
    T.enabled = enabled
    if not enabled then return disable() end
    T.CancelSample()
    if not T.active then enable() end
    if T.bar then T.bar.dirty = true end
end
