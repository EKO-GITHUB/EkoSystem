local buybackClient = dofile("tests/merchant/fixtures/buyback.lua")

return function(newClient, eq)
    -- From one visit short of promotion, each ambiguous case must stay short.
    local function reject(change, prepare)
        local s, g, E, M, list = buybackClient(newClient, nil, function(state, env)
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
    reject(function(s) sold(s) s.prices["item:301"] = 0 end)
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
    local s, g, E, M = buybackClient(newClient)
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
    s, g, E, M = buybackClient(newClient, nil, function(_, env)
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
end
