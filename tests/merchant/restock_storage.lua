local shop = dofile("tests/merchant/fixtures/restock.lua")
local vendor = { { id = 1, price = 10 }, { id = 2, price = 30, bundle = 5 } }

return function(newClient, eq)
    local function stored(s, id)
        local layer = s.env.EkoUIDB.values.character
        local row = layer and layer[id or "Player-1"]
        return row and row.EkoMerchants and row.EkoMerchants.restockItems
    end
    local function text(s)
        local parts = {}
        for _, entry in ipairs(s.R.items()) do parts[#parts+1] = entry.id .. "=" .. entry.amount .. entry.name end
        return table.concat(parts, " ")
    end

    -- Off by default: no listeners, frames, hooks or purchases, even with a list.
    local s, g, E, M = shop(newClient, eq, { vendor = vendor, settings = {}, list = { { id = 1, amount = 20, name = "A" } } })
    local buy = g.BuyMerchantItem
    eq(M.settings.restock, false)
    eq(next(s.R.events), nil)
    s.open()
    s.fire("BAG_UPDATE_DELAYED")
    eq(next(s.R.events), nil)
    eq(s.R.button, nil)
    eq(s.R.set(1, 5), false)
    eq(s.R.goods(), nil)
    M.RestockList.open()
    eq(g.EkoMerchantsRestock, nil)
    eq(g.BuyMerchantItem, buy)
    -- It works alone, with every other option off.
    eq(M.Merchant.active, false)
    s.close()
    E.Edit(M, "character", "restock", true)
    eq(M.Merchant.active, false)
    local events = 0
    for _ in pairs(s.R.events) do events = events+1 end
    eq(events, 4)
    s.open()
    eq(s.R.open.point[2], g.MerchantFrame)
    eq(s.R.button:IsVisible(), true)
    eq(#s.requests, 0)
    s.close()
    events = 0
    for _ in pairs(s.R.events) do events = events+1 end
    eq(events, 4)
    M:Disable()
    eq(next(s.R.events), nil)
    s.open()
    eq(s.R.open:IsVisible(), false)
    eq(#s.errors, 0)

    -- The buttons continue the column without gaps.
    s, g, E, M = shop(newClient, eq, { vendor = vendor, list = { { id = 1, amount = 20, name = "A" } } })
    s.open()
    local function above(frame)
        eq(s.R.open:IsVisible(), true)
        eq(s.R.button.point[2], s.R.open)
        eq(s.R.button.point[5], -4)
        eq(s.R.open.point[2], frame)
        eq(s.R.open.point[3], frame == g.MerchantFrame and "TOPRIGHT" or "BOTTOMLEFT")
    end
    above(g.MerchantFrame)
    E.Edit(M, "account", "junk", true)
    above(s.button(M.L.review))
    E.Edit(M, "account", "quick", true)
    above(M.Merchant.quick)
    E.Edit(M, "account", "junk", false)
    above(M.Merchant.quick)
    s.close()
    s.open(true)
    above(M.Merchant.quick)
    E.Edit(M, "account", "quick", false)
    above(g.MerchantFrame)

    -- Copy on edit in the character's own profile, with Undo.
    s, g, E, M = shop(newClient, eq, { vendor = vendor })
    local R = s.R
    eq(#R.items(), 0)
    eq(R.set(1, 20, "Rune"), true)
    local first = stored(s)
    eq(first[1].id, 1)
    eq(first[1].amount, 20)
    eq(first[1].name, "Rune")
    eq(R.set(2, 40, "Candle"), true)
    eq(#first, 1)
    eq(text(s), "1=20Rune 2=40Candle")
    eq(R.set(1, 25), true)
    eq(first[1].amount, 20)
    eq(text(s), "1=25Rune 2=40Candle")
    E.Undo()
    eq(text(s), "1=20Rune 2=40Candle")
    eq(R.set(1), true)
    eq(text(s), "2=40Candle")
    E.Undo()
    eq(text(s), "1=20Rune 2=40Candle")
    eq(E.undo, nil)
    eq(E.db.values.account.account.EkoMerchants.restockItems, nil)
    -- Reject anything that is not a whole number from 1 to 9999, a missing
    -- entry without a name and an edit that changes nothing.
    for _, amount in ipairs({ 0, -1, 1.5, 10000, 0/0, math.huge, "20", {}, false }) do eq(R.set(1, amount), false) end
    for _, id in ipairs({ 0, -1, 1.5, "1", {} }) do eq(R.set(id, 5, "Rune"), false) end
    eq(R.set(1, 20), false)
    eq(R.set(3, 5), false)
    eq(R.set(3), false)
    eq(E.undo, nil)
    s.combat = true
    eq(R.set(1, 5), false)
    s.combat = false
    eq(text(s), "1=20Rune 2=40Candle")
    eq(R.set(1, 9999), true)
    eq(R.set(3, 1, "|cffff0000Red|r"), true)
    eq(text(s), "1=9999Rune 2=40Candle 3=1#3")
    -- At most forty entries.
    for id = 4, 60 do R.set(id, 1, "Item") end
    eq(#R.items(), 40)
    eq(R.set(61, 1, "Item"), false)
    eq(R.set(1), true)
    eq(R.set(61, 1, "Item"), true)

    -- Reset clears every character's list and one Undo restores them.
    g.SlashCmdList.EKOSYSTEM("reset all")
    eq(#R.items(), 0)
    eq(stored(s), nil)
    eq(M.settings.restock, false)
    E.Undo()
    eq(#R.items(), 40)
    eq(M.settings.restock, true)

    -- Another character never sees this list, even with the account switch on.
    local other = newClient()
    other.env.EkoUIDB = g.EkoUIDB
    other.env.UnitGUID = function() return "Player-2" end
    local _, _, second = other.load(false, "EkoBags")
    other.fire("PLAYER_LOGIN")
    eq(second.settings.restock, true)
    eq(#second.Restock.items(), 0)
    eq(second.Restock.set(7, 3, "Arrow"), true)
    eq(#second.Restock.items(), 1)
    eq(#g.EkoUIDB.values.character["Player-1"].EkoMerchants.restockItems, 40)
    eq(#g.EkoUIDB.values.character["Player-2"].EkoMerchants.restockItems, 1)
    -- Without an identity there is no list and nothing to buy.
    s, g, E, M = shop(newClient, eq, { vendor = vendor, list = { { id = 1, amount = 20, name = "A" } },
        prepare = function(_, env) env.UnitGUID = function() end end })
    eq(#s.R.items(), 0)
    eq(s.R.set(1, 5, "A"), false)
    s.open()
    eq(s.R.button:IsVisible(), false)
    s.clickButton(s.R.open)
    eq(g.EkoMerchantsRestock, nil)
    eq(s.messages[#s.messages]:find(E.L.unavailable, 1, true) ~= nil, true)
    eq(E.db.values.character["Player-1"].EkoMerchants.restockItems[1].id, 1)

    -- Damaged saved entries are dropped on read. The rest stays usable.
    for _, saved in ipairs({ false, "text", 5, { 1, "x", false } }) do
        s = shop(newClient, eq, { vendor = vendor, list = saved })
        eq(#s.R.items(), 0)
        s.open()
        eq(s.R.button:IsVisible(), false)
        eq(#s.errors, 0)
    end
    s = shop(newClient, eq, { vendor = vendor, list = {
        { id = 1, amount = 20, name = 7 }, { id = 1, amount = 90, name = "Again" }, { id = 2, amount = 0, name = "B" },
        { id = 3, amount = 2.5, name = "C" }, { id = "4", amount = 5, name = "D" }, { id = 5, amount = 5, name = "E", extra = {} },
        { amount = 5 }, { id = 6 }, { id = 7, amount = 10000, name = "F" }, { id = 2^40, amount = 1, name = "G" }, "junk",
        { id = 8, amount = 9999, name = "" },
    } })
    eq(text(s), "1=20#1 5=5E 8=9999#8")
    s.open()
    eq(s.R.evaluate().rows[1].name, "#1")
    eq(s.R.evaluate().total, 200)
    -- An edit writes only the checked entries.
    eq(s.R.set(1, 21), true)
    eq(#stored(s), 3)
    eq(#s.errors, 0)
    eq(#s.requests, 0)

    -- The list survives a reload.
    s, g = shop(newClient, eq, { vendor = vendor })
    s.R.set(1, 15, "Rune")
    local reload = newClient()
    reload.env.EkoUIDB = g.EkoUIDB
    local _, _, restored = reload.load(false, "EkoBags")
    reload.fire("PLAYER_LOGIN")
    eq(restored.Restock.items()[1].amount, 15)
    eq(restored.Restock.items()[1].name, "Rune")
end
