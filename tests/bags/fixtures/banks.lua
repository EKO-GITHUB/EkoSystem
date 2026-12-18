-- Match the two bank templates and the load-on-demand guild window.
return function(s, forever)
    local g = s.env
    local bank = g.BankFrame
    local function child(parent, name)
        local f = g.CreateFrame("Frame", nil, parent)
        parent[name] = f
        return f
    end
    local function slot(parent)
        local button = g.CreateFrame("ItemButton", nil, parent)
        button:SetSize(37, 37)
        button.Count = button:CreateFontString()
        button.icon = button:CreateTexture()
        button.searchOverlay = button:CreateTexture()
        button.searchOverlay:Hide()
        button:SetScript("OnClick", function(self) s.clicked = self end)
        button:SetScript("OnReceiveDrag", function(self) s.dropped = self end)
        return button
    end
    local types = g.Enum.PlayerInteractionType
    types.Banker, types.GuildBanker, types.CharacterBanker, types.AccountBanker = 8, 10, 67, 68
    function g.C_PlayerInteractionManager.IsInteractingWithNpcOfType(id)
        return id == s.interaction
    end
    g.C_Bank = {
        CanViewBank = function() return not s.unavailable end,
        FetchBankLockedReason = function() return s.locked end,
    }
    bank.Background, bank.Bg, bank.TopTileStreaks = bank:CreateTexture(), bank:CreateTexture(), bank:CreateTexture()
    bank.Background:SetAlpha(0.7)
    child(bank, "NineSlice")
    child(bank, "BankItemSearchBox")
    local panel = child(bank, "BankPanel")
    child(panel, "NineSlice")
    child(panel, "EdgeShadows")
    child(panel, "PurchasePrompt"):Hide()
    child(panel, "LockPrompt"):Hide()
    if forever then
        bank.BagText, bank.BagCost = bank:CreateFontString(), bank:CreateFontString()
        child(panel, "PurchaseButton")
    else
        child(panel, "AutoDepositFrame")
        child(bank, "TabSystem")
    end
    panel.pool, panel.items = {}, {}
    function panel:GetActiveBankType() return self.kind or 0 end
    function panel:EnumerateValidItems()
        local index = self.size+1
        return function()
            index = index-1
            if index > 0 then return self.pool[index] end
        end
    end
    function panel:RefreshAllItemsForSelectedTab()
        for button in self:EnumerateValidItems() do button.icon:SetShown(self.items[button.index]) end
    end
    local function release()
        for _, button in ipairs(panel.pool) do
            button:Hide()
            button:ClearAllPoints()
        end
        panel.size = 0
    end
    function panel:SetItemDisplayEnabled(show)
        if not show then release() end
    end
    function panel:GenerateItemSlotsForSelectedTab(size, firstBag)
        release()
        self.size = size
        local height = forever and 460 + math.max(0, math.ceil(size/8)-6)*47 or 460
        self:SetSize(forever and 480 or 738, height)
        bank:SetSize(self:GetWidth(), height)
        for i = 1, size do
            local button = self.pool[i] or slot(self)
            self.pool[i] = button
            button.index = i
            button.tab = (firstBag or 6) + (forever and math.floor((i-1)/16) or 0)
            button.slot = forever and (i-1)%16+1 or i
            function button:GetBankTabID() return self.tab end
            function button:GetContainerSlotID() return self.slot end
            if i == 1 then
                button:SetPoint("TOPLEFT", self, "TOPLEFT", forever and 47 or 26, -63)
            elseif forever and (i-1)%8 == 0 then
                button:SetPoint("TOPLEFT", self.pool[i-8], "BOTTOMLEFT", 0, -10)
            elseif not forever and (i-1)%7 == 0 then
                button:SetPoint("TOPLEFT", self.pool[i-7], "TOPRIGHT", 8, 0)
            elseif forever then
                button:SetPoint("TOPLEFT", self.pool[i-1], "TOPRIGHT", 13, 0)
            else
                button:SetPoint("TOPLEFT", self.pool[i-1], "BOTTOMLEFT", 0, -10)
            end
            button.native = button.point
            button.icon:SetShown(self.items[i])
            button:Show()
        end
    end
    panel:GenerateItemSlotsForSelectedTab(24)

    local function loadGuild()
        local frame = g.CreateFrame("Frame", "GuildBankFrame", g.UIParent)
        frame:Hide()
        frame:SetSize(750, 428)
        frame.RedMarbleBG, frame.BlackBG = frame:CreateTexture(), frame:CreateTexture()
        frame.mode, frame.tab, frame.Columns, frame.items = "bank", 1, {}, {}
        frame.view, frame.deposit, frame.withdrawals = true, true, 10
        g.GetCurrentGuildBankTab = function() return frame.tab end
        g.GetGuildBankTabInfo = function(tab)
            assert(tab == frame.tab)
            return "Vault", 42, frame.view, frame.deposit, frame.withdrawals
        end
        for _, name in ipairs({ "Log", "Info", "BuyInfo", "WithdrawButton", "DepositButton", "TabTitle" }) do
            child(frame, name)
        end
        for i = 1, 7 do
            local column = child(frame, "Column"..i)
            frame.Columns[i] = column
            column.Buttons, column.Background = {}, column:CreateTexture()
            for n = 1, 14 do
                local b = slot(column)
                column.Buttons[n], b.id = b, (i-1)*14+n
                if n == 1 then
                    b:SetPoint("TOPLEFT", column, "TOPLEFT", 7, -3)
                elseif n == 8 then
                    b:SetPoint("TOPLEFT", column.Buttons[1], "TOPRIGHT", 12, 0)
                else
                    b:SetPoint("TOPLEFT", column.Buttons[n-1], "BOTTOMLEFT", 0, -7)
                end
                b.native = b.point
            end
        end
        function frame:Update()
            self.Log:SetShown(self.mode == "log" or self.mode == "moneylog")
            self.Info:SetShown(self.mode == "tabinfo")
            self.BuyInfo:SetShown(self.buying)
            for _, column in ipairs(self.Columns) do
                column:SetShown(self.mode == "bank" and not self.noViewableTabs and not self.buying)
                for _, button in ipairs(column.Buttons) do button.icon:SetShown(self.items[button.id]) end
            end
        end
        frame:SetScript("OnShow", function(self) self:Update() end)
        s.fire("ADDON_LOADED", "Blizzard_GuildBankUI")
        return frame
    end
    return bank, panel, loadGuild
end
