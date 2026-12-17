local junkBadge = dofile("tests/merchant/fixtures/junk_badge.lua")
local checkBadges = dofile("tests/merchant/badges.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local g = s.env
    local host = g.ContainerFrameCombinedBags
    local buttons = s.addBag(0, 3, 1)
    local button = buttons[1]
    local item = s.item(1, 200, 1, 7)
    item.quality, item.hyperlink, item.itemName = 5, nil, "Charm"
    local other = s.item(2, 201, 2, 6)
    local extra
    if not forever then
        extra = s.addBag(5, 1)[1]
        s.contents[5][1] = other
    end
    local click, drag = function() end, function() end
    button:SetScript("OnClick", click)
    button:SetScript("OnDragStart", drag)
    g.EkoUIDB = { values = { account = { account = {
        EkoBags = { sort = false }, EkoMerchant = { junkKey = "J" },
    } } } }
    local E, B, M = s.load()
    local R = M.Rules
    s.fire("PLAYER_LOGIN")
    g.ContainerFrame_GenerateFrame(host)
    s.tick()
    if extra then g.ContainerFrame6:UpdateItems() end
    eq(B.active, true)
    eq(button.handlers.OnClick, click)
    eq(button.handlers.OnDragStart, drag)
    eq(button.handlers.OnKeyDown, nil)
    eq(s.keyboard.handlers.OnUpdate, nil)
    eq(s.keyboard:IsVisible(), true)
    eq(junkBadge(buttons[2]):IsVisible(), true)
    if extra then eq(junkBadge(extra):IsVisible(), true) end

    local fake = g.CreateFrame("ItemButton", nil, host)
    fake.GetBagID, fake.GetID = button.GetBagID, button.GetID
    local child = g.CreateFrame("Button", nil, button)
    for _, target in ipairs({ fake, child, g.BankFrame, g.TradeFrame, g.UIParent, s.forbidden,
        g.BagItemSearchBox, buttons[3], buttons[4] }) do
        s.mouseFocus = target
        s.key("J")
    end
    s.mouseFocus = button

    local function blocked(t, field, value)
        local before = t[field]
        t[field] = value
        s.key("J")
        t[field] = before
        eq(g.EkoBagsDB, nil)
        eq(#s.messages, 0)
    end
    blocked(s, "covered", true)
    blocked(s, "typing", g.BagItemSearchBox)
    blocked(s, "combat", true)
    blocked(s, "cursor", "item")
    blocked(s, "ctrl", true)
    blocked(s, "meta", true)
    blocked(s.bindings, "J", "TOGGLECHARACTER0")
    blocked(s.overrides, "J", "CLICK Addon")
    blocked(item, "isLocked", true)
    blocked(item, "isFiltered", true)
    blocked(item, "quality", nil)
    blocked(button, "shown", false)
    blocked(button, "forbidden", true)
    blocked(host, "forbidden", true)
    blocked(button, "HasItem", function() return nil end)
    blocked(button, "GetBagID", function() return -1 end)
    blocked(button, "GetBagID", function() return 12 end)
    blocked(button, "GetID", function() return 0 end)
    blocked(s.sizes, 0, 0)
    blocked(g, "ContainerFrameUtil_GetItemButtonAndContainer", function() return fake, host end)
    blocked(g, "ContainerFrameUtil_GetItemButtonAndContainer", function() return button, fake end)
    blocked(g.C_Container, "GetContainerItemID", function() return 333 end)
    blocked(g, "GetMouseFoci", function() return { child, button } end)
    blocked(g, "GetBindingAction", function() return nil end)

    local restricted = {}
    g.issecretvalue = function(value) return value == restricted end
    for _, field in ipairs({ "itemID", "quality", "hyperlink", "itemName", "isFiltered", "isLocked", "stackCount" }) do
        blocked(item, field, restricted)
    end
    for _, field in ipairs({ "GetCurrentKeyBoardFocus", "GetBindingAction", "IsControlKeyDown", "GetMouseFoci" }) do
        blocked(g, field, function() return restricted end)
    end
    blocked(s, "mouseFocus", restricted)
    blocked(s.slots, 1, restricted)
    blocked(button, "GetID", function() return restricted end)
    blocked(button, "GetBagID", function() return restricted end)
    blocked(g.C_Container, "GetContainerItemID", function() return restricted end)
    s.key(restricted)
    g.issecretvalue = nil
    eq(g.EkoBagsDB, nil)

    checkBadges(s, eq, E, M, buttons, extra)

    -- An edit at an open merchant invalidates the displayed selection.
    -- A new mark must never initiate an additional quick-sale batch.
    R.set(201, "Item", "keep")
    E.Edit(M, "account", "quick", true)
    s.merchant = true
    g.MerchantFrame:Show()
    s.fire("MERCHANT_SHOW")
    eq(M.Merchant.quick:IsEnabled(), false)
    s.mouseFocus = buttons[2]
    s.key("J")
    eq(M.Merchant.quick:IsEnabled(), true)
    s.key("J")
    eq(M.Merchant.quick:IsEnabled(), false)
    M:Disable()
    eq(s.keyboard:IsVisible(), false)
    eq(junkBadge(buttons[2]):IsVisible(), false)
    eq(button.handlers.OnClick, click)
    eq(button.handlers.OnDragStart, drag)
    eq(#s.errors, 0)
    eq(#s.sold, 0)
    eq(s.sorts, 0)

    for _, missing in ipairs({ "GetBindingAction", "GetCurrentKeyBoardFocus", "GetMouseFoci",
        "ContainerFrameUtil_GetItemButtonAndContainer", "noPropagation" }) do
        local solo = newClient()
        solo.env[missing] = nil
        solo.noPropagation = missing == "noPropagation"
        local core, _, merchant = solo.load(false, "EkoBags")
        solo.fire("PLAYER_LOGIN")
        core.OpenModule(merchant)
        local key = solo.env.EkoSystemOptions.rows.EkoMerchant[6].shortcut
        eq(key:IsEnabled(), false)
        eq(key.label.text, core.L.unavailable)
        eq(merchant.failed, nil)
        eq(#solo.errors, 0)
    end
end
