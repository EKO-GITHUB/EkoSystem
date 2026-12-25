local native = dofile("tests/bags/fixtures/banks.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local g = s.env
    local bank, panel, loadGuild = native(s, forever)
    local parent = g.UIParent
    local originalWidth = bank:GetWidth()
    local carried = g.ContainerFrameCombinedBags
    local bags = s.addBag(0, 12)
    local E, B = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    local function change(key, value) E.Edit(B, "account", key, value) end
    local function position() return E.Profiles.get(E.db, E.context, B.name, "account", "bankPosition") end
    local function closeTo(actual, expected) eq(math.abs(actual-expected) < 0.001, true) end
    change("position", { x = 0.75, y = 0.25 })
    bank:Show()
    carried:Show()
    s.tick()
    local header
    for _, child in ipairs(bank.children) do
        if child.dragButtons then header = child end
    end
    eq(header.dragButtons[1], "LeftButton")
    eq(header.dragButtons[2], nil)
    eq(header:IsVisible(), true)
    header.handlers.OnEnter(header)
    eq(g.GameTooltip.hint, B.L.bankMoveHint)
    header.handlers.OnLeave(header)
    local x, y
    g.GetCursorPosition = function() return x*0.75, y*0.75 end
    local function drag(left, top)
        local scale = bank:GetScale()
        x, y = bank:GetLeft()*scale+30, bank:GetTop()*scale-20
        header.handlers.OnDragStart(header)
        x, y = left+30, parent:GetHeight()-top-20
        header.handlers.OnUpdate(header)
    end
    local function finish()
        header.handlers.OnDragStop(header)
        eq(header.handlers.OnUpdate, nil)
    end
    local function moved(left, top)
        closeTo(bank:GetLeft()*bank:GetScale(), left)
        closeTo(parent:GetHeight()-bank:GetTop()*bank:GetScale(), top)
    end
    s.cursor = "item"
    header.handlers.OnDragStart(header)
    eq(header.handlers.OnUpdate, nil)
    s.cursor = nil
    local bagWidth, bagX = carried:GetWidth(), carried:GetLeft()
    drag(480, 270)
    moved(480, 270)
    eq(position(), nil)
    finish()
    eq(position().x, 0.25)
    eq(position().y, 0.25)
    eq(B.Placement.current().x, 0.75)
    -- Simulate panel manager reflow, and keep the latest native position
    -- as the reset target even if the player immediately closes the bank.
    bank:ClearAllPoints()
    bank:SetPoint("TOP", parent, "TOP", 0, -72)
    eq(bank.point[1], "TOP")
    closeTo(bank.point[4]+(parent:GetWidth()-bank:GetWidth())/2, 480)
    closeTo(bank.point[5], -270)
    bank:ClearAllPoints()
    bank:SetPoint("TOPLEFT", parent, "TOPLEFT", 24, -98)
    moved(480, 270)
    header.handlers.OnMouseUp(header, "RightButton")
    moved(24, 98)
    eq(position(), nil)
    E.Undo()
    moved(480, 270)
    drag(20, 10)
    bank:Hide()
    eq(header.handlers.OnUpdate, nil)
    moved(24, 98)
    eq(bank:GetWidth(), originalWidth)
    eq(panel:GetHeight(), 460)
    bank:Show()
    moved(480, 270)
    drag(20, 10)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(header.handlers.OnUpdate, nil)
    eq(header:IsVisible(), false)
    moved(24, 98)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    moved(480, 270)
    change("bankColumns", 20)
    change("bankSlotSize", 150)
    eq(bank:GetWidth(), 20*63+44)
    eq(panel:GetWidth(), bank:GetWidth())
    eq(bank:GetHeight(), panel:GetHeight())
    eq(panel.pool[1]:GetScale(), 1.5)
    eq(panel.pool[21].point[4], panel.pool[1].point[4])
    eq(bank.BankItemSearchBox:GetWidth(), bank:GetWidth()-92)
    if not forever then
        eq(panel.Header.point[5], -12)
        eq(panel.AutoDepositFrame.point[2], panel.NineSlice)
    end
    change("bankColumns", 6)
    eq(panel.pool[7].point[4], panel.pool[1].point[4])
    eq(bank:GetWidth() < 600, true)
    eq(panel.pool[1]:GetScale(), 1.5)
    if not forever then
        eq(panel.Header.point[5], -86)
        eq(panel.AutoDepositFrame.point[2], panel)
    end
    panel.items[17] = true
    panel:RefreshAllItemsForSelectedTab()
    change("bankReverse", true)
    change("bankEmpty", "summary")
    local compact = bank:GetHeight()
    eq(panel.pool[1]:IsVisible(), false)
    eq(panel.pool[17]:IsVisible(), true)
    eq(bags[1]:IsVisible(), true)
    s.cursor = "item"
    s.fire("CURSOR_CHANGED")
    eq(panel.pool[1]:IsVisible(), true)
    eq(panel.pool[24].point[4] < panel.pool[23].point[4], true)
    eq(bank:GetHeight() > compact, true)
    s.cursor = nil
    s.fire("CURSOR_CHANGED")
    eq(bank:GetHeight(), compact)
    s.tick()
    eq(carried:GetWidth(), bagWidth)
    eq(carried:GetLeft(), bagX)
    eq(B.settings.empty, "slots")
    eq(B.settings.reverse, false)
    if forever then
        local socket, cost, buy = bank.sockets[1], panel.MoneyDisplay, panel.PurchaseButton
        local function offscreen(button)
            eq(button.point[2], parent)
            eq(button.point[3], "TOPRIGHT")
            eq(button.point[4] > 0, true)
        end
        local function concealed()
            for _, button in ipairs(bank.sockets) do
                offscreen(button)
                eq(button:IsShown(), true) -- keep the native bag listeners
            end
            offscreen(cost)
            offscreen(buy)
            eq(bank.BagCost:GetAlpha(), 0)
            eq(bank.BagText:GetAlpha(), 0)
            eq(bank.divider:GetAlpha(), 0)
            eq(panel.MoneyFrame:IsVisible(), true)
            eq(panel.pool[17]:IsVisible(), true)
            eq(bank:GetHeight(), compact-76)
        end
        change("bankBags", false)
        concealed()
        panel.pool[17].handlers.OnClick(panel.pool[17])
        eq(s.clicked, panel.pool[17])
        -- A native pool reset and the last purchase may both happen
        -- while hidden. Never show a retired socket or a stale offer.
        socket:ClearAllPoints()
        socket:SetPoint("LEFT", bank, "BOTTOMLEFT", 200, 115)
        panel:GenerateItemSlotsForSelectedTab(24, 15)
        concealed()
        buy:Hide()
        cost:Hide()
        change("bankBags", true)
        eq(socket.point[2], bank)
        eq(socket.point[4], 200)
        eq(buy:IsShown(), false)
        eq(cost:IsShown(), false)
        eq(bank:GetHeight(), compact)
        E.Undo()
        concealed()
        socket.protected = true
        change("bankBags", true)
        eq(bank.Background:GetAlpha(), 0.7)
        socket.protected = false
        E.Refresh()
        eq(socket.point[2], bank)
    end
    change("bankEmpty", "slots")
    change("bankColumns", 20)
    panel:GenerateItemSlotsForSelectedTab(forever and 88 or 98, 6)
    parent:SetSize(960, 540)
    s.fire("DISPLAY_SIZE_CHANGED")
    eq(bank:GetRight() <= 960-56, true)
    eq(bank:GetBottom() >= (forever and 0 or 40), true)
    eq(panel.pool[1]:GetScale() >= 0.8, true)
    eq(B.settings.bankColumns, 20)
    bank:SetScale(0.8)
    s.fire("UI_SCALE_CHANGED")
    drag(-200, 1200)
    finish()
    closeTo(bank:GetLeft(), 0)
    closeTo(bank:GetBottom(), forever and 0 or 40)
    E.Undo()
    parent:SetSize(1920, 1080)
    bank:SetScale(1)
    s.fire("UI_SCALE_CHANGED")
    moved(480, 270)
    eq(bank:GetWidth(), 20*63+44)
    eq(s.sorts, 0)
    bank:Hide()
    moved(24, 98)
    eq(panel:GetWidth(), originalWidth)
    eq(panel:GetHeight(), forever and 695 or 460)
    local guild = loadGuild()
    guild:Show()
    eq(guild.Columns[1].Buttons[1].point[4] < guild.Columns[1].Buttons[2].point[4], true)
    eq(guild.Columns[1].Buttons[2]:IsVisible(), true)
    guild:Hide()
    bank:Show()
    moved(480, 270)
    drag(0, 0)
    B:Disable()
    eq(header.handlers.OnUpdate, nil)
    eq(header:IsVisible(), false)
    eq(panel:GetWidth(), originalWidth)
    moved(24, 98)
    eq(#s.errors, 0)

    local reload = newClient()
    reload.env.EkoUIDB = g.EkoUIDB
    reload.env.UnitGUID = function() return "Player-2" end
    local reloaded = native(reload, forever)
    reload.load(false, "EkoMerchants")
    reload.fire("PLAYER_LOGIN")
    reloaded:Show()
    closeTo(reloaded:GetLeft(), 480)
    closeTo(reloaded:GetTop(), parent:GetHeight()-270)
    eq(reloaded:GetWidth(), 20*63+44)
    eq(#reload.errors, 0)

    -- If the bank cannot fit, keep the native controls and retry after
    -- a display change. A denied drag retires this adapter for the session.
    local other = newClient()
    local window = native(other, forever)
    local root = other.env.UIParent
    root:SetSize(320, 240)
    local attempts = 0
    function window:SetPoint(...)
        attempts = attempts+1
        other.fire("ADDON_ACTION_BLOCKED", "EkoBags", "Frame:SetPoint()")
    end
    local core, module = other.load(false, "EkoMerchants")
    other.fire("PLAYER_LOGIN")
    window:Show()
    eq(window.Background:GetAlpha(), 0.7)
    root:SetSize(1280, 720)
    other.fire("DISPLAY_SIZE_CHANGED")
    eq(window.Background:GetAlpha(), 0)
    other.env.GetCursorPosition = function() return 40, 440 end
    for _, child in ipairs(window.children) do
        if child.dragButtons then
            child.handlers.OnDragStart(child)
            other.env.GetCursorPosition = function() return 120, 400 end
            child.handlers.OnUpdate(child)
            eq(child.handlers.OnUpdate, nil)
        end
    end
    eq(attempts, 1)
    eq(core.Profiles.get(core.db, core.context, module.name, "account", "bankPosition"), nil)
    eq(window:GetWidth(), originalWidth)
    eq(window.Background:GetAlpha(), 0.7)
    core.Refresh()
    eq(attempts, 1)
    eq(module.active, true)
    eq(#other.errors, 0)
end
