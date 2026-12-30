local drag = dofile("tests/merchant/fixtures/drag.lua")

local function setup(newClient)
    local s = newClient()
    drag(s)
    local g = s.env
    local host = g.ContainerFrameCombinedBags
    local buttons = s.addBag(0, 3, 1)
    local item = s.item(1, 21, 2, 8)
    g.EkoUIDB = { values = { account = { account = { EkoMerchants = { quick = true } } } } }
    local E, _, M = s.load(false, "EkoBags")
    s.fire("PLAYER_LOGIN")
    g.ContainerFrame_GenerateFrame(host)
    return s, g, E, M, item, s.dropTarget("sell"), buttons
end

return function(newClient, eq)
    local s, g, E, M, item, sell, buttons = setup(newClient)
    local function drop() sell.handlers.OnReceiveDrag(sell) end
    drop()
    s.cursor = "spell"
    drop()
    s.cursor = nil
    s.pick(0, 1)
    sell.handlers.OnClick(sell, "RightButton")
    local secret = {}
    g.issecretvalue = function(value) return value == secret end
    local function reject(t, key, value)
        local old = t[key]
        t[key] = value
        drop()
        t[key] = old
        eq(s.held, item)
        eq(s.clears, 0)
        eq(M.Rules.get(21), nil)
    end
    for _, frame in ipairs({ g.TradeFrame, g.BankFrame }) do
        frame:Show()
        drop()
        frame:Hide()
    end
    for _, bag in ipairs({ -1, 6, 12, 0.1, secret }) do reject(s, "bag", bag) end
    for _, slot in ipairs({ 0, 2, 4, 0.1, secret }) do reject(s, "slot", slot) end
    for _, field in ipairs({ "itemID", "quality", "itemName", "hyperlink", "stackCount", "isFiltered", "isLocked" }) do
        reject(item, field, secret)
    end
    reject(item, "isFiltered", true)
    reject(item, "stackCount", 0)
    reject(item, "quality", nil)
    reject(s, "combat", true)
    reject(M.settings, "quick", false)
    reject(s.slots, 1, secret)
    reject(s.slots, 1, nil)
    reject(g, "ClearCursor", nil)
    reject(g, "GetCursorInfo", function() return "item", 22 end)
    reject(g, "GetCursorInfo", function() return "item", 21, "item:22" end)
    reject(g, "GetCursorInfo", function() return "item", 21, secret end)
    reject(g, "GetCursorInfo", function() return secret end)
    reject(g, "GetCursorInfo", function() error("unavailable") end)
    reject(g, "C_Cursor", nil)
    reject(g.C_Cursor, "GetCursorItem", function() return secret end)
    reject(g.C_Cursor, "GetCursorItem", function() return {} end)
    reject(g.C_Cursor, "GetCursorItem", function() return { GetBagAndSlot = function() end } end)
    local reads = 0
    reject(g.C_Cursor, "GetCursorItem", function()
        reads = reads+1
        return { GetBagAndSlot = function() return 0, reads end }
    end)
    reject(g.C_Container, "GetContainerItemID", function() return 22 end)
    reject(g.C_Container, "GetContainerItemID", function() return secret end)
    reject(g, "ContainerFrameUtil_GetItemButtonAndContainer", function() return buttons[2], g.ContainerFrameCombinedBags end)
    reject(buttons[1], "forbidden", true)
    reject(g.ContainerFrameCombinedBags, "forbidden", true)
    g.ContainerFrameCombinedBags:Hide()
    drop()
    eq(s.clears, 0)
    -- Only the thrown API failure above warrants a diagnostic. Inaccessible
    -- values and invalid drops stay quiet and never edit a rule.
    eq(#s.messages, 1)
    eq(#E.Diagnostics.List(), 1)
    eq(E.Diagnostics.List()[1].event, "Take")
    eq(#s.errors, 0)
    eq(#s.sold, 0)

    -- Edit between the merchant event and the native window appearing.
    -- The captured opening selection must never be sold after the drop.
    s, g, E, M, item, sell = setup(newClient)
    s.merchant = true
    s.fire("MERCHANT_SHOW")
    s.pick(0, 1)
    drop()
    eq(M.Rules.get(21), "sell")
    g.MerchantFrame:Show()
    s.tick()
    eq(#s.sold, 0)
    eq(M.Merchant.quick:IsEnabled(), true)

    -- Returning normally does not prove that the held item was returned.
    for _, change in ipairs({
        function(c) c.env.ClearCursor = function() end end,
        function(c) c.env.ClearCursor = function() c.env.GetCursorInfo = function() return nil end end end,
        function(c) c.onClear = function() c.item(1, 22, 2, 5) end end,
        function(c) c.onClear = function() c.slots[1].stackCount = 1 end end,
        function(c) c.onClear = function() c.combat = true end end,
        function(c) c.onClear = function() c.env.BankFrame:Show() end end,
        function(c) c.onClear = function() c.env.ContainerFrameCombinedBags:Hide() end end,
        function(c) c.onClear = function() c.cursor = "spell" end end,
    }) do
        s, g, E, M, item, sell = setup(newClient)
        s.pick(0, 1)
        change(s)
        drop()
        eq(M.Rules.get(21), nil)
        eq(M.Rules.get(22), nil)
        eq(#s.messages, 0)
        eq(#s.sold, 0)
        eq(#s.errors, 0)
    end

    -- The price is checked on release. A known missing price is explained once.
    for _, field in ipairs({ "hasNoValue", "price" }) do
        s, g, E, M, item, sell = setup(newClient)
        local db, revision, undo = g.EkoBagsDB, M.Rules.revision, E.undo
        s.pick(0, 1)
        s.onClear = function()
            if field == "price" then s.prices[item.hyperlink] = 0 else item.hasNoValue = true end
        end
        drop()
        eq(g.EkoBagsDB, db)
        eq(M.Rules.get(21), nil)
        eq(M.Rules.revision, revision)
        eq(E.undo, undo)
        eq(#s.messages, 1)
        eq(s.messages[1]:find(M.L.unpricedJunk:format(item.hyperlink), 1, true) ~= nil, true)
        eq(#s.sold, 0)
        eq(#s.errors, 0)
    end

    for _, event in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "error" }) do
        s, g, E, M, item, sell = setup(newClient)
        local reset = s.dropTarget("reset")
        M.Rules.set(21, "protected", "keep")
        local undo = E.undo
        s.pick(0, 1)
        local calls = 0
        g.ClearCursor = function()
            calls = calls+1
            if event == "error" then error("blocked") end
            s.fire(event, M.name, "ClearCursor()")
        end
        reset.handlers.OnReceiveDrag(reset)
        E.Refresh()
        drop()
        eq(calls, 1)
        eq(sell:IsVisible(), false)
        eq(reset:IsVisible(), false)
        eq(M.Rules.get(21), "keep")
        eq(E.undo, undo)
        eq(not not M.Inventory.saleAvailable(), true)
        eq(#s.errors, 0)
    end

    -- A replacement stack after cancellation cannot lose either ID's rule.
    s, g, E, M, item, sell = setup(newClient)
    local reset = s.dropTarget("reset")
    M.Rules.set(21, "A", "keep")
    s.prices["item:22"] = 8
    M.Rules.set(22, "B", "sell")
    s.pick(0, 1)
    s.onClear = function() s.item(1, 22, 2, 8) end
    reset.handlers.OnClick(reset, "LeftButton")
    eq(M.Rules.get(21), "keep")
    eq(M.Rules.get(22), "sell")
    eq(#s.messages, 0)
    eq(#s.sold, 0)
end
