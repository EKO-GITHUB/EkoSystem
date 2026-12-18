local native = dofile("tests/merchant/fixtures/native_window.lua")

return function(s, eq)
    local g = s.env
    local host, controls = native(g, eq)
    local split = g.CreateFrame("Frame", "StackSplitFrame", g.UIParent)
    split:Hide()
    split:SetScript("OnHide", function(self) self.owner.hasStackSplit = 0 end)
    g.MERCHANT_ITEMS_PER_PAGE, g.MAX_ITEM_COST = 10, 3
    g.TEXTURE_ITEM_QUEST_BANG = 123
    g.CreateFrame("FontString", "MerchantPageText", host)
    for i = 1, 10 do g["MerchantItem"..i]:SetSize(153, 44) end
    s.stock, s.actionsTaken, s.mode = {}, {}, 1
    for i = 1, 32 do
        s.stock[i] = { name = "Blade " .. i, id = 100+i, link = "item:" .. (100+i),
            price = 1000+i, texture = 500+i, numAvailable = -1, stackCount = 1,
            isUsable = true, isPurchasable = true, isQuestStartItem = false, hasExtendedCost = false }
    end
    g.GetMerchantNumItems = function() return #s.stock end
    g.GetMerchantFilter = function() return s.mode end
    g.GetMerchantItemID = function(i) return s.stock[i].id end
    g.GetMerchantItemLink = function(i) return s.stock[i].link end
    g.CanAffordMerchantItem = function(i) return not s.stock[i].expensive end
    g.GetMerchantItemCostInfo = function(i) return #s.stock[i].costs end
    g.GetMerchantItemCostItem = function(i, j)
        local cost = s.stock[i].costs[j]
        if cost then return unpack(cost, 1, 4) end
    end
    g.C_CurrencyInfo = { GetCurrencyContainerInfo = function(id, amount)
        if id == 91 then return { name = "Special tokens", icon = 910, displayAmount = amount+1 } end
    end }
    g.C_Heirloom = { IsItemHeirloom = function(id) return id == 101 end,
        PlayerHasHeirloom = function() return s.known end }
    g.C_MerchantFrame = {
        GetItemInfo = function(i) if i ~= s.loading then return s.stock[i] end end,
        IsMerchantItemRefundable = function(i) return not s.stock[i].final end,
    }
    g.InputUtil = { IsGamepadUIEnabled = function() return s.gamepad or false end }
    g.InRepairMode = function() return s.repair end
    g.GetCursorInfo = function() return s.cursor, s.slot end
    g.ClearCursor = function() s.cursor, s.slot = nil, nil end
    g.ResetCursor = function() end
    g.IsModifiedClick = function() return s.modified end
    local dialog = g.CreateFrame("Frame", nil, g.UIParent)
    g.StaticPopup_Visible = function(key) if key == s.popup then return "Popup", dialog end end
    g.StaticPopup_Hide = function(key)
        eq(s.popup, key)
        s.popup = nil
    end
    local tip = g.GameTooltip
    function tip:SetMerchantCostItem(index, slot) self.index, self.slot = index, slot self:Show() end
    function g.MerchantItemButton_OnEnter(row)
        tip:SetOwner(row)
        tip.index, tip.slot = row:GetID(), nil
        host.itemHover = row:GetID()
        tip:Show()
    end
    function g.MerchantFrame_UpdateMerchantInfo()
        for _, name in ipairs({ "MerchantPageText", "MerchantPrevPageButton", "MerchantNextPageButton" }) do
            g[name]:SetShown(#s.stock > 10)
        end
    end
    function g.MerchantFrame_UpdateBuybackInfo()
        g.MerchantPageText:Hide()
        g.MerchantPrevPageButton:Hide()
        g.MerchantNextPageButton:Hide()
    end
    function g.MerchantFrame_ConfirmExtendedItemCost(row, count)
        s.popup = s.dialog or "CONFIRM_PURCHASE_TOKEN_ITEM"
        host.itemIndex, host.count = row:GetID(), count
    end
    function g.MerchantFrame_ConfirmHighCostItem(row)
        s.popup, host.itemIndex = "CONFIRM_HIGH_COST_ITEM", row:GetID()
    end
    local function record(row, action, amount)
        table.insert(s.actionsTaken, { index = row:GetID(), action = action, amount = amount, link = row.link })
    end
    function g.MerchantItemButton_OnLoad(row)
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row:RegisterForDrag("LeftButton")
        row.SplitStack = function(button, amount)
            record(button, "split", amount)
            if button.extendedCost then g.MerchantFrame_ConfirmExtendedItemCost(button, amount) end
        end
    end
    function g.MerchantItemButton_OnModifiedClick(row)
        record(row, "modified")
        if s.modified == "split" then
            row.hasStackSplit, split.owner, split.maxStack = 1, row, 100
            split:Show()
        end
    end
    function g.MerchantItemButton_OnClick(row, button)
        record(row, button)
        if button == "LeftButton" then
            s.cursor, s.slot = "merchant", row:GetID()
            host.extendedCost = row.extendedCost and row or nil
        elseif row.extendedCost or row.showNonrefundablePrompt then
            g.MerchantFrame_ConfirmExtendedItemCost(row)
        elseif row.price >= 1500000 then
            g.MerchantFrame_ConfirmHighCostItem(row)
        end
    end
    function s.open(early)
        s.merchant = true
        if early then s.fire("MERCHANT_SHOW") end
        host:Show()
        g.MerchantFrame_UpdateMerchantInfo()
        if not early then s.fire("MERCHANT_SHOW") end
    end
    function s.use(row, key)
        key = key or "RightButton"
        s.mouseDown(row, key)
        row.handlers.OnMouseUp(row, key)
        row.handlers.OnClick(row, key, false)
    end
    function s.hover(frame)
        s.mouseFocus = frame
        frame.handlers.OnEnter(frame)
    end
    return host, controls
end
