local _, E = ...

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

-- Follow BindingUtil's order on both clients. Check each modifier before
-- branching on it, including Meta even on platforms without a Meta key.
local function chord(key)
    local alt, ctrl, shift, meta = IsAltKeyDown(), IsControlKeyDown(), IsShiftKeyDown(), IsMetaKeyDown()
    if secret(alt) or secret(ctrl) or secret(shift) or secret(meta) or type(alt) ~= "boolean"
        or type(ctrl) ~= "boolean" or type(shift) ~= "boolean" or type(meta) ~= "boolean" then return end
    return (alt and "ALT-" or "") .. (ctrl and "CTRL-" or "")
        .. (shift and "SHIFT-" or "") .. (meta and "META-" or "") .. key
end

local function free(key)
    local normal, override = GetBindingAction(key), GetBindingAction(key, true)
    return not secret(normal) and not secret(override) and normal == "" and override == ""
end

-- Capture and gameplay share one listener so the key that commits an edit
-- cannot also trigger it. Never install a binding or change input propagation.
function E.NewShortcut(action, available)
    local shortcut = {}
    local listener, binding, capture, held

    local function keyDown(_, key)
        if secret(key) or type(key) ~= "string" or key == "" or held == key then return end
        local combat = InCombatLockdown()
        if secret(combat) or combat then return end
        local focus = GetCurrentKeyBoardFocus()
        if secret(focus) or focus ~= nil then return end
        if key == "ESCAPE" then
            if capture then capture(nil) end
            return
        end
        local ignored = IsKeyPressIgnoredForBinding(key)
        if secret(ignored) or ignored then return end
        local value = chord(key)
        if not value or (not capture and binding ~= value) then return end
        if capture then
            capture(free(value) and value or false)
        elseif free(value) then
            action()
        end
        -- Committing capture can hide and immediately reopen this listener.
        if capture or binding then held = key end
    end

    local function setup()
        if not (GetCurrentKeyBoardFocus and GetBindingAction and IsKeyPressIgnoredForBinding
            and IsAltKeyDown and IsControlKeyDown and IsShiftKeyDown and IsMetaKeyDown) then return end
        local frame = CreateFrame("Frame", nil, UIParent, "InsecureKeyboardInputPropagatorTemplate")
        frame:Hide()
        local propagates = frame:GetPropagateKeyboardInput()
        if secret(propagates) or not propagates then return end
        -- Blizzard's KeybindListener enables keyboard delivery via SetScript.
        frame:SetScript("OnKeyDown", function(...)
            if not pcall(keyDown, ...) then
                shortcut.failed = true
                shortcut:Disable()
                E.Redraw()
            end
        end)
        frame:SetScript("OnKeyUp", function(_, key)
            if not secret(key) and held == key then held = nil end
        end)
        local enabled = frame:IsKeyboardEnabled()
        if not secret(enabled) and enabled then listener = frame end
    end

    function shortcut:Available()
        if not available() then return false end
        if not listener and not self.failed then
            local combat = InCombatLockdown()
            if secret(combat) or combat then return false end
            local ok = pcall(setup)
            self.failed = not ok or not listener
        end
        return listener ~= nil and not self.failed
    end

    local function update()
        if not capture and not binding then
            held = nil
            if listener then listener:Hide() end
        elseif shortcut:Available() then
            listener:Show()
        end
    end

    function shortcut:Watch(value)
        value = type(value) == "string" and value ~= "" and value or nil
        if binding == value and (not value or listener) then return end
        binding = value
        update()
    end

    function shortcut:Capture(callback)
        capture = callback
        update()
    end

    function shortcut:Disable()
        binding, capture = nil, nil
        update()
    end
    return shortcut
end
