local _, E = ...

-- WoW loads each addon's Bindings.xml and owns assignment and dispatch.
-- Publish the labels before ADDON_LOADED so Settings can index them immediately.
BINDING_HEADER_EKOSYSTEM = E.L.title
BINDING_NAME_EKOSYSTEM_SETTINGS = E.L.bindSettings
E.Bindings = {}

function E.KeyBinding(action, module)
    local function invoke()
        if not GetCurrentKeyBoardFocus or not InCombatLockdown then return end
        local combat = InCombatLockdown()
        if (issecretvalue and issecretvalue(combat)) or combat then return end
        local focus = GetCurrentKeyBoardFocus()
        if (issecretvalue and issecretvalue(focus)) or focus ~= nil then return end
        action()
    end
    return function()
        if not action or not E.context or (module and (module.failed or not module.settings)) then return end
        local ok = E.Diagnostics.Call(module and module.name or "EkoSystem", "binding", "OnKeyDown", invoke)
        if not ok then
            -- A restricted or failed action must leave the other bindings usable.
            action = nil
        end
    end
end

E.Bindings.ToggleSettings = E.KeyBinding(E.Toggle)
