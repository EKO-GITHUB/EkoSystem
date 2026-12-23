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

-- Only the client's reply to the automatic request earns a chat line.
local function receipts(newClient, eq)
    local hidden = {}
    local function start(settings)
        local s, g, E, B = setup(newClient, settings)
        s.cost = 100
        g.issecretvalue = function(value) return value == hidden end
        g.GetRepairAllCost = function() return s.cost, s.cost ~= 0 end
        function s.reply(event)
            s.cost = 0
            s.fire(event or "UPDATE_INVENTORY_DURABILITY")
        end
        return s, g, E, B
    end
    -- Quick sell and blocked actions have chat lines of their own.
    local function costs(s, B)
        local found, prefix = {}, B.L.repaired:match("^(.-)%%s")
        for _, line in ipairs(s.messages) do
            if line:find(prefix, 1, true) then found[#found+1] = line end
        end
        return found
    end
    local function told(s, B, amount)
        local lines = costs(s, B)
        eq(#lines, 1)
        eq(lines[1]:find(B.L.repaired:format(amount), 1, true) ~= nil, true)
        eq(#s.errors, 0)
    end

    -- Any of the three events can carry the reply.
    for _, event in ipairs({ "UPDATE_INVENTORY_DURABILITY", "PLAYER_MONEY", "BAG_UPDATE_DELAYED" }) do
        local s, _, _, B = start()
        s.fire("MERCHANT_SHOW")
        s.fire(event)
        s.tick()
        eq(#costs(s, B), 0)
        s.reply(event)
        s.reply(event)
        told(s, B, "100")
        -- The next visit has its own quote and its own line.
        s.fire("MERCHANT_CLOSED")
        s.cost = 45
        s.fire("MERCHANT_SHOW")
        s.reply()
        eq(#costs(s, B), 2)
        eq(costs(s, B)[2]:find(B.L.repaired:format("45"), 1, true) ~= nil, true)
    end

    -- The reply can precede the return of the request.
    local s, g, E, B = start()
    g.RepairAllItems = function()
        s.reply()
        s.reply("PLAYER_MONEY")
        eq(#costs(s, B), 0)
    end
    s.fire("MERCHANT_SHOW")
    told(s, B, "100")

    -- Junk sold in the same visit changes the balance, never the amount.
    s, g, E, B = start({ quick = true })
    s.item(1, 10, 1, 20)
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 1)
    s.money = 120
    s.fire("PLAYER_MONEY")
    eq(#costs(s, B), 0)
    s.money = 20
    s.reply("PLAYER_MONEY")
    told(s, B, "100")

    -- A restricted quote says nothing. Wait for the next readable one.
    s, g, E, B = start()
    s.fire("MERCHANT_SHOW")
    s.cost = hidden
    s.fire("UPDATE_INVENTORY_DURABILITY")
    eq(#costs(s, B), 0)
    s.reply()
    told(s, B, "100")

    for _, interrupt in ipairs({
        function(s) s.fire("MERCHANT_CLOSED") end,
        function(s) s.merchant = false end,
        function(_, _, E, B) E.Edit(B, "account", "repair", false) end,
        function(_, _, _, B) B:Disable() end,
        function(s, _, _, B) s.fire("ADDON_ACTION_BLOCKED", B.name, "RepairAllItems()") end,
        -- The player's own repairs, from either purse or item by item.
        function(_, g) g.RepairAllItems() end,
        function(_, g) g.RepairAllItems(true) end,
        function(_, g) g.InRepairMode = function() return true end end,
        function(_, g) g.InRepairMode = function() return hidden end end,
        function(s, g)
            local quote = g.GetRepairAllCost
            g.GetRepairAllCost = function() error("unavailable") end
            s.fire("UPDATE_INVENTORY_DURABILITY")
            g.GetRepairAllCost = quote
        end,
    }) do
        local s, g, E, B = start()
        s.fire("MERCHANT_SHOW")
        eq(s.calls, 1)
        interrupt(s, g, E, B)
        s.reply()
        s.reply("PLAYER_MONEY")
        s.reply("BAG_UPDATE_DELAYED")
        s.tick()
        eq(#costs(s, B), 0)
        eq(#s.errors, 0)
    end

    -- A refused or failed request stays silent even if the quote then clears.
    for _, refuse in ipairs({
        function(s, B) s.fire("ADDON_ACTION_FORBIDDEN", B.name, "RepairAllItems()") end,
        function(s) s.fire("ADDON_ACTION_BLOCKED", hidden, hidden) end,
        function(s) s.fire("MERCHANT_CLOSED") end,
        function() error("blocked") end,
    }) do
        local s, g, _, B = start()
        g.RepairAllItems = function()
            s.reply()
            refuse(s, B)
        end
        s.fire("MERCHANT_SHOW")
        s.reply()
        eq(#costs(s, B), 0)
    end

    -- Too little money or nothing to repair never expects a reply.
    for _, set in ipairs({ function(s) s.money = 99 end, function(s) s.cost = 0 end }) do
        local s, _, _, B = start()
        set(s)
        s.fire("MERCHANT_SHOW")
        s.reply()
        eq(s.calls, 0)
        eq(#costs(s, B), 0)
    end

    -- A missing formatter or hook must not cost the player the repair.
    s, g, E, B = start()
    g.GetMoneyString = nil
    s.fire("MERCHANT_SHOW")
    s.reply()
    eq(s.calls, 1)
    eq(#costs(s, B), 0)
    s, g, E, B = start()
    g.hooksecurefunc = nil
    s.fire("MERCHANT_SHOW")
    s.reply()
    told(s, B, "100")
end

return function(newClient, eq)
    receipts(newClient, eq)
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
