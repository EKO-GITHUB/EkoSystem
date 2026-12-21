local junkBadge = dofile("tests/merchant/fixtures/junk_badge.lua")
local checkBadges = dofile("tests/merchant/badges.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local g = s.env
    local host = g.ContainerFrameCombinedBags
    local buttons = s.addBag(0, 3, 1)
    local button = buttons[1]
    local item = s.item(1, 200, 1, 7)
    item.quality, item.itemName = 5, "Charm"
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
        EkoBags = { sort = false },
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
    s.bindings.J = "EKOMERCHANT_TOGGLE_JUNK"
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
    blocked(s.bindings, "J", "TOGGLECHARACTER0")
    blocked(s.overrides, "J", "CLICK Addon")
    blocked(item, "hyperlink", nil)
    blocked(item, "hyperlink", "")
    blocked(item, "hasNoValue", true)
    blocked(item, "hasNoValue", nil)
    blocked(s.prices, item.hyperlink, 0)
    blocked(s.prices, item.hyperlink, -1)
    blocked(s.prices, item.hyperlink, nil)
    blocked(g.C_Item, "GetItemInfo", nil)
    blocked(g.C_Item, "GetItemInfo", function() error("unavailable price") end)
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
    blocked(g, "GetMouseFoci", function() return nil end)

    local restricted = {}
    g.issecretvalue = function(value) return value == restricted end
    blocked(s.prices, item.hyperlink, restricted)
    for _, field in ipairs({ "itemID", "quality", "hyperlink", "itemName", "isFiltered", "isLocked", "stackCount", "hasNoValue" }) do
        blocked(item, field, restricted)
    end
    for _, field in ipairs({ "GetCurrentKeyBoardFocus", "InCombatLockdown", "GetMouseFoci" }) do
        blocked(g, field, function() return restricted end)
    end
    blocked(s, "mouseFocus", restricted)
    blocked(s.slots, 1, restricted)
    blocked(button, "GetID", function() return restricted end)
    blocked(button, "GetBagID", function() return restricted end)
    blocked(g.C_Container, "GetContainerItemID", function() return restricted end)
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
    s.bindings.R = "EKOMERCHANT_REVIEW"
    s.key("R")
    local review = g.EkoMerchantReview
    eq(review.bags.selected, true)
    eq(review.sell:IsVisible(), false)
    s.mouseFocus = buttons[2]
    s.key("J")
    eq(M.Merchant.quick:IsEnabled(), true)
    review.sale.handlers.OnClick(review.sale)
    eq(review.sell:IsEnabled(), true)
    s.key("R")
    eq(review:IsShown(), true)
    eq(review.bags.selected, true)
    eq(review.sell:IsVisible(), false)
    s.key("J")
    eq(M.Merchant.quick:IsEnabled(), false)
    M:Disable()
    s.key("R")
    eq(review:IsShown(), false)
    eq(junkBadge(buttons[2]):IsVisible(), false)
    eq(button.handlers.OnClick, click)
    eq(button.handlers.OnDragStart, drag)
    eq(#s.errors, 0)
    eq(#s.sold, 0)
    eq(s.sorts, 0)

    -- An error reading the hovered slot stops only that binding for the session.
    E.Refresh()
    local getItemID = g.C_Container.GetContainerItemID
    g.C_Container.GetContainerItemID = function() error("blocked slot read") end
    local revision = R.revision
    s.key("J")
    eq(#s.errors, 0)
    eq(E.Diagnostics.List()[1].feature, "binding")
    g.C_Container.GetContainerItemID = getItemID
    s.key("J")
    eq(R.revision, revision)
    s.key("R")
    eq(review.bags.selected, true)
    eq(review:IsVisible(), true)
    eq(#s.errors, 0)
    eq(E.Diagnostics.List()[1].count, 1)
    eq(#s.sold, 0)

    for _, missing in ipairs({ "GetCurrentKeyBoardFocus", "GetMouseFoci",
        "ContainerFrameUtil_GetItemButtonAndContainer", "GetContainerItemID" }) do
        local solo = newClient()
        local env = solo.env
        if missing == "GetContainerItemID" then env.C_Container[missing] = nil else env[missing] = nil end
        local slot = solo.addBag(0, 1)[1]
        solo.item(1, 200, 1, 7)
        local _, _, merchant = solo.load(false, "EkoBags")
        solo.fire("PLAYER_LOGIN")
        env.ContainerFrameCombinedBags:Show()
        env.ContainerFrameCombinedBags:UpdateItems()
        solo.mouseFocus = slot
        solo.bindings.J = "EKOMERCHANT_TOGGLE_JUNK"
        solo.key("J")
        eq(merchant.Rules.get(200), nil)
        eq(#solo.messages, 0)
        eq(merchant.failed, nil)
        eq(#solo.errors, 0)
    end
end
