local nativeMerchant = dofile("tests/merchant/fixtures/native_window.lua")

local function reset(newClient, eq, omit)
    local s = newClient()
    local g = s.env
    local host = g.ContainerFrameCombinedBags
    local merchant = nativeMerchant(g, eq)
    g.EkoUIDB = {
        newerVersion = "9.0.0", updateNotice = s.now,
        bagMoney = { alt = { name = "Alt", copper = 900 } },
        values = {
            account = { account = {
                EkoBags = { mode = "separate", sort = false, position = { x = 0.25, y = 0.25 } },
                EkoMerchants = { skin = false, quick = true, junk = true, limit = 2 },
            } },
            character = { ["Player-1"] = { EkoMerchants = { skin = false } } },
        },
    }
    g.EkoBagsDB = { version = 1, keep = { [30] = "item:30" } }
    s.bagFilters()
    s.bagFlags[1] = { [2] = true }
    s.addBag(0, 3)
    s.addBag(1, 2)
    s.item(2, 30, 1, 30)
    local E, B, M = s.load(false, omit)
    s.fire("PLAYER_LOGIN")
    if B then
        host:Show()
        s.tick()
        eq(host.point[4], 480)
        local assign = B.View.panel.labels[2].assign
        assign.handlers.OnClick(assign)
        eq(g.EkoBagsAssignments:IsVisible(), true)
        local header = B.View.panel.header
        header.handlers.OnDragStart(header)
        header.handlers.OnUpdate(header)
        s.money = 123
    end
    local review, quick, panel
    s.merchant = true
    merchant:Show()
    s.fire("MERCHANT_SHOW")
    eq(merchant.NineSlice:GetAlpha(), M and 0 or 0.7)
    if M then
        eq(M.settings.skin, nil)
        eq(M.settings.limit, 2)
        -- Leave an actionable manual selection on screen when the reset starts.
        s.item(1, 10, 1, 10)
        s.fire("BAG_UPDATE_DELAYED")
        review, quick = s.button(M.L.review), M.Merchant.quick
        s.click(M.L.review)
        panel = g.EkoMerchantsReview
        eq(panel.sell:IsVisible(), true)
        eq(quick.label.text, M.L.quickSell:format(1, "10"))
    end
    E.mapButton.handlers.OnDragStart(E.mapButton)
    g.SlashCmdList.EKOSYSTEM("reset all")
    s.tick()
    eq(g.EkoSystemOptions, nil)
    eq(E.mapButton.handlers.OnUpdate, nil)
    eq(E.db.newerVersion, nil)
    eq(E.db.updateNotice, nil)
    eq(g.EkoBagsDB, nil)
    eq(merchant.NineSlice:GetAlpha(), M and 0 or 0.7)
    if B then
        eq(B.active, true)
        eq(B.settings.mode, "all")
        eq(B.settings.sort, true)
        eq(B.View.panel.header.handlers.OnUpdate, nil)
        eq(g.EkoBagsAssignments:IsShown(), false)
        eq(s.bagFlags[1][2], true)
        eq(#s.assignments, 0)
        eq(host.point[1], "BOTTOMRIGHT")
        eq(E.db.bagMoney.alt, nil)
        eq(E.db.bagMoney["Player-1"].copper, 123)
    else
        eq(E.db.bagMoney, nil)
    end
    if M then
        eq(M.Merchant.active, false)
        eq(panel:IsShown(), false)
        eq(review:IsShown(), false)
        eq(quick:IsShown(), false)
        panel.sell.handlers.OnClick(panel.sell)
        quick.handlers.OnClick(quick)
    end
    E.Undo()
    s.tick()
    eq(E.db.newerVersion, "9.0.0")
    eq(E.db.updateNotice, s.now)
    eq(E.db.bagMoney.alt.copper, 900)
    eq(g.EkoBagsDB.keep[30], "item:30")
    eq(merchant.NineSlice:GetAlpha(), M and 0 or 0.7)
    eq(E.db.values.account.account.EkoMerchants.skin, false)
    eq(E.db.values.character["Player-1"].EkoMerchants.skin, false)
    if B then
        eq(B.settings.mode, "separate")
        eq(B.settings.sort, false)
        eq(host.point[4], 480)
    end
    if M then
        eq(M.settings.skin, nil)
        eq(M.settings.limit, 2)
        eq(M.Merchant.active, true)
        eq(panel:IsShown(), false)
        eq(review:IsVisible(), true)
        eq(quick.label.text, M.L.quickSell:format(1, "10"))
    end
    eq(#s.sold, 0)
    eq(s.sorts, 0)
    eq(#s.errors, 0)
end

return function(newClient, eq)
    reset(newClient, eq)
    reset(newClient, eq, "EkoBags")
    reset(newClient, eq, "EkoMerchants")
end
