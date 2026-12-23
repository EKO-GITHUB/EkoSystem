-- The native minimap as both clients drive it. The world is 1000 by 500 yards
-- and the 200-unit minimap shows 100 yards each way, one unit per yard.
return function(s, M)
    local g = s.env
    local mini, tip = g.Minimap, g.GameTooltip
    s.yards, s.rotates, s.ignored, s.facing = 100, false, false, 0
    s.cursorX, s.cursorY = 0, 0
    g.C_Minimap = {
        GetViewRadius = function() return s.yards end,
        IsRotateMinimapIgnored = function() return s.ignored end,
    }
    g.GetCVarBool = function(name) if name == "rotateMinimap" then return s.rotates end end
    g.GetPlayerFacing = function() return s.facing end
    -- Native clicks compare the cursor with the center in the same way.
    g.GetCursorPosition = function() return (500+s.cursorX)*0.75, (300+s.cursorY)*0.75 end

    local setText = tip.SetText
    function tip:SetText(text) self.lines = { text } setText(self, text) end
    function tip:AddLine(text) self.lines[#self.lines+1] = text end
    function tip:SetOwner(owner, anchor)
        self.owner, self.anchor, self.lines = owner, anchor, {}
        self:Hide()
    end
    function g.Minimap_OnUpdate()
        tip:SetOwner(g.UIParent, "ANCHOR_CURSOR")
        if s.blip then
            tip:SetText(s.blip)
            tip:Show()
        end
    end

    local t = {}
    function t.layer()
        for _, child in ipairs(mini.children) do
            if child.handlers.OnEvent then return child end
        end
    end
    -- How many symbols are visible, and their frames.
    function t.icons()
        local list, count = {}, 0
        local layer = t.layer()
        for _, frame in ipairs(layer and layer.children or {}) do
            if frame:IsVisible() then
                count = count+1
                list[count] = frame
            end
        end
        return count, list
    end
    function t.at(x, y)
        local _, list = t.icons()
        for _, frame in ipairs(list) do
            if math.abs(frame.point[4]-x) < 0.01 and math.abs(frame.point[5]-y) < 0.01 then return frame end
        end
    end
    function t.tick(dt)
        local layer = t.layer()
        if layer.handlers.OnUpdate and layer:IsVisible() then layer.handlers.OnUpdate(layer, dt or 0.1) end
    end
    function t.hover(x, y)
        s.cursorX, s.cursorY = x, y
        g.Minimap_OnUpdate(mini)
        return tip:IsShown() and table.concat(tip.lines, "\n") or nil
    end
    return t
end
