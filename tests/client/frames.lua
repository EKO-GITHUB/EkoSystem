local function noop() end

return function(s)
    local env = s.env
    s.frames = {}

    local Frame = {}
    Frame.__index = Frame

    local function transition(f, before)
        local now = f:IsVisible()
        if now == before then return end
        local cb = f.handlers[now and "OnShow" or "OnHide"]
        if cb then cb(f) end
        for _, child in ipairs(f.children) do transition(child, before and child.shown) end
    end
    function Frame:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
    function Frame:IsShown() return self.shown end
    function Frame:SetShown(value)
        local before = self:IsVisible()
        self.shown = not not value
        transition(self, before)
    end
    function Frame:Show() self:SetShown(true) end
    function Frame:Hide() self:SetShown(false) end
    function Frame:SetScript(key, fn) self.handlers[key] = fn end
    function Frame:RegisterForClicks(...) self.clicks = { ... } end
    function Frame:RegisterEvent(event) self.events[event] = true end
    function Frame:UnregisterEvent(event) self.events[event] = nil end
    function Frame:UnregisterAllEvents() self.events = {} end
    function Frame:IsEnabled() return self.enabled end
    function Frame:SetEnabled(value) self.enabled = value end
    function Frame:SetMotionScriptsWhileDisabled(value) self.motionWhileDisabled = value end

    function Frame:SetOrientation(direction) self.direction = direction end
    function Frame:SetThumbTexture(texture) self.knob = texture end
    function Frame:SetMinMaxValues(low, high) self.min, self.max = low, high end
    function Frame:SetValueStep(step) self.step = step end
    function Frame:SetObeyStepOnDrag(obey) self.obey = obey end
    function Frame:GetValue() return self.position end
    function Frame:SetValue(position)
        if self.obey then position = math.floor(position/self.step+0.5)*self.step end
        self.position = math.min(self.max, math.max(self.min, position))
        if self.handlers.OnValueChanged then self.handlers.OnValueChanged(self, self.position) end
    end

    function Frame:GetID() return self.id end
    function Frame:SetID(id) self.id = id end
    function Frame:GetWidth() return self.width or 1920 end
    function Frame:GetHeight() return self.height or 1080 end
    function Frame:SetSize(w, h)
        if self.width == w and self.height == h then return end
        self.width, self.height = w, h
        if self.handlers.OnSizeChanged then self.handlers.OnSizeChanged(self, w, h) end
    end
    function Frame:SetPoint(...)
        self.point, self.points = { ... }, self.points or {}
        self.points[self.point[1]] = self.point
    end
    function Frame:SetAllPoints(relative) self.allPoints = relative or self.parent end
    function Frame:ClearAllPoints() self.point, self.points, self.allPoints, self.invalidRect = nil, nil, nil, nil end
    function Frame:GetNumPoints() return self.point and 1 or 0 end
    function Frame:GetPoint()
        if not self.point then return end
        if #self.point == 3 then return self.point[1], self.parent, self.point[1], self.point[2], self.point[3] end
        return unpack(self.point)
    end
    -- Centered dialogs and their left-aligned children. An unresolved
    -- rectangle still has a declared size and point and can be shown.
    function Frame:GetRect()
        if self.invalidRect then return end
        if self.allPoints then return self.allPoints:GetRect() end
        local w, h = self:GetWidth(), self:GetHeight()
        if self == env.UIParent then return 0, 0, w, h end
        -- A scroll child needs no point. It hangs from the top left of its frame.
        if self.scroller then
            local left, bottom, _, height = self.scroller:GetRect()
            if left then return left, bottom+height+(self.scroller.offset or 0)-h, w, h end
            return
        end
        local anchor, relative, edge, x, y = self:GetPoint()
        if anchor == "CENTER" and self.parent == env.UIParent then
            return (self.parent:GetWidth()/self:GetScale()-w)/2, (self.parent:GetHeight()/self:GetScale()-h)/2, w, h
        end
        local corner = (anchor == "TOPRIGHT" or anchor == "BOTTOMRIGHT") and edge == anchor
        if relative ~= self.parent or (edge ~= "TOPLEFT" and edge ~= "LEFT" and not corner) then return end
        local left, bottom, width, height = relative:GetRect()
        if not left then return end
        if corner then return left+width+x-w, anchor == "TOPRIGHT" and bottom+height+y-h or bottom+y, w, h end
        x, y = left+x, bottom+(edge == "LEFT" and height/2 or height)+y
        if anchor == "TOPLEFT" then return x, y-h, w, h end
        if anchor == "LEFT" then return x, y-h/2, w, h end
        if anchor == "BOTTOMLEFT" then return x, y, w, h end
    end
    function Frame:IsRectValid() return self:GetRect() ~= nil end
    function Frame:GetCenter() return 500, 300 end
    function Frame:GetEffectiveScale() return 0.75 * self:GetScale() end
    function Frame:GetScale() return self.scale or 1 end
    function Frame:GetLeft()
        if self.point and self.point[1] == "TOPLEFT" then return self.point[4] end
        return (env.UIParent:GetWidth()-10) / self:GetScale() - self:GetWidth()
    end
    function Frame:GetTop()
        if self.point and self.point[1] == "TOPLEFT" then return env.UIParent:GetHeight()/self:GetScale() + self.point[5] end
        return 85 / self:GetScale() + self:GetHeight()
    end
    function Frame:GetRight() return self:GetLeft() + self:GetWidth() end
    function Frame:GetBottom() return self:GetTop() - self:GetHeight() end

    function Frame:SetVertexColor(...) self.vertex = { ... } end
    function Frame:SetTexCoord(...) self.coords = { ... } end
    function Frame:SetTexture(asset) self.texture = asset return true end
    function Frame:SetText(text)
        assert(text ~= nil)
        self.text = text
        if self.handlers.OnTextChanged then self.handlers.OnTextChanged(self) end
    end
    function Frame:GetText() return self.text or "" end
    function Frame:SetMultiLine(value) self.multiline = value end
    function Frame:SetFocus()
        if s.typing == self then return end
        s.typing = self
        if self.handlers.OnEditFocusGained then self.handlers.OnEditFocusGained(self) end
    end
    function Frame:ClearFocus()
        if s.typing ~= self then return end
        s.typing = nil
        if self.handlers.OnEditFocusLost then self.handlers.OnEditFocusLost(self) end
    end
    function Frame:HighlightText(first, last)
        self.selectedText = self:GetText():sub((first or 0)+1, last or -1)
    end
    function Frame:SetCursorPosition(position) self.cursor = position end
    function Frame:SetScrollChild(child) self.scrollChild, child.scroller = child, self end
    function Frame:SetVerticalScroll(offset) self.offset = offset end
    function Frame:IsTruncated() return self.truncated == true end
    function Frame:SetWordWrap(wrap) self.wordWrap = wrap end
    function Frame:SetNonSpaceWrap(wrap) self.nonSpaceWrap = wrap end
    function Frame:HookScript(key, fn)
        local old = self.handlers[key]
        self.handlers[key] = function(...) if old then old(...) end fn(...) end
    end
    function Frame:CreateLine() return env.CreateFrame("Line", nil, self) end
    function Frame:SetStartPoint(...) self.startPoint = { ... } end
    function Frame:SetEndPoint(...) self.endPoint = { ... } end
    function Frame:GetFont() return self.fontPath or "mock", self.fontSize or 12 end
    function Frame:SetFontHeight(size) self.fontSize = size end
    function Frame:GetLineHeight() return (self.fontSize or 12) + (s.leading or 0) end
    -- An inline texture takes its own width, whatever the font size. Color
    -- codes take none. Pass the width of each line to the callback.
    local function eachLine(self, fn)
        for line in (self:GetText() .. "\n"):gmatch("([^\n]*)\n") do
            local icons = 0
            local text = line:gsub("|T[^|:]+:%d+:(%d+)[^|]*|t", function(width)
                icons = icons + width
                return ""
            end):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
            local _, chars = text:gsub("[^\128-\191]", "")
            fn(chars * self.fontSize * 0.6 + icons)
        end
    end
    function Frame:GetUnboundedStringWidth()
        local widest = 0
        eachLine(self, function(width) widest = math.max(widest, width) end)
        return widest
    end
    function Frame:GetStringHeight()
        local lines = 0
        eachLine(self, function(width) lines = lines + math.max(1, math.ceil(width/self:GetWidth())) end)
        return self.fontSize * lines
    end
    function Frame:GetShadowOffset() return 1, -1 end
    function Frame:GetTextColor()
        if self.fg then return unpack(self.fg) end
        return 1, 1, 1, 1
    end
    function Frame:SetFont(path, size)
        if path == "broken.ttf" then return false end
        self.fontPath, self.fontSize = path, size
        return true
    end
    function Frame:SetShadowOffset(x,y) self.shadow = x+y end

    function Frame:GetFrameLevel() return self.level or (self.parent and self.parent:GetFrameLevel()+1 or 1) end
    function Frame:SetFrameLevel(level)
        local delta = level - self:GetFrameLevel()
        local function shift(frame)
            for _, child in ipairs(frame.children) do
                if child.level then child.level = child.level + delta end
                shift(child)
            end
        end
        if delta ~= 0 then shift(self) end
        self.level = level
    end
    function Frame:GetFrameStrata() return self.strata or (self.parent and self.parent:GetFrameStrata()) or "MEDIUM" end
    function Frame:SetFrameStrata(value) self.strata = value end

    function Frame:IsMouseMotionFocus() return s.mouseFocus == self and not s.covered end
    function Frame:IsToplevel() return self.topLevel == true end
    function Frame:SetToplevel(value) self.topLevel = value end
    function Frame:GetParent() return self.parent end
    function Frame:GetChildren() return unpack(self.children) end
    function Frame:IsForbidden() return self.forbidden == true end
    function Frame:IsProtected() return self.protected == true end
    function Frame:IsAnchoringRestricted() return self.restricted == true end
    function Frame:SetDesaturated(state) self.gray = state end
    function Frame:SetScale(scale) self.scale = scale end
    function Frame:GetAlpha() return self.alpha or 1 end
    function Frame:SetAlpha(alpha) self.alpha = alpha end
    function Frame:EnableMouseWheel(enabled) self.wheel = enabled end
    function Frame:EnableMouse(enabled) self.mouse, self.clicks = enabled, enabled end
    function Frame:SetMouseClickEnabled(enabled) self.clicks = enabled end
    function Frame:IsMouseEnabled() return self.mouse end

    function Frame:CreateTexture(_, layer, _, sublevel)
        local texture = env.CreateFrame("Texture", nil, self)
        texture.layer, texture.sublevel = layer, sublevel
        return texture
    end
    function Frame:SetColorTexture(...) self.color = { ... } end
    function Frame:CreateFontString(_, layer, template)
        local label = env.CreateFrame("FontString", nil, self)
        label.layer, label.fontTemplate = layer, template
        return label
    end
    function Frame:SetTextColor(...) self.fg = { ... } end
    for _, key in ipairs({ "SetFontObject",
        "SetTextInsets", "SetMaxLetters", "SetAutoFocus", "SetJustifyV", "SetThickness",
        "SetJustifyH",
        "SetClampedToScreen", "SetMovable", "StartMoving", "StopMovingOrSizing" }) do Frame[key] = noop end
    function Frame:RegisterForDrag(...) self.dragButtons = { ... } end

    function env.CreateFrame(kind, name, parent)
        local frame = setmetatable({ kind = kind, parent = parent, children = {}, events = {},
            handlers = {}, enabled = true, shown = true }, Frame)
        s.frames[#s.frames+1] = frame
        if parent then parent.children[#parent.children+1] = frame end
        if name then assert(not env[name], name) env[name] = frame end
        return frame
    end
end
