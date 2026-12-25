local quickClient = dofile("tests/merchant/fixtures/quick_sell.lua")

return function(newClient, eq)
    -- No deferred request survives these interruptions, even after reactivation.
    for _, interrupt in ipairs({
        function(s) s.fire("MERCHANT_CLOSED") end,
        function(s, g, core) g.SlashCmdList.EKOSYSTEM("reset all") core.Undo() end,
        function(s, g, core, merchant) merchant:Disable() core.Refresh() end,
        function(s, g, core, merchant) core.Edit(merchant, "account", "quick", false) core.Undo() end,
        function(s, g, core, merchant) core.Edit(merchant, "account", "gear", true) end,
        function(s) s.fire("PLAYER_REGEN_DISABLED") s.fire("PLAYER_REGEN_ENABLED") end,
        function(s) s.item(1, 99, 1, 10) end,
        function(s) s.excluded[0] = true end,
        function(s, g) g.EkoBagsDB.keep[1] = "item:1" end,
    }) do
        local s, g, core, merchant = quickClient(newClient)
        s.item(1, 1, 1, 10)
        s.fire("MERCHANT_SHOW")
        interrupt(s, g, core, merchant)
        g.MerchantFrame:Show()
        s.tick()
        eq(#s.sold, 0)
        eq(#s.errors, 0)
    end

    for _, block in ipairs({
        function(s) s.cursor = "item" end,
        function(s) s.combat = true end,
        function(s) s.merchant = false end,
        function(s, g) g.TradeFrame:Show() end,
        function(s, g) g.SpellIsTargeting = function() return true end end,
        function(s, g) g.MerchantFrame.selectedTab = 2 end,
        function(s, g) g.MerchantFrame.forbidden = true end,
        function(s, g) g.C_PlayerInteractionManager = nil end,
        function(s, g) g.C_PlayerInteractionManager.IsInteractingWithNpcOfType = function() error("restricted") end end,
        function(s, g) g.C_Container.UseContainerItem = nil end,
        function(s, g) g.C_Container.GetBackpackSellJunkDisabled = function() return nil end end,
        function(s, g) g.issecretvalue = function(value) return value == "item:1" end end,
        function(s, g) g.issecretvalue = function(value) return value == 10 end end,
    }) do
        local s, g = quickClient(newClient)
        s.item(1, 1, 1, 10)
        g.MerchantFrame:Show()
        block(s, g)
        s.fire("MERCHANT_SHOW")
        s.cursor, s.combat, s.merchant, g.issecretvalue = nil, false, true, nil
        s.fire("CURSOR_CHANGED")
        s.fire("PLAYER_REGEN_ENABLED")
        s.fire("MERCHANT_SHOW")
        s.tick()
        eq(#s.sold, 0)
        eq(#s.errors, 0)
    end

    -- The merchant or next stack can change synchronously during UseContainerItem.
    for _, interrupt in ipairs({
        function(s) s.fire("MERCHANT_CLOSED") end,
        function(s, g) g.SlashCmdList.EKOSYSTEM("reset all") end,
        function(s, g, core, merchant) merchant:Disable() end,
        function(s) s.combat = true end,
        function(s) s.merchant = false end,
        function(s) s.slots[2].stackCount = 2 end,
        function(s) s.prices["item:2"] = 99 end,
        function(s, g) g.EkoBagsDB.keep[2] = "item:2" end,
        function(s, g) g.issecretvalue = function(value) return value == "item:2" end end,
    }) do
        local s, g, core, merchant = quickClient(newClient, { quick = true, limit = 2 })
        s.item(1, 1, 1, 10)
        s.item(2, 2, 1, 20)
        s.afterSale = function() interrupt(s, g, core, merchant) end
        g.MerchantFrame:Show()
        s.fire("MERCHANT_SHOW")
        eq(#s.sold, 1)
        eq(s.slots[2].itemID, 2)
        eq(merchant.Merchant.quick:IsEnabled(), false)
        eq(#s.errors, 0)
    end

    for _, event in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "restricted", "error" }) do
        local s, g, _, merchant = quickClient(newClient)
        local calls = 0
        g.C_Container.UseContainerItem = function()
            calls = calls + 1
            if event == "error" then error("blocked") end
            if event == "restricted" then
                g.issecretvalue = function(value) return value == "hidden" end
                s.fire("ADDON_ACTION_BLOCKED", "EkoMerchants", "hidden")
                return
            end
            s.fire(event, "EkoMerchants", "C_Container.UseContainerItem()")
        end
        s.item(1, 1, 1, 10)
        s.item(2, 2, 1, 20)
        g.MerchantFrame:Show()
        s.fire("MERCHANT_SHOW")
        s.fire("MERCHANT_CLOSED")
        s.fire("MERCHANT_SHOW")
        eq(calls, 1)
        eq(merchant.Inventory.saleBlocked, true)
        eq(#s.errors, 0)
    end

    -- A normal return is not proof of a sale. Do not retry on any refresh.
    local s, g, core, merchant = quickClient(newClient, { quick = true, limit = 1 })
    local calls = 0
    g.C_Container.UseContainerItem = function()
        calls = calls + 1
        s.fire("MERCHANT_SHOW")
        s.fire("BAG_UPDATE_DELAYED")
    end
    s.item(1, 1, 1, 10)
    g.MerchantFrame:Show()
    s.fire("MERCHANT_SHOW")
    s.fire("ITEM_DATA_LOAD_RESULT")
    core.Refresh()
    eq(calls, 1)
    eq(#s.sold, 0)
    eq(merchant.Merchant.quick.label.text, merchant.L.limitReached)
end
