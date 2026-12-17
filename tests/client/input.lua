return function(s)
    local env = s.env
    env.GetMouseFoci = function() return { s.mouseFocus } end
    env.GetCurrentKeyBoardFocus = function() return s.typing end
    env.IsAltKeyDown = function() return s.alt or false end
    env.IsControlKeyDown = function() return s.ctrl or false end
    env.IsShiftKeyDown = function() return s.shift or false end
    env.IsMetaKeyDown = function() return s.meta or false end
    env.IsKeyPressIgnoredForBinding = function(key)
        return key == "UNKNOWN" or key:match("^[LR]SHIFT$") or key:match("^[LR]CTRL$")
            or key:match("^[LR]ALT$") or key:match("^[LR]META$")
    end
    s.bindings, s.overrides = {}, {}
    env.GetBindingAction = function(key, overrides)
        return (overrides and s.overrides[key]) or s.bindings[key] or ""
    end

    function s.key(key, repeats)
        local f = s.keyboard
        if not f or not f:IsVisible() then return end
        assert(f.propagates, "keyboard input was captured")
        for i = 1, repeats or 1 do f.handlers.OnKeyDown(f, key) end
        f.handlers.OnKeyUp(f, key)
    end

    -- Mouse down raises the nearest toplevel, including clicks on its children.
    function s.mouseDown(frame, button)
        s.mouseFocus = frame
        s.fire("GLOBAL_MOUSE_DOWN", button or "LeftButton")
        local root = frame
        while root and not root:IsToplevel() do root = root:GetParent() end
        if root then
            local level = 0
            for _, f in ipairs(s.frames) do
                if f:IsToplevel() or f == env.ContainerFrameCombinedBags then
                    level = math.max(level, f:GetFrameLevel())
                end
            end
            root:SetFrameLevel(level+1)
        end
        if frame.handlers.OnMouseDown then frame.handlers.OnMouseDown(frame, button or "LeftButton") end
    end

    function s.button(label)
        for _, f in ipairs(s.frames) do
            if f.kind == "Button" and f:IsVisible() and f.label and f.label.text == label then return f end
        end
        error("Missing button " .. label)
    end
    function s.click(label)
        local f = s.button(label)
        assert(f:IsEnabled(), label)
        f.handlers.OnClick(f)
    end
end
