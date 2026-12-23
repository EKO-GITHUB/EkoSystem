local _, B = ...
local E, V = EkoSystem, B.View
local S = {}
B.Shortcut = S

-- WoW's own code must open every bag. Item slots generated from an addon can
-- refuse a later click. This secure button only presses the native bag bar
-- buttons, so one key can still open the reagent bag and keyring too.
local name = "EkoBagsShortcut"
local commands = { TOGGLEBACKPACK = true, OPENALLBAGS = true }
local owner = CreateFrame("Frame")
local backpack = "/click MainMenuBarBackpackButton"
local button, active, failed, changing, holding
local applied, signature = {}, ""

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

local function supported()
    return GetBindingKey and GetBindingAction and SetOverrideBinding and SetOverrideBindingClick
        and ClearOverrideBindings and IsModifiedClick and IsModifierKeyDown and GetCursorInfo
        and MainMenuBarBackpackButton
end

-- A bag button takes whatever is on the cursor, so leave that press to WoW.
local function cursorBusy()
    local kind = GetCursorInfo()
    return secret(kind) or kind ~= nil
end

-- The bag buttons read held modifiers. Shift opens all but the keyring from
-- the backpack button. Any other modifier leaves them without an action.
local function prepare(self)
    if InCombatLockdown() then return end
    local text = backpack
    local open, reagents, keys = V.openState()
    if not open then
        local modified = IsModifierKeyDown()
        modified = secret(modified) or modified
        if reagents and not modified and CharacterReagentBag0Slot then
            text = text .. "\n/click CharacterReagentBag0Slot"
        end
        if keys and KeyRingButton and (not modified or IsModifiedClick("OPENALLBAGS")) then
            text = text .. "\n/click KeyRingButton"
        end
    end
    self:SetAttribute("macrotext", cursorBusy() and "" or text)
end

local function create()
    button = E.Widgets.SecureKey(name, backpack, E.Diagnostics.Guard(B, "shortcut", "PreClick", prepare, S.fail))
end

-- Trust only the saved assignment. A temporary one must never renew itself.
local function assigned()
    local keys, seen = {}, {}
    local function add(key)
        if secret(key) or type(key) ~= "string" or seen[key] then return end
        seen[key] = true
        local action = GetBindingAction(key)
        if not secret(action) and commands[action] then keys[#keys+1] = { key = key, action = action } end
    end
    for command in pairs(commands) do
        for _, key in ipairs({ GetBindingKey(command) }) do add(key) end
    end
    for key in pairs(applied) do add(key) end
    table.sort(keys, function(a, b) return a.key < b.key end)
    return keys
end

-- Every override is temporary and belongs to our frame. WoW drops them on
-- reload and keeps the player's saved bindings untouched.
local function refresh(native)
    if changing or InCombatLockdown() then return end
    local plan, parts = {}, {}
    if active and supported() and not V.gamepad() then
        holding = cursorBusy()
        for _, entry in ipairs(assigned()) do
            local press = not native and not holding and not entry.key:find("^%u+%-.")
            if press or entry.action ~= "OPENALLBAGS" then
                plan[#plan+1] = { key = entry.key, press = press }
                parts[#parts+1] = entry.key .. (press and "\1" or "\2")
            end
        end
    end
    local wanted = table.concat(parts, "\n")
    if wanted == signature then return end
    if #plan > 0 and not button then create() end
    -- Changing a binding announces itself before the call returns.
    changing = true
    ClearOverrideBindings(owner)
    applied, signature = {}, wanted
    for _, entry in ipairs(plan) do
        if entry.press then
            SetOverrideBindingClick(owner, false, entry.key, name, "LeftButton")
        else
            SetOverrideBinding(owner, false, entry.key, "OPENALLBAGS")
        end
        applied[entry.key] = true
    end
    changing = nil
end

local function release()
    if InCombatLockdown() then return end
    owner:UnregisterAllEvents()
    changing = nil
    if next(applied) or signature ~= "" then
        applied, signature = {}, ""
        ClearOverrideBindings(owner)
    end
end

function S.fail()
    failed = true
    S.disable()
end

owner:SetScript("OnEvent", E.Diagnostics.Guard(B, "shortcut", nil, function(_, event)
    if not active then release() return end
    if event == "CURSOR_CHANGED" and cursorBusy() == holding then return end
    -- The macro cannot follow the open bags during combat. Fall back to the
    -- native command while bindings can still change.
    refresh(event == "PLAYER_REGEN_DISABLED")
end, S.fail))

function S.enable()
    if failed then return end
    active = true
    for _, event in ipairs({ "UPDATE_BINDINGS", "CURSOR_CHANGED", "GAME_PAD_ACTIVE_CHANGED",
        "INPUT_DEVICE_INTERFACE_TRANSITION", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do E.Listen(owner, event) end
    if not E.Diagnostics.Call(B.name, "shortcut", "Refresh", refresh) then S.fail() end
end

-- Bindings are locked in combat. The events stay on until they are released.
function S.disable()
    active = nil
    release()
end
