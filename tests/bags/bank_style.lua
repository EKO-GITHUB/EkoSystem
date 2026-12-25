local native = dofile("tests/bags/fixtures/banks.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local g = s.env
    local bank, panel = native(s, forever)
    local box, close, sort = bank.BankItemSearchBox, bank.CloseButton, panel.AutoSortButton
    local money = panel.MoneyFrame
    local action = forever and panel.PurchaseButton or panel.AutoDepositFrame.DepositButton
    local item = panel.pool[1]
    item.NormalTexture:SetAlpha(0.65)
    item.icon:SetDesaturated(true)
    panel.items[1] = true
    local E, B = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    local W = E.Widgets
    local function visibleText(parent, text)
        for _, child in ipairs(parent.children) do
            if child:IsVisible() and child:GetAlpha() > 0 then
                if child.kind == "FontString" and child:GetText() == text then return child end
                local found = visibleText(child, text)
                if found then return found end
            end
        end
    end
    local function restored()
        eq(bank.PortraitContainer:GetAlpha(), 1)
        eq(bank.TitleContainer:GetAlpha(), 1)
        eq(box.Left:GetAlpha(), 1)
        eq(box:GetWidth(), 110)
        eq(box:GetHeight(), 20)
        eq(box.point[5], -33)
        eq(select(2, box:GetFont()), 12)
        eq(sort.normal:GetAlpha(), 1)
        eq(sort:GetWidth(), 28)
        eq(close:GetWidth(), 24)
        eq(close.point[4], 1)
        eq(close.highlight:GetAlpha(), 1)
        eq(action.Left:GetAlpha(), 1)
        eq(action.Text:GetAlpha(), 1)
        eq(action:GetHeight(), forever and 21 or 24)
        eq(money.Border:GetAlpha(), 1)
        eq(money.point[4], -3)
        eq(item.NormalTexture:GetAlpha(), 0.65)
        eq(item.Background:GetAlpha(), 1)
        if forever then
            eq(bank.divider:GetAlpha(), 1)
            eq(bank.sockets[1].NormalTexture:GetAlpha(), 1)
            eq(panel.MoneyDisplay.point[2], bank.BagCost)
            eq(bank.BagCost:GetAlpha(), 1)
        else
            eq(panel.Header.point[5], -36)
            eq(panel.TabSettingsMenu:IsClampedToScreen(), false)
        end
    end

    bank:Show()
    eq(bank.PortraitContainer:GetAlpha(), 0)
    eq(bank.TitleContainer:GetAlpha(), 0)
    local title = visibleText(bank, g.BANK)
    eq(title.fontSize, 19)
    eq(title.point[2], 50)
    eq(box:GetWidth(), bank:GetWidth()-92)
    eq(box:GetHeight(), 32)
    eq(box.point[5], -46)
    eq(box.Left:GetAlpha(), 0)
    eq(box.searchIcon:GetAlpha(), 0)
    eq(box.clearButton:IsVisible(), true)
    box:SetText("ore")
    eq(s.bankFilter, "ore")
    eq(close:GetWidth(), 32)
    eq(close.point[4], -16)
    eq(close.normal:GetAlpha(), 0)
    eq(close.pushed:GetAlpha(), 0)
    eq(close.highlight:GetAlpha(), 0)
    eq(close.disabled:GetAlpha(), 0)
    eq(sort:GetWidth(), 32)
    eq(sort.normal:GetAlpha(), 0)
    eq(sort.point[2], box)
    eq(sort.point[5], 0)
    eq(item.Background:GetAlpha(), 0)
    eq(item.NormalTexture:GetAlpha(), 0)
    eq(item.IconBorder:GetAlpha(), 1)
    eq(item.BagIndicator:IsVisible(), true)
    eq(item.icon.gray, true)
    eq(panel.pool[2].NormalTexture:GetAlpha(), 0)
    eq(panel.pool[2].point[5] <= -90, true)
    eq(money.Border:GetAlpha(), 0)
    eq(money.MoneyDisplay:IsVisible(), true)
    eq(action:GetHeight(), 28)
    eq(action.Left:GetAlpha(), 0)
    eq(action.Text:GetAlpha(), 0)
    local label = visibleText(action, action.Text:GetText())
    eq(label.fontSize, 15)
    eq(label.parent.mouse, false)
    action.handlers.OnDisable(action)
    eq(label.parent:GetAlpha(), W.theme.disabledAlpha)
    action.handlers.OnEnable(action)
    eq(label.parent:GetAlpha(), 1)
    close.handlers.OnEnter(close)
    eq(g.GameTooltip:GetText(), E.L.close)
    close.handlers.OnLeave(close)
    eq(g.GameTooltip:IsShown(), false)
    eq(s.action, nil)
    for _, button in ipairs({ action, sort, close }) do
        button.handlers.OnClick(button)
        eq(s.action, button)
    end
    W.ApplyFont("Fonts/Native.ttf", 20)
    eq(title.fontSize, 24)
    eq(box.fontSize, 20)
    if forever then
        eq(bank.divider:GetAlpha(), 0)
        eq(bank.BagText:GetAlpha(), 0)
        eq(bank.BagCost:GetAlpha(), 0)
        local socket = bank.sockets[1]
        eq(socket.NormalTexture:GetAlpha(), 0)
        eq(socket.Background:GetAlpha(), 0)
        eq(socket.DisabledOverlay:IsVisible(), true)
        eq(socket:GetScale(), 0.75)
        socket.handlers.OnReceiveDrag(socket)
        eq(s.dropped, socket)
        eq(visibleText(bank, bank.BagCost:GetText()).parent, panel.MoneyDisplay)
        panel.MoneyDisplay:Hide()
        action:Hide()
        bank.BagCost:Hide()
        eq(visibleText(bank, bank.BagCost:GetText()), nil)
        eq(label:IsVisible(), false)
        local retired = bank.sockets[8]
        bank.itemButtonBagPool.active[retired] = nil
        retired:Hide()
        retired:ClearAllPoints()
    else
        eq(panel.Header.point[5], -86)
        eq(panel.Header.Text:GetText(), "Supplies")
        eq(panel.AutoDepositFrame.IncludeReagentsCheckbox:IsVisible(), true)
        eq(panel.TabSettingsMenu:IsClampedToScreen(), true)
        eq(panel.TabSettingsMenu:IsShown(), false)
        eq(panel.TabSettingsMenu.point[4], 40)
        eq(bank.TabSystem:IsVisible(), true)
    end
    panel.kind = g.Enum.BankType.Account
    panel:GenerateItemSlotsForSelectedTab(4, 15)
    eq(visibleText(bank, g.ACCOUNT_BANK_PANEL_TITLE).fontSize, 24)
    eq(panel.pool[5].NormalTexture:GetAlpha(), 1)
    eq(panel.pool[5]:IsShown(), false)
    if forever then
        eq(bank.sockets[8].Background:GetAlpha(), 1)
        eq(bank.sockets[8]:GetNumPoints(), 0)
        eq(action:IsShown(), false)
    end
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    restored()
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(item.Background:GetAlpha(), 0)
    bank:Hide()
    restored()

    -- Check the native controls before writing. Never consume a restricted
    -- anchor or hide decoration when its replacement cannot be prepared.
    box.Instructions.protected = true
    bank:Show()
    restored()
    box.Instructions.protected = false
    local token = {}
    g.issecretvalue = function(value) return value == token end
    close.GetPoint = function() return "TOPRIGHT", bank, "TOPRIGHT", token, 0 end
    E.Refresh()
    restored()
    close.GetPoint = nil
    box.Instructions.GetTextColor = function() return token, 1, 1, 1 end
    E.Refresh()
    restored()
    box.Instructions.GetTextColor = nil
    local normal = item.GetNormalTexture
    local atlas = item:CreateTexture()
    item.GetNormalTexture = function() return atlas end
    E.Refresh()
    eq(box:GetHeight(), 32)
    eq(atlas:GetAlpha(), 0)
    eq(item.NormalTexture:GetAlpha(), 0)
    box.protected = true
    bank:Hide()
    eq(box:GetHeight(), 32)
    box.protected = false
    E.Refresh()
    eq(atlas:GetAlpha(), 1)
    restored()
    item.GetNormalTexture = normal
    bank:Show()
    eq(box:GetHeight(), 32)
    B:Disable()
    restored()
    close.handlers.OnEnter(close)
    eq(g.GameTooltip:IsShown(), false)
    eq(#s.errors, 0)

    -- If a write to the native search field is denied, keep its original
    -- anchor and roll back any other controls already styled this pass.
    local other = newClient()
    local window = native(other, forever)
    other.load(false, "EkoMerchants")
    other.fire("PLAYER_LOGIN")
    local attempts = 0
    function window.BankItemSearchBox:SetSize()
        attempts = attempts + 1
        other.fire("ADDON_ACTION_BLOCKED", "EkoBags", "EditBox:SetSize()")
    end
    window:Show()
    window.BankPanel:RefreshAllItemsForSelectedTab()
    eq(attempts, 1)
    eq(window.BankItemSearchBox.point[5], -33)
    eq(window.CloseButton:GetWidth(), 24)
    eq(window.Background:GetAlpha(), 0.7)
    eq(window.BankPanel.AutoSortButton.normal:GetAlpha(), 1)
    eq(#other.errors, 0)
end
