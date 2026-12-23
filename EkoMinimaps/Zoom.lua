local _, M = ...
local read, available = M.read, M.available
local Z = M.feature("zoom")
M.zoom = Z
local timer

function Z.supported()
    return available(Minimap) and type(Minimap.SetZoom) == "function" and type(Minimap.GetZoom) == "function"
        and C_Timer ~= nil and C_Timer.NewTimer ~= nil
end

local function cancel()
    if timer then timer:Cancel() end
    timer = nil
end

local function zoomed()
    local level = read(Minimap.GetZoom, Minimap)
    return type(level) == "number" and level > 0
end

local widen = M.guard(Z, "After", function()
    timer = nil
    if not Z.delay or not zoomed() then return end
    Minimap:SetZoom(0)
    -- The wheel clicks these buttons. Blizzard disables + at the closest
    -- view, so follow its own rule or the wheel could not zoom in again.
    if available(Minimap.ZoomIn) then Minimap.ZoomIn:SetEnabled(true) end
    if available(Minimap.ZoomOut) then Minimap.ZoomOut:SetEnabled(false) end
end)

local function changed()
    if not Z.delay then return end
    cancel()
    if zoomed() then timer = C_Timer.NewTimer(Z.delay, widen) end
end

function Z.apply(delay)
    if delay ~= 5 and delay ~= 10 and delay ~= 20 or not Z.supported() then return Z.stop() end
    if Z.delay == delay then return end
    Z.delay = delay
    if not Z.hooked then
        Z.hooked = true
        hooksecurefunc(Minimap, "SetZoom", M.guard(Z, "SetZoom", changed))
    end
    M.listen(Z, { "MINIMAP_UPDATE_ZOOM" }, changed)
    changed()
end

function Z.stop()
    Z.delay = nil
    if Z.events then Z.events:UnregisterAllEvents() end
    cancel()
end
