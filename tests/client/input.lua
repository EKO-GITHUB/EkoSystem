return function(s)
    local env = s.env
    env.GetMouseFoci = function() return { s.mouseFocus } end
    env.GetCurrentKeyBoardFocus = function() return s.typing end
    s.bindings, s.overrides = {}, {}

    function s.key(key)
        local action = s.actions[s.overrides[key] or s.bindings[key]]
        if action then action.run() end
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

    -- The wheel goes to the closest frame under the pointer that accepts it.
    function s.wheel(frame, delta)
        while frame and not frame.wheel do frame = frame:GetParent() end
        if frame then frame.handlers.OnMouseWheel(frame, delta) end
        return frame
    end

    -- Find a settings row by its key, so a new order leaves the tests alone.
    function s.settingRow(module, key)
        for i, opt in ipairs(module.options) do
            if opt.key == key then return env.EkoSystemOptions.rows[module.name][i] end
        end
        error("Missing setting " .. key)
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

    function s.clickButton(button)
        s.mouseDown(button)
        if button.handlers.OnMouseUp then button.handlers.OnMouseUp(button, "LeftButton") end
        button.handlers.OnClick(button, "LeftButton", false)
    end
end
