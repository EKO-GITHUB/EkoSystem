-- The bag bar, WoW's bindings and the secure button and /click paths used by
-- a key press. Call s.bagBar() before loading an addon to install them.
return function(s)
    local env = s.env
    local frame = getmetatable(env.UIParent).__index

    -- The secure template refuses attribute writes in combat.
    function frame:SetAttribute(key, value)
        assert(not s.combat, "attribute write in combat")
        self.attributes = self.attributes or {}
        self.attributes[key] = value
    end

    local native = {
        TOGGLEBACKPACK = function() env.ToggleBackpack() end,
        OPENALLBAGS = function() env.ToggleAllBags() end,
    }
    local mods = { SHIFT = true, CTRL = true, ALT = true }

    function s.bagBar()
        s.bindingWrites, s.dropped, s.bindingChanges = 0, 0, 0
        for _, key in ipairs({ "SetBinding", "SetBindingClick", "SaveBindings", "LoadBindings" }) do
            env[key] = function() s.bindingWrites = s.bindingWrites+1 end
        end
        env.IsModifierKeyDown = function() return s.held ~= nil end
        env.IsModifiedClick = function(action)
            if action == "OPENALLBAGS" then return s.held == "SHIFT" end
            return s.held ~= nil
        end
        local function slot(name, id)
            env.CreateFrame("ItemButton", name, env.UIParent):SetScript("OnClick", function()
                if s.cursor then s.dropped = s.dropped+1 return end
                if id ~= -1 and env.IsModifiedClick() then
                    if env.IsModifiedClick("OPENALLBAGS") then env.ToggleAllBags() end
                    return
                end
                env.ToggleBag(id)
            end)
        end
        slot("MainMenuBarBackpackButton", 0)
        slot("CharacterReagentBag0Slot", 5)
        if env.ContainerFrame2 then slot("KeyRingButton", -1) end

        -- Assignments change synchronously and are locked in combat.
        local owners = {}
        local function changed()
            s.bindingChanges = s.bindingChanges+1
            assert(s.bindingChanges < 200, "binding update loop")
            s.fire("UPDATE_BINDINGS")
        end
        local function set(owner, key, action)
            assert(not s.combat, "binding change in combat")
            assert(not s.overrides[key], "override set twice")
            s.overrides[key], owners[key] = action, owner
            changed()
        end
        function env.SetOverrideBinding(owner, priority, key, action)
            assert(priority == false)
            set(owner, key, action)
        end
        function env.SetOverrideBindingClick(owner, priority, key, name, mouse)
            assert(priority == false and mouse == "LeftButton" and env[name])
            set(owner, key, "CLICK " .. name)
        end
        function env.ClearOverrideBindings(owner)
            assert(not s.combat, "binding change in combat")
            for key, current in pairs(owners) do
                if current == owner then s.overrides[key], owners[key] = nil, nil end
            end
            changed()
        end
        function env.GetBindingKey(command)
            local keys = {}
            for key, action in pairs(s.bindings) do
                if action == command then keys[#keys+1] = key end
            end
            table.sort(keys)
            return unpack(keys)
        end
        function env.GetBindingAction(key, override)
            return override and s.overrides[key] or s.bindings[key] or ""
        end

        function s.rebind(key, action)
            s.bindings[key] = action
            changed()
        end

        -- An unassigned combination falls back to the plain key.
        function s.press(key, held)
            s.held = held or key:match("^(%u+)%-.")
            assert(not s.held or mods[s.held])
            local action = s.overrides[key] or s.bindings[key]
            local name = action and action:match("^CLICK (.+)")
            if name then
                local button = env[name]
                local values = button.attributes
                assert(button.clicks[1] == "AnyDown" and values.useOnKeyDown and values.type == "macro")
                button.handlers.PreClick(button, "LeftButton", true)
                for target in values.macrotext:gmatch("/click (%w+)") do
                    env[target].handlers.OnClick(env[target], "LeftButton", false)
                end
            elseif native[action] then
                native[action]()
            end
            s.held = nil
        end
    end
end
