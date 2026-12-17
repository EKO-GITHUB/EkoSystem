-- Each installed TOC receives its own private table, with a shared global environment.
local root = os.getenv("EKOSYSTEM_ADDONS_DIR")
local function noop() end
local function newClient(forever, locale)
    local s = { frames = {}, timers = {}, errors = {}, group = 1, saved = 17, spec = 257,
        build = "AAA", slots = {}, prices = {}, excluded = {}, sold = {}, sorts = 0, loaded = {} }
    local env = setmetatable({}, { __index = _G })
    env._G = env
    s.env = env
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
    function Frame:GetWidth() return self.width or 1920 end
    function Frame:GetHeight() return self.height or 1080 end
    function Frame:SetSize(w, h) self.width, self.height = w, h end
    function Frame:SetPoint(...) self.point = { ... } end
    function Frame:ClearAllPoints() self.point = nil end
    function Frame:GetNumPoints() return self.point and 1 or 0 end
    function Frame:GetPoint()
        if not self.point then return end
        if #self.point == 3 then return self.point[1], self.parent, self.point[1], self.point[2], self.point[3] end
        return unpack(self.point)
    end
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
    function Frame:SetWordWrap(wrap) self.wordWrap = wrap end
    function Frame:HookScript(key, fn)
        local old = self.handlers[key]
        self.handlers[key] = function(...) if old then old(...) end fn(...) end
    end
    function Frame:CreateLine() return env.CreateFrame("Line", nil, self) end
    function Frame:GetFont() return self.fontPath or "mock", self.fontSize or 12 end
    function Frame:GetUnboundedStringWidth()
        local _, chars = self:GetText():gsub("[^\128-\191]", "")
        return chars * self.fontSize * 0.6
    end
    function Frame:GetShadowOffset() return 1, -1 end
    function Frame:GetTextColor() return 1, 1, 1, 1 end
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
    env.GetMouseFoci = function() return { s.mouseFocus } end
    function Frame:IsMouseMotionFocus() return s.mouseFocus == self and not s.covered end
    function Frame:GetPropagateKeyboardInput() return self.propagates end
    function Frame:IsKeyboardEnabled() return self.handlers.OnKeyDown ~= nil end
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
    function Frame:IsToplevel() return self.topLevel == true end
    function Frame:SetToplevel(value) self.topLevel = value end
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
    function Frame:EnableMouse(enabled) self.mouse = enabled end
    function Frame:IsMouseEnabled() return self.mouse end
    function Frame:CreateTexture(_, layer, _, sublevel)
        local texture = env.CreateFrame("Texture", nil, self)
        texture.layer, texture.sublevel = layer, sublevel
        return texture
    end
    function Frame:SetColorTexture(...) self.color = { ... } end
    function Frame:CreateFontString() return env.CreateFrame("FontString", nil, self) end
    for _, key in ipairs({ "SetTextColor", "SetFontObject",
        "SetTextInsets", "SetMaxLetters", "SetAutoFocus", "ClearFocus", "SetThickness",
        "SetStartPoint", "SetEndPoint",
        "SetJustifyH", "SetAllPoints",
        "SetClampedToScreen", "SetMovable", "StartMoving", "StopMovingOrSizing" }) do Frame[key] = noop end
    function Frame:RegisterForDrag(...) self.dragButtons = { ... } end
    function env.CreateFrame(kind, name, parent, template)
        local frame = setmetatable({ kind = kind, parent = parent, children = {}, events = {},
            handlers = {}, enabled = true, shown = true }, Frame)
        s.frames[#s.frames+1] = frame
        if template == "InsecureKeyboardInputPropagatorTemplate" then
            assert(not s.keyboard)
            s.keyboard, frame.propagates = frame, not s.noPropagation
        end
        if parent then parent.children[#parent.children+1] = frame end
        if name then assert(not env[name], name) env[name] = frame end
        return frame
    end
    function s.fire(event, ...)
        local count = #s.frames
        for i = 1, count do
            local f = s.frames[i]
            if f.events[event] then f.handlers.OnEvent(f, event, ...) end
        end
    end
    function s.tick()
        local batch = s.timers
        s.timers = {}
        for _, fn in ipairs(batch) do fn() end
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
    local versions = {}
    local function loadAddon(name)
        local dir = root and (root .. "/" .. name) or (name == "EkoSystem" and "." or name)
        local ns = {}
        for path in io.lines(dir .. "/" .. name .. ".toc") do
            path = path:gsub("\r", ""):gsub("\\", "/")
            versions[name] = versions[name] or path:match("^## Version: (.+)")
            if path:match("%.lua$") then
                local chunk = assert(loadfile(dir .. "/" .. path))
                setfenv(chunk, env)(name, ns)
            end
        end
        s.loaded[name] = true
        s.fire("ADDON_LOADED", name)
        return ns
    end
    function s.load(coreOnly, omit)
        local core = loadAddon("EkoSystem")
        if coreOnly then return core end
        local bags, merchant
        if omit ~= "EkoBags" then bags = loadAddon("EkoBags") end
        if omit ~= "EkoMerchant" then merchant = loadAddon("EkoMerchant") end
        return core, bags, merchant
    end

    env.UISpecialFrames, env.SlashCmdList = {}, {}
    env.UIParent = env.CreateFrame("Frame")
    env.GameFontHighlight = {}
    env.GetFonts = function() return { "Heading", "Body", "Missing", "Bad" } end
    env.GetFontInfo = function(name)
        if name == "Missing" then return nil end
        return { fontObject = { GetFont = function()
            return name == "Bad" and "broken.ttf" or "Fonts/Native.ttf", 14
        end } }
    end
    env.LibStub = { GetLibrary = function(_, name, silent)
        assert(name == "LibSharedMedia-3.0" and silent)
        return { HashTable = function(_, kind)
            assert(kind == "font")
            return { Aurora = "AddOns/Aurora.ttf" }
        end }
    end }
    env.GameTooltip = env.CreateFrame("GameTooltip")
    env.GameTooltip:Hide()
    function env.GameTooltip:SetOwner(owner) self.owner = owner end
    function env.GameTooltip:IsOwned(owner) return self.owner == owner end
    function env.GameTooltip:ClearLines() self.lines, self.hint = {}, nil end
    function env.GameTooltip:AddDoubleLine(left, right) self.lines[#self.lines+1] = { left, right } end
    function env.GameTooltip:AddLine(text) self.hint = text end
    env.Minimap = env.CreateFrame("Frame", nil, env.UIParent)
    env.Minimap:SetSize(200, 200)
    env.GetCursorPosition = function() return 450, 225 end
    for _, name in ipairs({ "ContainerFrameCombinedBags", "MerchantFrame", "TradeFrame", "BankFrame" }) do
        env.CreateFrame("Frame", name, env.UIParent):Hide()
    end
    env.MerchantFrame.selectedTab = 1
    env.WOW_PROJECT_CAMELOT = forever and 18 or nil
    env.WOW_PROJECT_ID = forever and 18 or 1
    env.GetLocale = function() return locale end
    env.GetBuildInfo = function() return forever and "1.60.1" or "12.1.7", "test", "", forever and 16001 or 120107 end
    s.messages = {}
    env.print = function(line) s.messages[#s.messages+1] = line end
    env.UnitGUID = function() return "Player-1" end
    env.UnitName = function() return "Iris" end
    env.GetRealmName = function() return s.realm or "Haven" end
    env.GetMoney = function() return s.money or 0 end
    env.UnitClass = function() return "Priest", "PRIEST" end
    local colors = { PRIEST = "ffffffff", MAGE = "ff3fc7eb" }
    env.C_ClassColor = { GetClassColor = function(class) return colors[class] end }
    env.C_ColorUtil = { WrapTextInColor = function(name, color) return "|c" .. color .. name .. "|r" end }
    env.InCombatLockdown = function() return s.combat end
    env.GetCursorInfo = function() return s.cursor end
    env.GetMoneyString = function(value) return tostring(value) end
    env.geterrorhandler = function() return function(err) s.errors[#s.errors+1] = err end end
    env.C_Timer = { After = function(_, fn) s.timers[#s.timers+1] = fn end }
    function env.hooksecurefunc(target, key, hook)
        if type(target) == "string" then target, key, hook = env, target, key end
        local original = assert(target[key])
        target[key] = function(...)
            original(...)
            hook(...)
        end
    end
    env.C_AddOns = {
        DoesAddOnExist = function(name) return name == "EkoBags" or name == "EkoMerchant" end,
        IsAddOnLoaded = function(name) return s.loaded[name] end,
        GetAddOnMetadata = function(name, key) assert(key == "Version") return versions[name] end,
    }
    env.C_CVar = { GetCVarBool = function(key) assert(key == "combinedBags") return false end }
    env.Settings = { RegisterCanvasLayoutCategory = function(f) return f end, RegisterAddOnCategory = noop }
    env.C_SpecializationInfo = {
        GetSpecialization = function() return 2 end,
        GetSpecializationInfo = function() return s.spec, "Holy", nil, nil, "HEALER" end,
        GetActiveSpecGroup = function() return s.group end,
        GetCombatConfigIDForSpecGroup = function(group) return group+10 end,
    }
    env.C_ClassTalents = {
        GetLastSelectedSavedConfigID = function() return s.saved end,
        GetActiveConfigID = function() return 100 end,
    }
    env.C_Traits = {
        GenerateImportString = function() return s.build end,
        GetConfigInfo = function() return { name = "Raid" } end,
    }
    env.ContainerFrameSettingsManager = {
        IsUsingCombinedBags = function() return s.combined end,
        OnCombinedBagSettingChanged = function(_, enabled) s.combined = enabled end,
    }
    env.Enum = { PlayerInteractionType = { Merchant = 5 }, BagSlotFlags = { DisableAutoSort = 1,
        ClassEquipment = 2, ClassConsumables = 4, ClassProfessionGoods = 8, ClassJunk = 16,
        ClassQuestItems = 32, ExcludeJunkSell = 64, ClassReagents = 128, ExpansionCurrent = 256 },
        ItemClass = { Questitem = 12 } }
    env.Enum.RegisterAddonMessagePrefixResult = { Success = 0, DuplicatePrefix = 1, MaxPrefixes = 3 }
    env.Enum.SendAddonMessageResult = { Success = 0, AddOnMessageLockdown = 11 }
    s.now, s.sent = 100000, {}
    env.GetServerTime = function() return s.now end
    env.IsTrialAccount = function() return s.trial end
    env.IsVeteranTrialAccount = function() return s.veteran end
    env.IsInGuild = function() return s.guild end
    env.LE_PARTY_CATEGORY_HOME = 1
    env.IsInGroup = function(category) assert(category == 1) return s.party or s.raid end
    env.IsInRaid = function(category) assert(category == 1) return s.raid end
    env.C_ChatInfo = {
        InChatMessagingLockdown = function() return s.chatLocked end,
        RegisterAddonMessagePrefix = function(key)
            assert(#key <= 16)
            s.prefix = key
            return s.registration or 0
        end,
        SendAddonMessage = function(key, text, channel)
            assert(key == s.prefix)
            s.sent[#s.sent+1] = { key, text, channel }
            return s.sendResult or 0
        end,
    }
    env.Constants = { InventoryConstants = { NumBagSlots = 4, NumReagentBagSlots = forever and 0 or 1 } }
    env.C_PlayerInteractionManager = { IsInteractingWithNpcOfType = function() return s.merchant end }
    s.contents, s.sizes, s.gear = { [0] = s.slots }, { [0] = 24 }, {}
    s.bagNames, s.bagIcons = {}, { [0] = "backpack", [-1] = "keyring", [5] = 505 }
    env.C_Container = {
        GetBagName = function(id) return s.bagNames[id] end,
        GetContainerNumSlots = function(bag) return s.sizes[bag] or 0 end,
        GetContainerNumFreeSlots = function() return 0 end,
        GetBackpackSellJunkDisabled = function() return s.excluded[0] or false end,
        GetBagSlotFlag = function(bag) return s.excluded[bag] or false end,
        GetContainerItemInfo = function(bag, slot) return s.contents[bag] and s.contents[bag][slot] end,
        GetContainerItemID = function(bag, slot)
            local item = s.contents[bag] and s.contents[bag][slot]
            return item and item.itemID
        end,
        GetContainerItemQuestInfo = function(bag, slot)
            return { isQuestItem = s.contents[bag][slot].quest or false, isActive = false }
        end,
        GetContainerItemPurchaseInfo = function(bag, slot, equipped)
            assert(equipped == false)
            return s.contents[bag][slot].purchase
        end,
        SortBags = function() s.sorts = s.sorts+1 end,
        UseContainerItem = function(bag, slot)
            assert(s.merchant and env.MerchantFrame:IsVisible() and not s.combat)
            s.sold[#s.sold+1] = s.contents[bag][slot].itemID
            s.contents[bag][slot] = nil
            if s.afterSale then s.afterSale() end
        end,
    }
    s.quality, s.classes = {}, {}
    env.C_Item = { GetItemIconByID = function(id) return id + 1000 end, GetItemInfo = function(link)
        if s.prices[link] then return link, link, s.quality[link] or 0, nil, nil, nil, nil, nil,
            s.gear[link] and "INVTYPE_HEAD" or "", nil, s.prices[link], s.classes[link] or 15 end
    end }
    function s.item(slot, id, count, value)
        local link = "item:" .. id
        s.slots[slot] = { itemID = id, stackCount = count, hyperlink = link, quality = 0,
            iconFileID = id + 1000, isLocked = false, hasNoValue = false, hasLoot = false }
        s.prices[link] = value
        return s.slots[slot]
    end
    local function container(frame, id)
        frame.buttons = {}
        frame.Bg = env.CreateFrame("Frame", nil, frame)
        frame.CloseButton = env.CreateFrame("Button", nil, frame)
        frame:EnableMouse(true)
        function frame:GetBagID() return id end
        function frame:CanUseForBagID(bag) return bag ~= 5 or id == 5 end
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
    local generating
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
    function env.ContainerFrameUtil_EnumerateContainerFrames()
        local frames = { host }
        for _, frame in ipairs(stack.ContainerFrames) do frames[#frames+1] = frame end
        return ipairs(frames)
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
        frame:Show()
        frame:UpdateFrameSize()
        frame:UpdateItemLayout()
        if frame == host then
            frame:UpdateSearchBox()
            frame:UpdateItems()
        end
        generating = true
        env.UpdateContainerFrameAnchors()
        generating = nil
    end
    box:SetSize(330, 18)
    host:SetSearchBoxPoint(box)
    box.Instructions = box:CreateFontString()
    box.clearButton = env.CreateFrame("Button", nil, box)
    for _, key in ipairs({ "Left", "Middle", "Right", "searchIcon" }) do box[key] = box:CreateTexture() end
    box:SetScript("OnTextChanged", function(self) s.filter = self:GetText() end)
    env.BagItemAutoSortButton = env.CreateFrame("Button", nil, host)
    env.BagItemAutoSortButton:EnableMouse(true)
    s.opens = {}
    function env.OpenBag(id)
        s.opens[id] = (s.opens[id] or 0) + 1
        local frame = id == -1 and env.ContainerFrame2 or env.ContainerFrame6
        if not frame:IsShown() then env.ContainerFrame_GenerateFrame(frame) end
    end
    function env.CloseBag(id)
        (id == -1 and env.ContainerFrame2 or env.ContainerFrame6):Hide()
    end
    function env.CloseAllBags()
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
        env.C_CVar.GetCVarBool = function(key) return key == "showKeyring" and s.showKeys end
        env.OpenBackpack = function() host:Show() end
        env.CloseBackpack = function() host:Hide() end
        return ring
    end
    function s.addBag(id, size, locked, containerFrame)
        local frame = containerFrame or id == -1 and env.ContainerFrame2 or id == 5 and env.ContainerFrame6 or host
        s.contents[id] = s.contents[id] or {}
        s.sizes[id] = size
        local buttons = {}
        for slot = 1, size+(locked or 0) do
            local b = env.CreateFrame("ItemButton", nil, frame)
            b:SetSize(37, 37)
            b.icon = b:CreateTexture()
            b.EmptyBagIcon = b:CreateTexture()
            b.EmptyBagIcon:Hide()
            b.NormalTexture = b:CreateTexture()
            b.Count = b:CreateFontString()
            function b:GetID() return slot end
            function b:GetBagID() return id end
            function b:HasItem()
                local contents = s.contents[self:GetBagID()]
                return contents and contents[self:GetID()] and 1
            end
            function b:GetBagIcon() return s.bagIcons[id] end
            buttons[slot] = b
            frame.buttons[#frame.buttons+1] = b
        end
        if locked then frame.AddSlotsButton = env.CreateFrame("Button", nil, frame) end
        return buttons
    end
    function s.bagFilters()
        s.bagFlags, s.assignments, s.specialty, s.bagGUIDs = {}, {}, {}, {}
        env.BAG_FILTER_LABELS = { [2] = "Equipment", [4] = "Consumables", [8] = "Trade Goods",
            [16] = "Junk", [32] = "Quest Items", [128] = "Reagents" }
        env.ContainerFrame_CanContainerUseFilterMenu = function(id)
            assert(id >= 1 and id <= 4)
            return not s.specialty[id]
        end
        env.C_Container.ContainerIDToInventoryID = function(id) return id + 20 end
        env.ItemLocation = { CreateFromEquipmentSlot = function(_, slot)
            return { bag = slot - 20, IsValid = env.C_Item.DoesItemExist }
        end }
        env.C_Item.DoesItemExist = function(location) return (s.sizes[location.bag] or 0) > 0 end
        env.C_Item.GetItemGUID = function(location) return s.bagGUIDs[location.bag] or "Bag-" .. location.bag end
        env.C_Container.GetBagSlotFlag = function(id, flag)
            if flag == 64 then return s.excluded[id] or false end
            assert(env.BAG_FILTER_LABELS[flag] and not s.specialty[id])
            return s.bagFlags[id] and s.bagFlags[id][flag] or false
        end
        env.C_Container.SetBagSlotFlag = function(id, flag, value)
            assert(not s.combat and env.ContainerFrame_CanContainerUseFilterMenu(id))
            assert(env.BAG_FILTER_LABELS[flag] and type(value) == "boolean")
            s.assignments[#s.assignments+1] = { id, flag, value }
            if s.onAssign then return s.onAssign(id, flag, value) end
            s.bagFlags[id] = s.bagFlags[id] or {}
            s.bagFlags[id][flag] = value
            s.fire("BAG_SLOT_FLAGS_UPDATED", id)
        end
        env.ContainerFrameSettingsManager.SetFilterFlag = function(_, id, flag, value)
            assert(value == env.C_Container.GetBagSlotFlag(id, flag))
            s.lastFilter = { id, flag, value }
        end
    end
    return s
end
return newClient
