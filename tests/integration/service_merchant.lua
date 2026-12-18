local gossip = dofile("tests/tools/gossip.lua")

return function(newClient, eq)
    for _, quick in ipairs({ false, true }) do
        local s = newClient()
        local npc = gossip(s)
        local E, _, merchant = s.load(false, "EkoBags")
        local T = s.loadAddon("EkoTools")
        s.fire("PLAYER_LOGIN")
        E.Edit(merchant, "account", "quick", quick)
        E.Edit(T, "account", "npcServices", true)
        s.item(1, 21, 1, 20)
        npc.open()
        s.tick()
        eq(#npc.requests, 1)
        eq(#s.sold, 0)
        npc.close(true)
        s.merchant = true
        s.env.MerchantFrame:Show()
        s.fire("MERCHANT_SHOW")
        s.fire("MERCHANT_SHOW")
        s.tick()
        eq(#s.sold, quick and 1 or 0)
        eq(#E.Diagnostics.List(), 0)
    end
end
