-- Match the two bank templates and the load-on-demand guild window.
return function(s, forever)
    local g = s.env
    local bank = g.BankFrame
    bank:SetPoint("TOPLEFT", g.UIParent, "TOPLEFT", 16, -96)
    local function child(parent, name, kind)
        local f = g.CreateFrame(kind or "Frame", nil, parent)
        parent[name] = f
        return f
    end
    local function action(parent, name, width, height, text)
        local b = child(parent, name, "Button")
        b:SetSize(width, height)
        if text then
            b.Left, b.Middle, b.Right = b:CreateTexture(), b:CreateTexture(), b:CreateTexture()
            b.Text = b:CreateFontString()
            b.Text:SetText(text)
        else
            b.normal, b.pushed = b:CreateTexture(), b:CreateTexture()
            if name == "CloseButton" then b.disabled = b:CreateTexture() end
        end
        b.highlight = b:CreateTexture()
        function b:GetNormalTexture() return self.normal end
        function b:GetPushedTexture() return self.pushed end
        function b:GetDisabledTexture() return self.disabled end
        function b:GetHighlightTexture() return self.highlight end
        b:SetScript("OnClick", function(self) s.action = self end)
        return b
    end
    local function slot(parent)
        local button = g.CreateFrame("ItemButton", nil, parent)
        button:SetSize(37, 37)
        button.Count = button:CreateFontString()
        button.icon = button:CreateTexture()
        button.Background, button.NormalTexture = button:CreateTexture(), button:CreateTexture()
        button.IconBorder, button.BagIndicator = button:CreateTexture(), button:CreateTexture()
        function button:GetNormalTexture() return self.NormalTexture end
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
    child(bank, "PortraitContainer")
    local title = child(bank, "TitleContainer")
    title.TitleText = title:CreateFontString()
    g.Enum.BankType = { Character = 0, Account = 2 }
    g.BANK, g.ACCOUNT_BANK_PANEL_TITLE = "Banque", "Banque du bataillon"
    title.TitleText:SetText(g.BANK)
    action(bank, "CloseButton", 24, 24):SetPoint("TOPRIGHT", bank, "TOPRIGHT", 1, 0)
    local search = child(bank, "BankItemSearchBox", "EditBox")
    search:SetPoint("TOPRIGHT", bank, "TOPRIGHT", -56, -33)
    search:SetSize(110, 20)
    search.Instructions = search:CreateFontString()
    for _, key in ipairs({ "Left", "Middle", "Right", "searchIcon" }) do search[key] = search:CreateTexture() end
    child(search, "clearButton", "Button")
    search:SetScript("OnTextChanged", function(self) s.bankFilter = self:GetText() end)
    local panel = child(bank, "BankPanel")
    panel:SetSize(forever and 480 or 738, 460)
    bank:SetSize(panel:GetWidth(), panel:GetHeight())
    child(panel, "NineSlice")
    child(panel, "EdgeShadows")
    child(panel, "PurchasePrompt"):Hide()
    child(panel, "LockPrompt"):Hide()
    action(panel, "AutoSortButton", 28, 26):SetPoint("LEFT", search, "RIGHT", 8, -1)
    local money = child(panel, "MoneyFrame")
    money:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -3, 3)
    child(money, "Border")
    child(money, "MoneyDisplay")
    action(money, "WithdrawButton", 105, 21, "Retirer")
    action(money, "DepositButton", 105, 21, "Déposer")
    if forever then
        bank.bankPageTabPool = { active = {} }
        function bank.bankPageTabPool:EnumerateActive() return pairs(self.active) end
        local tab = child(bank, "Page")
        tab:SetSize(48, 46)
        bank.bankPageTabPool.active[tab] = true
        bank.BagText, bank.BagCost = bank:CreateFontString(), bank:CreateFontString()
        bank.BagText:SetText("Emplacements")
        bank.BagCost:SetText("Coût")
        bank.divider = bank:CreateTexture()
        function bank.divider:GetAtlas() return "bank-divider" end
        function bank:GetRegions() return self.Background, self.BagText, self.BagCost, self.divider end
        child(panel, "MoneyDisplay"):SetPoint("TOPLEFT", bank.BagCost, "TOPRIGHT", 8, 0)
        action(panel, "PurchaseButton", 124, 21, "Acheter"):SetPoint("TOPLEFT", panel.MoneyDisplay, "TOPRIGHT", 8, 4)
        bank.itemButtonBagPool = { active = {} }
        function bank.itemButtonBagPool:EnumerateActive() return pairs(self.active) end
        bank.sockets = {}
        for i = 1, 8 do
            local socket = slot(bank)
            socket:SetScale(0.75)
            socket:SetPoint("LEFT", bank, "BOTTOMLEFT", 200 + (i-1)*50, 115)
            socket.DisabledOverlay = socket:CreateTexture()
            bank.sockets[i], bank.itemButtonBagPool.active[socket] = socket, true
        end
    else
        panel.bankTabPool = { active = {} }
        function panel.bankTabPool:EnumerateActive() return pairs(self.active) end
        local tab = child(panel, "Tab")
        tab:SetSize(32, 32)
        panel.bankTabPool.active[tab] = true
        child(panel, "PurchaseTab")
        local menu = child(panel, "TabSettingsMenu")
        menu:Hide()
        menu:SetPoint("TOPLEFT", panel, "TOPRIGHT", 40, 5)
        function menu:IsClampedToScreen() return self.clamped == true end
        function menu:SetClampedToScreen(value) self.clamped = value end
        child(panel, "Header"):SetPoint("TOP", panel, "TOP", 0, -36)
        panel.Header.Text = panel.Header:CreateFontString()
        panel.Header.Text:SetText("Supplies")
        local deposit = child(panel, "AutoDepositFrame")
        deposit:SetPoint("BOTTOM", panel.NineSlice, "BOTTOM", 0, 10)
        action(deposit, "DepositButton", 256, 24, "Déposer les objets")
        child(deposit, "IncludeReagentsCheckbox")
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
        if forever then
            local height = 460 + math.max(0, math.ceil(size/8)-6)*47
            bank:SetSize(self:GetWidth(), height)
            self:SetSize(self:GetWidth(), height)
        end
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
