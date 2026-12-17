-- Merchant observations use Blizzard's oldest-first buyback order. Keep the
-- two event sources independent so either may arrive before the other.
return function(newClient, eq, forever, junkBadge)
    local function client(saved, prepare)
        local s = newClient(forever, "enUS")
        local g = s.env
        if saved then g.EkoUIDB, g.EkoBagsDB = saved.EkoUIDB, saved.EkoBagsDB end
        local list = {}
        g.GetNumBuybackItems = function() return #list end
        g.GetBuybackItemInfo = function(i)
            local row = list[i]
            return "item:" .. row.id, 1000, 20, row.count, -1, true, false
        end
        g.C_MerchantFrame = { GetBuybackItemID = function(i) return list[i].id end }
        function s.append(id, count)
            if #list == 12 then table.remove(list, 1) end
            list[#list+1] = { id = id, count = count }
        end
        function s.acquire(slot, id, count, quality)
            local item = s.item(slot, id, count, 10)
            item.quality = quality or 2
            s.quality[item.hyperlink] = item.quality
            s.fire("BAG_UPDATE_DELAYED")
            return item
        end
        function s.open(hidden)
            s.merchant = true
            if not hidden then g.MerchantFrame:Show() end
            s.fire("MERCHANT_SHOW")
            if hidden then g.MerchantFrame:Show() end
        end
        function s.close()
            s.merchant = false
            g.MerchantFrame:Hide()
            s.fire("MERCHANT_CLOSED")
        end
        function s.sell(slot, bagFirst)
            local item = s.slots[slot]
            if bagFirst then
                s.slots[slot] = nil
                s.fire("BAG_UPDATE_DELAYED")
            end
            s.append(item.itemID, item.stackCount)
            s.fire("MERCHANT_UPDATE")
            if not bagFirst then
                s.slots[slot] = nil
                s.fire("BAG_UPDATE_DELAYED")
            end
        end
        function s.count(id)
            local db = g.EkoBagsDB
            return db and db.junkVisits and db.junkVisits[id]
        end
        if prepare then prepare(s, g) end
        local core, _, merchant = s.load(false, "EkoBags")
        s.fire("PLAYER_LOGIN")
        return s, g, core, merchant, list
    end

    -- Search, scoped activation and defaults work without either selling UI.
    local s, g, E, M = client()
    eq(M.settings.learn, false)
    eq(next(M.Learning.events), nil)
    E.Toggle()
    local options = g.EkoSystemOptions
    options.search:SetText("Learn which items are junk")
    eq(options.results[1].result.key, "learn")
    E.Edit(M, "account", "learn", true)
    E.Edit(M, "character", "learn", false)
    eq(next(M.Learning.events), nil)
    E.Edit(M, "character", "learn", nil)
    eq(M.Learning.events.MERCHANT_UPDATE, true)
    eq(M.Merchant.active, false)
    eq(M.settings.quick, false)
    eq(M.settings.junk, false)
    for i = 1, 5 do
        if i == 3 then
            s, g, E, M = client(g)
            eq(s.count(101), 2)
        end
        s.acquire(1, 101, i)
        s.acquire(2, 101, 2)
        s.open(i == 2)
        s.sell(1, true)
        s.fire("MERCHANT_SHOW")
        E.Refresh()
        s.sell(2)
        s.fire("MERCHANT_UPDATE")
        s.fire("BAG_UPDATE_DELAYED")
        eq(M.Rules.get(101), nil)
        s.close()
        s.close()
        if i < 5 then eq(s.count(101), i) end
    end
    eq(s.count(101), nil)
    eq(M.Rules.get(101), "sell")
    eq(g.EkoBagsDB.sell[101], "item:101")
    eq(#s.messages, 1)
    eq(s.messages[1]:find(M.L.learned:format("item:101"), 1, true) ~= nil, true)
    eq(#s.sent, 0)
    eq(#s.sold, 0)
    eq(M.settings.quick, false)
    eq(M.Merchant.quick, nil)
    E.Edit(M, "account", "learn", false)
    eq(next(M.Learning.events), nil)
    eq(M.Rules.get(101), "sell")
    E.Undo()
    eq(M.settings.learn, true)
    M.Rules.set(101, "item:101", nil)
    s.acquire(1, 101, 1)
    s.open()
    s.sell(1)
    s.close()
    eq(s.count(101), 1)
    eq(M.Rules.get(101), nil)
    M.Rules.set(101, "item:101", "keep")
    eq(s.count(101), nil)
    E.Undo()
    eq(s.count(101), 1)
    M.Rules.set(101, "item:101", "keep")
    s.acquire(1, 101, 1)
    s.open()
    s.sell(1)
    s.close()
    eq(M.Rules.get(101), "keep")
    eq(s.count(101), nil)
    eq(#s.errors, 0)

    -- Fill and roll the list, including duplicate old receipts. Sell two IDs
    -- one at a time across bags, without depending on net gold changes.
    s, g, E, M = client()
    E.Edit(M, "account", "learn", true)
    for i = 1, 12 do s.append(i == 11 and 201 or i, 1) end
    s.acquire(1, 201, 1)
    s.acquire(2, 202, 2)
    s.acquire(3, 201, 4)
    local last = E.LastBag()
    s.sizes[last], s.contents[last] = 1, { s.slots[3] }
    s.slots[3] = nil
    s.fire("BAG_UPDATE_DELAYED")
    s.open()
    s.sell(1)
    s.sell(2, true)
    s.contents[last][1] = nil
    s.append(201, 4)
    s.fire("MERCHANT_UPDATE")
    s.fire("BAG_UPDATE_DELAYED")
    s.close()
    eq(s.count(201), 1)
    eq(s.count(202), 1)
    g.SlashCmdList.EKOSYSTEM("reset all")
    eq(s.count(201), nil)
    eq(next(M.Learning.events), nil)
    E.Undo()
    eq(M.settings.learn, true)
    eq(s.count(201), 1)
    eq(s.count(202), 1)

    -- New IDs still make progress at the storage limit. Neither the most
    -- advanced counts nor permanent rules may be evicted to make room.
    local db = g.EkoBagsDB
    db.keep[9999], db.junkVisits = "protected", {}
    for id = 1, 1024 do db.junkVisits[id] = 2 end
    db.junkVisits[77] = 1
    s.acquire(1, 2001, 1)
    s.open()
    s.sell(1)
    s.close()
    eq(s.count(2001), 1)
    eq(s.count(77), nil)
    eq(s.count(1), 2)
    eq(M.Rules.get(9999), "keep")

    -- From one visit short of promotion, each ambiguous case must stay short.
    local function reject(change, prepare)
        local s, g, E, M, list = client(nil, function(state, env)
            env.EkoBagsDB = { version = 1, junkVisits = { [301] = 4 } }
            if prepare then prepare(state, env) end
        end)
        E.Edit(M, "character", "learn", true)
        s.acquire(1, 301, 3)
        change(s, g, E, M, list)
        s.close()
        eq(s.count(301), 4)
        eq(M.Rules.get(301), nil)
        eq(#s.errors, 0)
    end
    local function sold(s) s.open() s.sell(1) end
    local function disappeared(s)
        s.open()
        s.slots[1] = nil
        s.fire("BAG_UPDATE_DELAYED")
        s.fire("MERCHANT_UPDATE")
    end
    reject(disappeared)
    reject(function(s) s.append(301, 3) disappeared(s) end)
    reject(function(s) for i = 1, 12 do s.append(301, 3) end disappeared(s) end)
    reject(function(s)
        for i = 1, 12 do s.append(i, 1) end
        s.open()
        for i = 1, 11 do s.append(i+12, 1) end
        s.sell(1)
    end)
    reject(function(s) s.open() s.append(301, 3) s.fire("MERCHANT_UPDATE") end)
    reject(function(s) s.open() s.slots[1] = nil s.append(301, 3) s.fire("BAG_UPDATE_DELAYED") end)
    reject(function(s) s.open() s.slots[1] = nil s.append(301, 3) s.fire("MERCHANT_UPDATE") end)
    reject(function(s) s.acquire(2, 301, 1) sold(s) end)
    reject(function(s) s.acquire(2, 301, 1) sold(s) s.slots[2] = nil s.fire("BAG_UPDATE_DELAYED") end)
    reject(function(s) s.open() s.slots[1].stackCount = 1 s.sell(1) end)
    reject(function(s) s.open() s.slots[1].stackCount = 4 s.sell(1) end)
    reject(function(s) s.open() s.slots[2], s.slots[1] = s.slots[1], nil s.fire("BAG_UPDATE_DELAYED") end)
    reject(function(s) sold(s) s.acquire(1, 301, 3) end)
    reject(function(s) sold(s) s.item(1, 301, 3, 10) end)
    reject(function(s, _, _, _, list)
        sold(s)
        table.remove(list)
        s.fire("MERCHANT_UPDATE")
        s.acquire(1, 301, 3)
        s.sell(1)
    end)
    reject(function(s, _, _, _, list)
        sold(s)
        table.remove(list)
        s.acquire(1, 301, 3)
        s.close()
        sold(s)
    end)
    reject(function(s) s.slots[1].quest = true sold(s) end)
    reject(function(s) s.slots[1].isLocked = true sold(s) end)
    reject(function(s) s.slots[1].purchase = { money = 1 } sold(s) end)
    reject(function(s) s.prices["item:301"] = nil sold(s) end)
    reject(function(s) s.excluded[0] = true sold(s) end)
    reject(function(s) sold(s) s.fire("BAG_SLOT_FLAGS_UPDATED") end)
    reject(function(s) sold(s) s.fire("PLAYER_REGEN_DISABLED") end)
    reject(function(s) sold(s) s.fire("PLAYER_LEAVING_WORLD") end)
    reject(function(s) sold(s) s.fire("PLAYER_ENTERING_WORLD") end)
    reject(function(s) sold(s) s.merchant = false s.fire("MERCHANT_UPDATE") end)
    reject(function(s, g) sold(s) g.MerchantFrame:Hide() s.fire("BAG_UPDATE_DELAYED") end)
    reject(function(s, g) sold(s) g.MerchantFrame.selectedTab = 2 s.fire("MERCHANT_UPDATE") end)
    reject(function(s, g) g.InRepairMode = function() return true end sold(s) end)
    reject(function(s, g) g.issecretvalue = function(v) return v == 301 end sold(s) end)
    reject(function(s, g) sold(s) s.sizes[0] = "unknown" end)
    reject(function(s, g) sold(s) g.C_Container.GetContainerItemInfo = function() error("restricted") end end)
    reject(function(s, g) s.open() g.GetBuybackItemInfo = function() end s.sell(1) end)
    reject(function(s, g) s.open() g.C_MerchantFrame.GetBuybackItemID = function() return nil end s.sell(1) end)
    reject(function(s, g) s.open() g.GetNumBuybackItems = function() return 13 end s.sell(1) end)
    reject(function(s, g)
        s.open()
        g.GetBuybackItemInfo = function() return nil, nil, nil, "hidden" end
        g.issecretvalue = function(v) return v == "hidden" end
        s.sell(1)
    end)
    reject(sold, function(_, g) g.GetNumBuybackItems = nil end)
    reject(sold, function(_, g) g.C_MerchantFrame = nil end)
    reject(sold, function(_, g)
        g.C_EventUtils = { IsEventValid = function(event) return event ~= "MERCHANT_UPDATE" end }
    end)
    reject(sold, function(_, g) g.EkoBagsDB.version = 2 end)
    reject(sold, function(s) s.item(1, 301, 3, 10) end)
    reject(function(s, g) sold(s) g.EkoBagsDB.version = 2 end)
    reject(function(s, g, E, M) sold(s) M:Disable() eq(next(M.Learning.events), nil) end)
    reject(function(s, g, E, M) sold(s) E.Edit(M, "character", "learn", false) E.Undo() end)
    reject(function(s, g, E) sold(s) g.SlashCmdList.EKOSYSTEM("reset all") E.Undo() end)

    -- A manual change wins even after both pieces of evidence arrived.
    -- Removing that rule cannot resurrect the four old observations.
    s, g, E, M = client()
    E.Edit(M, "account", "learn", true)
    g.EkoBagsDB = { version = 1, junkVisits = { [301] = 4 } }
    s.acquire(1, 301, 3)
    sold(s)
    M.Rules.set(301, "item:301", "keep")
    M.Rules.set(301, "item:301", nil)
    s.close()
    eq(M.Rules.get(301), nil)
    eq(s.count(301), nil)

    -- The learner does not require the protected sale API. Undo of an
    -- automatic rule restores the previous count without selling anything.
    s, g, E, M = client(nil, function(_, env)
        env.C_Container.UseContainerItem = nil
        env.EkoBagsDB = { version = 1, junkVisits = { [301] = 4 } }
    end)
    E.Edit(M, "account", "learn", true)
    s.acquire(1, 301, 3, 0)
    sold(s)
    s.close()
    eq(M.Rules.get(301), "sell")
    E.Undo()
    eq(M.Rules.get(301), nil)
    eq(s.count(301), 4)
    eq(#s.sold, 0)

    -- A synchronous receipt still cannot teach from a Quick sell request,
    -- even when the learner sees MERCHANT_SHOW before the selling listener.
    for _, automatic in ipairs({ true, false }) do
        s, g, E, M = client()
        E.Edit(M, "character", "learn", true)
        E.Edit(M, "account", "quick", automatic)
        s.acquire(1, 401, 2, 0)
        s.acquire(2, 402, 1)
        s.afterSale = function()
            s.append(401, 2)
            s.fire("MERCHANT_UPDATE")
            s.fire("BAG_UPDATE_DELAYED")
        end
        s.open()
        if not automatic then
            E.Edit(M, "account", "quick", true)
            local button = M.Merchant.quick
            button.handlers.OnClick(button)
        end
        eq(#s.sold, 1)
        s.sell(2)
        s.close()
        eq(s.count(401), nil)
        eq(s.count(402), 1)
    end

    -- If Quick sell is silently refused, a later receipt in the same visit
    -- still cannot be attributed to an independent sale of that item.
    s, g, E, M = client()
    local attempts = 0
    g.C_Container.UseContainerItem = function() attempts = attempts + 1 end
    E.Edit(M, "account", "learn", true)
    E.Edit(M, "account", "quick", true)
    s.acquire(1, 401, 2, 0)
    sold(s)
    s.close()
    eq(attempts, 1)
    eq(s.count(401), nil)

    -- Learned gear is an ordinary Sell entry on subsequent visits.
    s, g, E, M = client()
    E.Edit(M, "account", "quick", true)
    E.Edit(M, "account", "learn", true)
    E.Edit(M, "account", "limit", 1)
    E.Edit(M, "account", "junkKey", "J")
    local buttons = s.addBag(0, 2)
    s.gear["item:501"] = true
    for i = 1, 5 do
        s.acquire(1, 501, 1)
        s.open()
        s.sell(1)
        s.close()
    end
    eq(M.Rules.get(501), "sell")
    s.acquire(1, 501, 1)
    s.acquire(2, 501, 1)
    -- Learned rules use the same bag indicators and shortcut as manual rules.
    g.ContainerFrameCombinedBags:Show()
    g.ContainerFrameCombinedBags:UpdateItems()
    E.Edit(M, "account", "learn", false)
    eq(junkBadge(buttons[1]):IsVisible(), true)
    eq(junkBadge(buttons[2]):IsVisible(), true)
    s.mouseFocus = buttons[2]
    s.key("J")
    eq(M.Rules.get(501), nil)
    eq(junkBadge(buttons[1]):IsVisible(), false)
    eq(junkBadge(buttons[2]):IsVisible(), false)
    E.Undo()
    eq(M.Rules.get(501), "sell")
    eq(junkBadge(buttons[1]):IsVisible(), true)
    eq(junkBadge(buttons[2]):IsVisible(), true)
    s.open()
    E.Edit(M, "account", "gear", true)
    eq(#s.sold, 0)
    s.close()
    s.open()
    eq(#s.sold, 1)
    eq(s.sold[1], 501)
    s.close()
    M.Rules.set(501, "item:501", "keep")
    s.open()
    eq(#s.sold, 1)
    eq(#s.errors, 0)
end
