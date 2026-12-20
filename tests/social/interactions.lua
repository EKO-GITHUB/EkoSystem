local fixture = dofile("tests/social/client.lua")
return function(newClient, eq, forever)
    local s = newClient()
    local x, g = fixture(s), s.env
    local E, S = x.load("resurrection")
    local function request()
        x.dead = true
        s.fire("RESURRECT_REQUEST", x.inviter)
        eq(S.pending, nil)
    end
    local function revive()
        x.dead = false
        s.fire("PLAYER_ALIVE")
    end
    request()
    eq(x.accepts, nil)
    g.DeclineResurrect()
    revive()
    eq(S.pending, nil)
    request()
    revive()
    eq(S.pending, nil)
    x.groups[1]["Player-2"] = true
    request()
    g.AcceptResurrect()
    revive()
    eq(S.pending, nil)
    x.groups[1]["Player-2"] = nil
    request()
    g.AcceptResurrect()
    x.advance(11)
    revive()
    eq(S.pending, nil)
    request()
    E.Refresh()
    g.AcceptResurrect()
    s.fire("PLAYER_ALIVE")
    eq(S.pending, nil)
    x.dead = false
    s.fire("PLAYER_UNGHOST")
    eq(S.pending.message, S.L.raised:format(x.inviter))
    eq(#x.messages, 0)
    s.clickButton(g.EkoSocialPrompt.close)
    eq(next(x.timers), nil)
    E.Edit(S, "account", "resurrection", false)
    request()
    g.AcceptResurrect()
    revive()
    eq(S.pending, nil)
    eq(next(S.resurrection.frame.events), nil)
    eq(#E.Diagnostics.List(), 0)

    s = newClient()
    x, g = fixture(s), s.env
    E, S = x.load("gifts")
    local function trade(change, accept)
        s.fire("TRADE_SHOW")
        s.fire("TRADE_ACCEPT_UPDATE", accept or 1, 0)
        if change then s.fire(change) end
        s.fire("TRADE_CLOSED")
    end
    local function complete()
        s.fire("UI_INFO_MESSAGE", 0, g.ERR_TRADE_COMPLETE)
    end
    local function skip(change, accept)
        trade(change, accept)
        complete()
        eq(S.pending, nil)
    end
    skip()
    x.items[1] = "100% Fruit Juice"
    skip("TRADE_PLAYER_ITEM_CHANGED")
    skip("TRADE_TARGET_ITEM_CHANGED")
    skip("TRADE_REQUEST_CANCEL")
    skip("TRADE_CURRENCY_CHANGED")
    skip("TRADE_MONEY_CHANGED")
    skip(nil, 0)
    x.items[7] = "Enchant"
    skip()
    x.items[7] = nil
    x.offers[1] = "Sword"
    skip()
    x.offers[1], x.payment = nil, 1
    skip()
    x.payment, x.secret = 0, x.items[1]
    skip()
    x.secret = nil
    trade()
    x.advance(3)
    complete()
    eq(S.pending, nil)
    trade()
    eq(S.pending, nil)
    complete()
    eq(S.pending.message, S.L.gift:format(forever and "Aldric Dawn" or "Aldric"))
    eq(#x.messages, 0)
    s.clickButton(g.EkoSocialPrompt.close)
    x.advance(601)
    x.items[1], x.money = nil, 5000
    s.fire("TRADE_SHOW")
    s.fire("TRADE_ACCEPT_UPDATE", 1, 1)
    complete()
    s.fire("TRADE_CLOSED")
    eq(S.pending.source, S.gifts)
    s.clickButton(g.EkoSocialPrompt.send)
    eq(#x.messages, 1)
    eq(next(x.timers), nil)
    eq(#E.Diagnostics.List(), 0)

    s = newClient()
    x, g = fixture(s), s.env
    E, S = x.load("levels")
    x.units.nameplate5 = "Player-2"
    local function ding()
        x.level = x.level+1
        s.fire("UNIT_LEVEL", "nameplate5")
    end
    ding()
    x.level = -1
    s.fire("NAME_PLATE_UNIT_ADDED", "nameplate5")
    x.level = 6
    ding()
    s.fire("NAME_PLATE_UNIT_ADDED", "nameplate5")
    s.fire("UNIT_LEVEL", "nameplate5")
    x.units.nameplate5 = "Player-3"
    ding()
    s.fire("NAME_PLATE_UNIT_REMOVED", "nameplate5")
    ding()
    x.friendly = false
    s.fire("NAME_PLATE_UNIT_ADDED", "nameplate5")
    ding()
    eq(S.pending, nil)
    x.friendly, x.far = true, true
    s.fire("NAME_PLATE_UNIT_ADDED", "nameplate5")
    ding()
    eq(S.pending, nil)
    x.far = false
    s.fire("NAME_PLATE_UNIT_ADDED", "nameplate5")
    ding()
    eq(S.pending.message, S.L.congratulate:format("Thalion"))
    x.visible = false
    s.clickButton(g.EkoSocialPrompt.send)
    eq(#x.messages, 0)
    x.visible, x.units.target = true, "Player-2"
    x.advance(20)
    s.fire("PLAYER_TARGET_CHANGED")
    x.level = x.level+1
    s.fire("UNIT_LEVEL", "target")
    eq(S.pending.source, S.levels)
    s.clickButton(g.EkoSocialPrompt.send)
    eq(#x.messages, 1)
    eq(#E.Diagnostics.List(), 0)
    eq(#s.errors, 0)
end
