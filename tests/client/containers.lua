return function(s, forever)
    local env = s.env
    local generating

    -- Everything an addon calls runs as that addon, including nested Blizzard
    -- code. A post-hook or script returns to clean execution afterwards.
    s.addonCalls = {}
    local function native(name)
        local level = 2
        local info = debug.getinfo(level, "S")
        while info do
            if info.source:find("Eko%a+/%a+%.lua$") then
                s.addonCalls[#s.addonCalls+1] = name
                return
            end
            level = level+1
            info = debug.getinfo(level, "S")
        end
    end
    local function anchor()
        local nested = generating
        generating = true
        env.UpdateContainerFrameAnchors()
        generating = nested
    end
    local function container(frame, id)
        frame.buttons = {}
        frame.Bg = env.CreateFrame("Frame", nil, frame)
        frame.CloseButton = env.CreateFrame("Button", nil, frame)
        frame:EnableMouse(true)
        function frame:GetBagID() return id end
        function frame:EnumerateValidItems() return ipairs(self.buttons) end
        function frame:UpdateItems()
            for _, button in self:EnumerateValidItems() do button.icon:Show() end
        end
        function frame:UpdateSearchResults() end
        function frame:UpdateItemSlots() end
        function frame:CalculateExtraHeight() return 28 end
        function frame:UpdateFrameSize() self:SetSize(430, 200) end
        function frame:UpdateItemLayout()
            for _, button in ipairs(self.buttons) do button:SetPoint("BOTTOMRIGHT", 0, 0) end
        end
        function frame:UpdateAddSlots()
            if self.AddSlotsButton then self.AddSlotsButton:Show() end
        end
        frame:HookScript("OnHide", anchor)
        return frame
    end

    local host = container(env.ContainerFrameCombinedBags, 0)
    host.MoneyFrame = env.CreateFrame("Frame", nil, host)
    for _, key in ipairs({ "GoldButton", "SilverButton", "CopperButton" }) do
        local coin = env.CreateFrame("Button", nil, host.MoneyFrame)
        host.MoneyFrame[key] = coin
        coin:SetScript("OnClick", function() s.coinClicked = coin end)
        coin:SetScript("OnEnter", function() s.coinEntered = coin end)
    end

    function env.UpdateContainerFrameAnchors()
        assert(not s.combat or generating, "global container layout during combat")
        if host:IsShown() then
            host:ClearAllPoints()
            host:SetPoint("BOTTOMRIGHT", env.UIParent, "BOTTOMRIGHT", -10, 85)
        end
    end

    host.PortraitButton = env.CreateFrame("DropdownButton", nil, host)
    s.forbidden = env.CreateFrame("Button", nil, host)
    s.forbidden.routeToSibling, s.forbidden.forbidden = "PortraitButton", true
    s.titleProxy = env.CreateFrame("Button", nil, host)
    s.titleProxy.routeToSibling = "PortraitButton"
    s.unrelated = env.CreateFrame("Button", nil, host)
    s.unrelated.routeToSibling = "OtherButton"
    host:SetToplevel(true)

    local stack = env.CreateFrame("Frame", "ContainerFrameContainer", env.UIParent)
    stack:SetToplevel(true)
    stack.ContainerFrames = {}
    function env.ContainerFrameUtil_GetItemButtonAndContainer(bag, slot)
        local function find(frame)
            if not frame:IsShown() then return end
            for _, button in frame:EnumerateValidItems() do
                if button:GetBagID() == bag and button:GetID() == slot then return button end
            end
        end
        local button = find(host)
        if button then return button, host end
        for _, frame in ipairs(stack.ContainerFrames) do
            button = find(frame)
            if button then return button, frame end
        end
    end

    function s.separateBag(id)
        local frame = container(env.CreateFrame("Frame", nil, stack), id)
        frame:Hide()
        table.insert(stack.ContainerFrames, frame)
        return frame
    end
    function s.reagentBag()
        container(env.CreateFrame("Frame", "ContainerFrame6", stack), 5):Hide()
        table.insert(stack.ContainerFrames, env.ContainerFrame6)
    end
    if not forever then s.reagentBag() end

    function host:SetSearchBoxPoint(box) box:SetPoint("TOPLEFT", self, "TOPLEFT", 62, -37) end
    local box = env.CreateFrame("EditBox", "BagItemSearchBox", host)
    function host:UpdateSearchBox()
        box:ClearAllPoints()
        self:SetSearchBoxPoint(box)
        box:SetSize(330, box:GetHeight())
    end
    function env.ContainerFrame_GenerateFrame(frame)
        native("ContainerFrame_GenerateFrame")
        for _, button in frame:EnumerateValidItems() do button:Show() end
        frame:Show()
        frame:UpdateFrameSize()
        frame:UpdateItemLayout()
        if frame == host then
            frame:UpdateSearchBox()
            frame:UpdateItems()
        end
        anchor()
    end
    box:SetSize(330, 18)
    host:SetSearchBoxPoint(box)
    box.Instructions = box:CreateFontString()
    box.clearButton = env.CreateFrame("Button", nil, box)
    for _, key in ipairs({ "Left", "Middle", "Right", "searchIcon" }) do box[key] = box:CreateTexture() end
    box:SetScript("OnTextChanged", function(self) s.filter = self:GetText() end)
    env.BagItemAutoSortButton = env.CreateFrame("Button", nil, host)
    env.BagItemAutoSortButton:EnableMouse(true)

    -- The combined paths through Blizzard's ContainerFrame.lua. The backpack
    -- includes the ordinary bags. Reagents and keys use their own containers.
    s.opens = {}
    local function frameFor(id)
        if id == -1 then return env.ContainerFrame2 end
        if id == 5 then return env.ContainerFrame6 end
        return host
    end
    local function size(id)
        return id == -1 and env.GetKeyRingSize and env.GetKeyRingSize() or env.C_Container.GetContainerNumSlots(id)
    end
    function env.IsBagOpen(id)
        local frame = frameFor(id)
        return frame ~= nil and frame:IsShown()
    end
    function env.OpenBag(id)
        native("OpenBag")
        s.opens[id] = (s.opens[id] or 0) + 1
        local frame = frameFor(id)
        if frame and size(id) > 0 and not frame:IsShown() then env.ContainerFrame_GenerateFrame(frame) end
    end
    function env.CloseBag(id)
        local frame = frameFor(id)
        if frame then frame:Hide() end
    end
    function env.OpenBackpack()
        native("OpenBackpack")
        env.OpenBag(0)
    end
    function env.CloseBackpack() host:Hide() end
    function env.ToggleBackpack()
        native("ToggleBackpack")
        if host:IsShown() then host:Hide() else env.OpenBackpack() end
    end
    function env.ToggleBag(id)
        native("ToggleBag")
        if id >= 0 and id < 5 then return env.ToggleBackpack() end
        if id == -1 and not s.showKeys then return end
        local frame = frameFor(id)
        if frame:IsShown() then frame:Hide() else env.ContainerFrame_GenerateFrame(frame) end
    end
    local function openAll()
        env.OpenBackpack()
        env.OpenBag(5)
    end
    function env.OpenAllBags()
        native("OpenAllBags")
        if host:IsShown() or env.IsBagOpen(-1) or env.IsBagOpen(5) then return end
        openAll()
    end
    function env.ToggleAllBags()
        native("ToggleAllBags")
        local open, total = 0, size(5) > 0 and 2 or 1
        for _, id in ipairs({ 0, -1, 5 }) do
            if env.IsBagOpen(id) then
                open = open+1
                if id == 0 then env.CloseBackpack() else env.CloseBag(id) end
            end
        end
        if open < total then openAll() end
    end
    function env.CloseAllBags()
        -- This also resets a marker that the next OpenAllBags reads.
        native("CloseAllBags")
        host:Hide()
        for _, frame in ipairs(stack.ContainerFrames) do frame:Hide() end
    end

    function s.keyring()
        local ring = container(env.CreateFrame("Frame", "ContainerFrame2", stack), -1)
        ring:Hide()
        table.insert(stack.ContainerFrames, 1, ring)
        env.Enum.BagIndex = { Keyring = -1 }
        env.C_ActionBar = { ShouldShowKeyring = function() return s.keysEnabled end }
        env.GetKeyRingSize = function() return #ring.buttons end
        local get = env.C_CVar.GetCVarBool
        env.C_CVar.GetCVarBool = function(key)
            if key == "showKeyring" then return s.showKeys end
            return get(key)
        end
        return ring
    end
end
