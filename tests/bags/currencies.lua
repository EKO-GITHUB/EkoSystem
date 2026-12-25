return function(newClient, eq)
    local s = newClient()
    local g = s.env
    local host = g.ContainerFrameCombinedBags
    local tracker = g.CreateFrame("Frame", "BackpackTokenFrame", host)
    tracker.Border = g.CreateFrame("Frame", nil, tracker)
    tracker:SetSize(436, 17)
    function tracker:SetHeight(height) self.height = height end
    function tracker:SetIsCombinedInventory(combined) self.isCombined = combined end
    tracker:Hide()
    function host:CalculateExtraHeight() return 28 + (tracker:IsShown() and tracker:GetHeight() or 0) end
    function tracker:UpdateTokenAnchoring()
        for i, button in ipairs(self.Tokens) do
            button:ClearAllPoints()
            button:SetPoint("RIGHT", self, "RIGHT", -17-(i-1)*50, -1)
        end
    end
    local function token(text)
        local b = g.CreateFrame("Button", nil, tracker)
        b:SetSize(50, 12)
        b.Icon = b:CreateTexture()
        b.Icon:SetSize(12, 12)
        b.Icon:SetPoint("RIGHT", b, "RIGHT", 4, 1)
        b.Count = b:CreateFontString()
        b.Count.height = 10
        function b.Count:SetHeight(height) self.height = height end
        function b.Count:GetNumPoints() return 2 end
        function b.Count:GetPoint(index)
            if index == 1 then return "TOPLEFT", b, "TOPLEFT", 0, 0 end
            return unpack(self.point)
        end
        b.Count:SetFont("original", 10)
        b.Count:SetText(text)
        b.Count:SetPoint("RIGHT", b.Icon, "LEFT", 0, 0)
        b:SetScript("OnEnter", function() s.entered = b end)
        b:SetScript("OnClick", function() s.clicked = b end)
        return b
    end
    function tracker:Update(tokens)
        local changed = not self.Tokens or #self.Tokens ~= #tokens
        self.Tokens = tokens
        self:UpdateTokenAnchoring()
        if changed then
            self:SetShown(#tokens > 0)
            host:UpdateFrameSize()
            g.UpdateContainerFrameAnchors()
        end
    end
    tracker.Tokens = {}
    s.addBag(0, 6)
    local core, bags = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    core.Edit(bags, "account", "columns", 6)
    core.Edit(bags, "account", "sort", false)
    host:Show()
    s.tick()
    local emptyHeight = host:GetHeight()
    local a, b = token("48"), token("6")
    tracker:Update({ a, b })
    s.tick()
    eq(tracker.Border:IsShown(), false)
    eq(host:GetHeight(), emptyHeight+28)
    eq(a.Icon:GetWidth(), 18)
    eq(a.Count:GetHeight(), 24)
    eq(a.Count.fontSize, bags.View.panel.count.fontSize)
    eq(a.point[1], "TOPRIGHT")
    eq(a.point[4], -8)
    eq(b.point[4], -92)
    eq(bags.View.panel.sort:IsShown(), true)
    eq(bags.View.panel.count:IsShown(), true)
    a.handlers.OnEnter(a)
    b.handlers.OnClick(b)
    eq(s.entered, a)
    eq(s.clicked, b)

    -- Blizzard recycles buttons and resets their anchors even when the count stays unchanged.
    local c, d = token("1.2M"), token("9,999")
    tracker:Update({ c, a })
    s.tick()
    eq(c.point[4], -8)
    eq(a.point[4], -92)
    eq(c.Count.text, "1.2M")
    tracker:Update({ a, b, c, d })
    s.tick()
    eq(d.point[5], a.point[5]-28)
    eq(host:GetHeight(), emptyHeight+56)
    core.Edit(bags, "account", "columns", 10)
    s.tick()
    eq(d.point[5], a.point[5])
    eq(host:GetHeight(), emptyHeight-30+28)
    tracker:Update({})
    s.tick()
    eq(host:GetHeight(), emptyHeight-30)
    eq(tracker:GetHeight(), 17)
    eq(tracker.Border:IsShown(), true)
    eq(c.Icon:GetWidth(), 12)
    eq(a.Count.fontSize, 10)
    eq(a.Count:GetHeight(), 10)

    -- This tracker is shared with the separate backpack. Leave other owners alone.
    tracker:Update({ a })
    eq(a:GetWidth(), 80)
    tracker.parent = g.UIParent
    tracker:SetIsCombinedInventory(false)
    eq(a:GetWidth(), 50)
    eq(a.Count:GetHeight(), 10)
    eq(tracker.Border:IsShown(), true)
    tracker:Update({ a })
    s.tick()
    eq(tracker.Border:IsShown(), true)
    eq(a.Icon:GetWidth(), 12)
    tracker.parent = host
    g.issecrettable = function(t) return t == tracker.Tokens end
    tracker:Update({ a })
    eq(tracker.Border:IsShown(), true)
    g.issecrettable = nil
    a.Icon.forbidden = true
    tracker:Update({ a })
    eq(a:GetWidth(), 50)
    a.Icon.forbidden = false

    s.combat, a.protected = true, true
    tracker:Update({ a })
    eq(a:GetWidth(), 50)
    a.protected, host.protected = false, true
    tracker:Update({ a })
    eq(a:GetWidth(), 50)
    host.protected, a.Count.restricted = false, true
    tracker:Update({ a })
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(a:GetWidth(), 50)
    eq(tracker.Border:IsShown(), true)
    s.combat, a.Count.restricted = false, false
    s.fire("PLAYER_REGEN_ENABLED")
    s.tick()
    eq(tracker.Border:IsShown(), false)
    eq(a.Icon:GetWidth(), 18)
    core.Widgets.ApplyFont(nil, 20)
    eq(a.Count.fontSize, 19)
    g.CloseAllBags()
    eq(a.Count.fontSize, 10)
    eq(tracker:GetHeight(), 17)
    host:Show()
    s.tick()
    eq(a.Count.fontSize, 19)
    bags:Disable()
    eq(tracker.Border:IsShown(), true)
    eq(tracker:GetHeight(), 17)
    eq(a:GetWidth(), 50)
    eq(a.point[4], -17)
    eq(a.Icon.point[4], 4)
    eq(a.Count.point[4], 0)
    eq(a.Count:GetHeight(), 10)
    eq(a.Count.fontSize, 10)
    tracker:Update({ b })
    s.tick()
    eq(b.point[4], -17)
    eq(#s.errors, 0)
end
