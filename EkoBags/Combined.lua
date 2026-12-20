local addon, B = ...
local E = EkoSystem
local Combined, events = {}, CreateFrame("Frame")
B.Combined = Combined
local key = "combinedBags"
local owned, writing, stopped, watching, pending, nativeChoice

local function known(value, expected)
    return not (issecretvalue and issecretvalue(value)) and value == expected
end

local function matches(enabled)
    local manager = ContainerFrameSettingsManager
    local ok, combined = pcall(manager.IsUsingCombinedBags, manager)
    if not ok or not known(combined, enabled) then return false end
    local read, value = pcall(C_CVar.GetCVarBool, key)
    return read and known(value, enabled)
end

local function writable(expected)
    if InCombatLockdown() or not C_CVar or not C_CVar.GetCVarInfo then return false end
    local ok, value, _, _, _, locked, secure, readOnly = pcall(C_CVar.GetCVarInfo, key)
    return ok and known(value, expected) and known(locked, false)
        and known(secure, false) and known(readOnly, false)
end

-- A forbidden write can return normally. Observe only our synchronous request.
local function change(action, ...)
    writing = true
    local ok = E.Diagnostics.Call(addon, "layout", action, C_CVar[action], key, ...)
    writing = nil
    if not ok then stopped = true end
    return not stopped
end

function Combined.release()
    watching, pending = nil, nil
    if owned then
        owned = nil
        -- Remove our temporary layer, never write back a saved preference.
        if not stopped and writable("1") and C_CVar.RemoveTempCVar then
            change("RemoveTempCVar")
        end
    end
    events:UnregisterAllEvents()
end

-- Let Blizzard finish closing and rebuilding the containers first. Never
-- refresh unrelated modules or re-enable a disabled view from queued work.
local sync = E.Diagnostics.Guard(B, "layout", "USE_COMBINED_BAGS_CHANGED", function()
    if not pending or not watching then return end
    if InCombatLockdown() then
        E.Listen(events, "PLAYER_REGEN_ENABLED")
        return
    end
    pending = nil
    B:Apply(B.settings)
    E.Redraw()
end)

events:SetScript("OnEvent", function(_, event, value)
    if event == "PLAYER_LOGOUT" then
        Combined.release()
    elseif event == "PLAYER_REGEN_ENABLED" then
        events:UnregisterEvent(event)
        sync()
    elseif event == "USE_COMBINED_BAGS_CHANGED" then
        if not writing and watching then
            nativeChoice = true
            if not known(value, true) then owned = nil end
            if not pending then
                pending = true
                C_Timer.After(0, sync)
            end
        end
    elseif writing and known(value, addon) then
        stopped = true
    end
end)

function Combined.enable()
    if stopped then return false end
    if not watching then
        for _, event in ipairs({ "USE_COMBINED_BAGS_CHANGED", "PLAYER_LOGOUT",
            "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
            if not E.Listen(events, event) then events:UnregisterAllEvents() return false end
        end
        watching = true
    end
    if matches(true) then return true end
    if nativeChoice or owned or not matches(false) or not writable("0")
        or not C_CVar.SetTempCVar or not C_CVar.RemoveTempCVar then return false end
    -- Let the native setting event configure the container pools. Calling
    -- the manager directly writes addon-owned state into the item click path.
    if not change("SetTempCVar", "1") then Combined.release() return false end
    owned = true
    if matches(true) then return true end
    Combined.release()
    stopped = true
    return false
end
