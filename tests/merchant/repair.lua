return function(newClient, eq)
    local s = newClient()
    local g = s.env
    local calls, damage = 0, 100
    g.CanMerchantRepair = function() return true end
    g.GetRepairAllCost = function() return damage, damage > 0 end
    g.RepairAllItems = function(...)
        calls = calls + 1
        s.guild = select("#", ...) > 0
        s.fire("MERCHANT_SHOW")
        s.fire("MERCHANT_UPDATE")
    end
    local E, _, B = s.load(false, "EkoBags")
    s.fire("PLAYER_LOGIN")
    eq(B.settings.repair, true)
    eq(B.Merchant.active, false)
    eq(B.settings.quick, false)
    s.merchant, s.money = true, 100
    E.OpenModule(B)
    local f = g.EkoSystemOptions
    E.Widgets.ApplyFont(nil, 20)
    f.search:SetText("EkoMerchants " .. B.L.repair)
    eq(f.results[1].result.key, "repair")
    f.search.handlers.OnEnterPressed(f.search)
    local row = f.rows.EkoMerchants[8]
    eq(row.focus:IsVisible(), true)
    eq(row.value, true)
    eq(row.title:GetUnboundedStringWidth() <= row.title:GetWidth(), true)
    eq(f.hint.text, B.L.repairHint)
    eq(f.hint:GetStringHeight() <= f.hint:GetHeight(), true)
    eq(calls, 0)
    -- The interaction can already be live before Blizzard shows the window.
    s.fire("MERCHANT_SHOW")
    g.MerchantFrame:Show()
    s.fire("MERCHANT_SHOW")
    -- Money and bags can change before the repair itself is known.
    s.fire("PLAYER_MONEY")
    s.fire("BAG_UPDATE_DELAYED")
    eq(#s.messages, 0)
    damage, s.money = 0, 7
    s.fire("UPDATE_INVENTORY_DURABILITY")
    eq(#s.messages, 1)
    eq(s.messages[1]:find(B.L.repaired:format("100"), 1, true) ~= nil, true)
    eq(s.messages[1]:find(B.name, 1, true) ~= nil, true)
    s.fire("UPDATE_INVENTORY_DURABILITY")
    s.fire("PLAYER_MONEY")
    s.fire("BAG_UPDATE_DELAYED")
    damage, s.money = 100, 100
    E.Refresh()
    s.tick()
    eq(calls, 1)
    eq(s.guild, false)
    eq(#s.sold, 0)
    s.click(E.L.character)
    s.clickButton(row.toggle)
    eq(B.settings.repair, false)
    eq(next(B.Repair.events), nil)
    eq(row.path:IsVisible(), true)
    s.fire("MERCHANT_CLOSED")
    s.fire("MERCHANT_SHOW")
    eq(calls, 1)
    s.clickButton(row.reset)
    eq(B.settings.repair, true)
    s.fire("MERCHANT_SHOW")
    eq(calls, 1)
    E.Undo()
    eq(B.settings.repair, false)
    E.Edit(B, "character", "repair", nil)
    s.fire("MERCHANT_CLOSED")
    s.fire("MERCHANT_SHOW")
    eq(calls, 2)
    eq(#s.messages, 1)
    B:Disable()
    damage = 0
    s.fire("UPDATE_INVENTORY_DURABILITY")
    damage = 100
    eq(next(B.Repair.events), nil)
    s.fire("MERCHANT_CLOSED")
    s.fire("MERCHANT_SHOW")
    E.Refresh()
    s.fire("MERCHANT_SHOW")
    eq(calls, 2)
    eq(#s.messages, 1)
    eq(#E.Diagnostics.List(), 0)
end
