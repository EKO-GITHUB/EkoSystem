-- A manual install can keep the EkoMerchant folder from before 0.44.0 beside
-- EkoMerchants. The current files stand in for it under the retired name.
return function(newClient, eq)
    local function start(replaced)
        local s = newClient()
        local g = s.env
        s.repairs = 0
        g.CanMerchantRepair = function() return true end
        g.GetRepairAllCost = function() return 100, s.repairs == 0 end
        g.RepairAllItems = function() s.repairs = s.repairs+1 end
        g.EkoUIDB = { values = { account = { account = { EkoMerchant = { quick = true } } } } }
        s.bindings.R, s.bindings.J = "EKOMERCHANT_REVIEW", "EKOMERCHANT_TOGGLE_JUNK"
        s.money = 500
        local button = s.addBag(0, 1)[1]
        s.item(1, 10, 1, 20)
        local E = s.load(true)
        local first = #s.frames
        local old = s.loadAddon("EkoMerchant", "EkoMerchants")
        local last = #s.frames
        eq(#E.modules, 0)
        local M = replaced and s.loadAddon("EkoMerchants") or nil
        eq(#s.messages, 0)
        s.fire("PLAYER_LOGIN")
        -- One notice per login names the folder to delete.
        eq(#s.messages, 1)
        eq(s.messages[1]:find(E.L.retiredFolder, 1, true) ~= nil, true)
        s.fire("PLAYER_ENTERING_WORLD")
        s.tick()
        eq(#s.messages, 1)
        eq(#E.modules, replaced and 1 or 0)
        eq(E.modules[1], M)
        g.ContainerFrameCombinedBags:Show()
        g.ContainerFrameCombinedBags:UpdateItems()
        s.mouseFocus = button
        local function idle()
            eq(old.settings, nil)
            eq(old.Merchant.active, false)
            for i = first+1, last do eq(next(s.frames[i].events), nil) end
        end
        idle()
        return s, g, E, M, idle
    end

    local s, g, E, M, idle = start(true)
    eq(g.EkoUIDB.values.account.account.EkoMerchants.quick, true)
    eq(M.settings.quick, true)
    eq(g.SLASH_EKOMERCHANT1, "/ekomerchants")
    eq(g.SLASH_EKOMERCHANT2, "/ekomerchant")
    eq(g.SLASH_EKOMERCHANT3, "/ekobags")
    eq(g.SLASH_EKOMERCHANT4, nil)
    -- The commands and keys belong to the new module, and each acts once.
    g.SlashCmdList.EKOMERCHANT()
    eq(g.EkoMerchantsReview:IsShown(), true)
    g.SlashCmdList.EKOMERCHANT()
    eq(g.EkoMerchantsReview:IsShown(), false)
    s.key("R")
    eq(g.EkoMerchantsReview.bags.selected, true)
    g.EkoMerchantsReview:Hide()
    s.key("J")
    eq(M.Rules.get(10), "keep")
    s.key("J")
    eq(M.Rules.get(10), "sell")
    eq(#s.messages, 3)
    -- Only one module repairs and sells.
    s.merchant = true
    g.MerchantFrame:Show()
    s.fire("MERCHANT_SHOW")
    eq(s.repairs, 1)
    eq(#s.sold, 1)
    idle()
    g.SlashCmdList.EKOSYSTEM("reset all")
    E.Undo()
    idle()
    local count = #s.messages
    g.SlashCmdList.EKOSYSTEM("status")
    eq(#s.messages, count+2)
    eq(#s.errors, 0)

    -- With EkoMerchants turned off, the old folder still does nothing.
    s, g, E, M, idle = start(false)
    s.key("R")
    s.key("J")
    eq(#s.messages, 1)
    s.merchant = true
    g.MerchantFrame:Show()
    s.fire("MERCHANT_SHOW")
    g.SlashCmdList.EKOMERCHANT()
    eq(g.EkoMerchantsReview, nil)
    eq(s.messages[2]:find(E.L.failed, 1, true) ~= nil, true)
    eq(g.EkoBagsDB, nil)
    eq(s.repairs, 0)
    eq(#s.sold, 0)
    idle()
    eq(#s.errors, 0)
end
