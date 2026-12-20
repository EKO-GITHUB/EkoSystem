local client = dofile("tests/merchant/fixtures/quick_sell.lua")

local function setup(newClient, settings)
    local s, g, E, B = client(newClient, settings or {})
    s.calls, s.money = 0, 100
    g.CanMerchantRepair = function() return true end
    g.GetRepairAllCost = function() return 100, true end
    g.RepairAllItems = function() s.calls = s.calls+1 end
    g.MerchantFrame:Show()
    return s, g, E, B
end

return function(newClient, eq)
    local hidden = {}
    for _, unsafe in ipairs({
        function(s) s.merchant = false end,
        function(s) s.combat = true end,
        function(s) s.cursor = "item" end,
        function(s) s.money = 99 end,
        function(s) s.money = hidden end,
        function(s, g) g.TradeFrame:Show() end,
        function(s, g) g.MerchantFrame.forbidden = true end,
        function(s, g) g.MerchantFrame.selectedTab = 2 end,
        function(s, g) g.InRepairMode = function() return true end end,
        function(s, g) g.C_PlayerInteractionManager = nil end,
        function(s, g) g.CanMerchantRepair = nil end,
        function(s, g) g.CanMerchantRepair = function() return false end end,
        function(s, g) g.CanMerchantRepair = function() return hidden end end,
        function(s, g) g.GetRepairAllCost = nil end,
        function(s, g) g.GetRepairAllCost = function() return 0, true end end,
        function(s, g) g.GetRepairAllCost = function() return 100, false end end,
        function(s, g) g.GetRepairAllCost = function() return 100, hidden end end,
        function(s, g) g.GetRepairAllCost = function() return hidden, true end end,
        function(s, g) g.GetRepairAllCost = function() return 0/0, true end end,
        function(s, g) g.GetRepairAllCost = function() error("unavailable") end end,
        function(s, g) g.GetMoney = nil end,
        function(s, g) g.GetMoney = function() s.merchant = false return 100 end end,
        function(s, g) g.GetMoney = function() s.fire("MERCHANT_CLOSED") return 100 end end,
        function(s, g) g.RepairAllItems = nil end,
    }) do
        local s, g, E = setup(newClient)
        g.issecretvalue = function(value) return value == hidden end
        unsafe(s, g)
        s.fire("MERCHANT_SHOW")
        s.merchant, s.cursor, s.combat, s.money = true, nil, false, 500
        E.Refresh()
        s.fire("PLAYER_REGEN_ENABLED")
        s.fire("MERCHANT_UPDATE")
        s.fire("PLAYER_MONEY")
        s.tick()
        eq(s.calls, 0)
        eq(#s.errors, 0)
    end

    -- A stale quote cannot charge the next merchant visit a second time.
    local switched, g = setup(newClient)
    g.GetMoney = function()
        g.GetMoney = function() return 100 end
        switched.fire("MERCHANT_CLOSED")
        switched.fire("MERCHANT_SHOW")
        return 100
    end
    switched.fire("MERCHANT_SHOW")
    eq(switched.calls, 1)

    -- A late-loaded window must still allow the first valid visit.
    local late = newClient()
    local env, frame = late.env, late.env.MerchantFrame
    env.MerchantFrame, late.merchant = nil, true
    late.load(false, "EkoBags")
    late.fire("PLAYER_LOGIN")
    env.MerchantFrame = frame
    late.money, late.calls = 100, 0
    env.CanMerchantRepair = function() return true end
    env.GetRepairAllCost = function() return 100, true end
    env.RepairAllItems = function() late.calls = late.calls+1 end
    frame:Show()
    late.fire("MERCHANT_SHOW")
    eq(late.calls, 1)

    -- A refusal only stops auto-repair. Selling still gets its own visit.
    for _, event in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "restricted", "error" }) do
        local s, g, E, B = setup(newClient, { quick = true })
        g.issecretvalue = function(value) return value == hidden end
        g.RepairAllItems = function()
            s.calls = s.calls+1
            if event == "restricted" then return s.fire("ADDON_ACTION_BLOCKED", hidden, hidden) end
            if event == "error" then error("blocked") end
            s.fire(event, B.name, "RepairAllItems()")
        end
        s.fire("ADDON_ACTION_BLOCKED", "OtherAddon", "RepairAllItems()")
        s.item(1, 10, 1, 20)
        s.fire("MERCHANT_SHOW")
        eq(B.Repair.blocked, true)
        eq(#s.sold, 1)
        s.fire("MERCHANT_CLOSED")
        E.Refresh()
        s.fire("MERCHANT_SHOW")
        eq(s.calls, 1)
        eq(B.failed, nil)
        eq(#s.errors, 0)
    end

    local s, g, E, B = setup(newClient, { repair = false })
    g.MerchantFrame:Hide()
    eq(next(B.Repair.events), nil)
    g.CanMerchantRepair = function() error("disabled") end
    s.fire("MERCHANT_SHOW")
    eq(#E.Diagnostics.List(), 0)
    g.CanMerchantRepair = function() return true end
    g.SlashCmdList.EKOSYSTEM("reset all")
    eq(B.settings.repair, true)
    g.MerchantFrame:Show()
    s.fire("MERCHANT_SHOW")
    E.Undo()
    eq(B.settings.repair, false)
    eq(s.calls, 0)
    eq(#E.Diagnostics.List(), 0)
end
