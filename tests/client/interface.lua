return function(s)
    local env = s.env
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
    function env.GameTooltip:SetOwner(owner, anchor)
        self.owner, self.anchor = owner, anchor
        self.text, self.hint, self.link, self.itemID = nil, nil, nil, nil
    end
    function env.GameTooltip:GetOwner() return self.owner end
    function env.GameTooltip:IsOwned(owner) return self.owner == owner end
    function env.GameTooltip:ClearLines() self.lines, self.hint = {}, nil end
    function env.GameTooltip:AddDoubleLine(left, right) self.lines[#self.lines+1] = { left, right } end
    function env.GameTooltip:AddLine(text) self.hint = text end
    function env.GameTooltip:SetHyperlink(link) self.link = link self:Show() end
    function env.GameTooltip:SetItemByID(id) self.itemID = id self:Show() end

    env.Minimap = env.CreateFrame("Frame", nil, env.UIParent)
    env.Minimap:SetSize(200, 200)
    env.GetCursorPosition = function() return 450, 225 end
    for _, name in ipairs({ "ContainerFrameCombinedBags", "MerchantFrame", "TradeFrame", "BankFrame" }) do
        env.CreateFrame("Frame", name, env.UIParent):Hide()
    end
    env.MerchantFrame.selectedTab = 1
    env.Settings = { RegisterCanvasLayoutCategory = function(f) return f end, RegisterAddOnCategory = function() end }
end
