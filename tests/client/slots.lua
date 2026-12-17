return function(s)
    local env = s.env
    local host = env.ContainerFrameCombinedBags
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
end
