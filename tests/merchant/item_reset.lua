local buybackClient = dofile("tests/merchant/fixtures/buyback.lua")
local drag = dofile("tests/merchant/fixtures/drag.lua")

local function click(button)
    button.handlers.OnClick(button)
end

return function(newClient, eq)
    local s, g, E, M = buybackClient(newClient)
    local R, L = M.Rules, M.L
    E.Edit(M, "account", "learn", true)
    local db = R.ensure()
    db.junkVisits = { [101] = 4, [102] = 2 }
    db.keep[103], db.sell[104] = "kept", "marked"
    s.acquire(1, 101, 2)
    s.acquire(2, 102, 3)
    s.open()
    M.Review.open(true)
    local panel = g.EkoMerchantReview
    local reset = panel.rows[1].reset
    eq(M.Merchant.active, false)
    eq(M.settings.quick, false)
    eq(M.settings.junk, false)
    eq(panel.rows[1].item.rule, nil)
    M.Merchant.selling = true
    click(reset)
    M.Merchant.selling = false
    eq(s.count(101), 4)
    click(reset)
    eq(s.count(101), nil)
    eq(s.count(102), 2)
    eq(R.get(103), "keep")
    eq(R.get(104), "sell")
    eq(M.settings.learn, true)
    eq(s.messages[1]:find(L.itemReset:format("item:101"), 1, true) ~= nil, true)
    local undo = E.undo
    click(reset)
    eq(E.undo, undo)
    E.Undo()
    eq(s.count(101), 4)
    click(reset)
    -- Only the other ID can finish its observation on this same visit.
    s.sell(1)
    s.sell(2)
    s.close()
    eq(s.count(101), nil)
    eq(s.count(102), 3)
    eq(R.get(101), nil)
    for i = 1, 5 do
        s.acquire(1, 101, 1)
        s.open()
        s.sell(1)
        s.close()
        if i < 5 then
            eq(R.get(101), nil)
            eq(s.count(101), i)
        end
    end
    eq(R.get(101), "sell")
    eq(s.count(101), nil)
    eq(s.count(102), 3)
    s.click(L.marked)
    eq(panel.rows[1].item.id, 101)
    click(reset)
    eq(R.get(101), nil)
    eq(R.get(104), "sell")
    E.Undo()
    eq(R.get(101), "sell")

    -- A stale click before the event, and a restricted read, must fail closed.
    s.acquire(1, 101, 1)
    s.click(L.bags)
    s.item(1, 102, 1, 10)
    click(reset)
    eq(panel.note.text, L.stale)
    eq(reset:IsEnabled(), false)
    eq(R.get(101), "sell")
    eq(s.count(102), 3)
    s.click(L.refresh)
    local read = g.C_Container.GetContainerItemInfo
    g.C_Container.GetContainerItemInfo = function() error("unavailable") end
    click(reset)
    g.C_Container.GetContainerItemInfo = read
    eq(s.count(102), 3)
    eq(reset:IsEnabled(), false)
    E.Edit(M, "account", "learn", false)
    s.click(L.refresh)
    click(reset)
    eq(s.count(102), nil)
    E.Undo()
    eq(s.count(102), 3)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    click(reset)
    eq(s.count(102), 3)
    eq(#s.sold, 0)
    eq(#s.errors, 0)

    -- With no rule or completed count, a new pickup still needs cancelling.
    -- A second pickup with saved progress exercises the same drop path.
    s, g, E, M = buybackClient(newClient, nil, function(client)
        drag(client)
        client.addBag(0, 3)
    end)
    E.Edit(M, "account", "learn", true)
    E.Edit(M, "account", "quick", true)
    g.ContainerFrame_GenerateFrame(g.ContainerFrameCombinedBags)
    local target = s.dropTarget("reset")
    s.acquire(1, 201, 1)
    undo = E.undo
    s.pick(0, 1)
    target.handlers.OnReceiveDrag(target)
    eq(E.undo, undo)
    eq(#s.messages, 1)
    s.open()
    s.sell(1)
    s.close()
    eq(s.count(201), nil)
    g.EkoBagsDB.junkVisits = { [201] = 2 }
    s.acquire(1, 201, 1)
    s.pick(0, 1)
    target.handlers.OnReceiveDrag(target)
    eq(s.count(201), nil)
    E.Undo()
    eq(s.count(201), 2)
    eq(M.settings.quick, true)
    eq(#s.sold, 0)
    eq(#s.errors, 0)
end
