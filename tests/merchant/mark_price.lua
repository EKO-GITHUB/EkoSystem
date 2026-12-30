local junkBadge = dofile("tests/merchant/fixtures/junk_badge.lua")
local drag = dofile("tests/merchant/fixtures/drag.lua")

return function(newClient, eq)
    local s = newClient()
    drag(s)
    local g = s.env
    local host = g.ContainerFrameCombinedBags
    local buttons = s.addBag(0, 3)
    local item = s.item(1, 21, 1, 0)
    item.quality, s.quality[item.hyperlink] = 2, 2
    local gray = s.item(2, 22, 1, 10)
    gray.hasNoValue = true
    local E, _, M = s.load(false, "EkoBags")
    local R, L = M.Rules, M.L
    s.fire("PLAYER_LOGIN")
    g.ContainerFrame_GenerateFrame(host)
    local function explained(link)
        eq(#s.messages, 1)
        eq(s.messages[1]:find(L.unpricedJunk:format(link), 1, true) ~= nil, true)
        s.messages[1] = nil
    end
    s.bindings.J = "EKOMERCHANTS_TOGGLE_JUNK"
    s.mouseFocus = buttons[1]
    s.key("J")
    eq(g.EkoBagsDB, nil)
    explained(item.hyperlink)
    eq(junkBadge(buttons[2]), nil)
    s.mouseFocus = buttons[2]
    s.key("J")
    eq(g.EkoBagsDB, nil)
    explained(gray.hyperlink)

    -- Any other reason to refuse the edit takes precedence over the price.
    for _, case in ipairs({ { s, "combat", true }, { M, "failed", true }, { g, "EkoBagsDB", { version = 2 } } }) do
        local owner, field, value = unpack(case)
        local before = owner[field]
        owner[field] = value
        for _, rule in ipairs({ "toggle", "sell" }) do
            M.BagItems.Edit(item, rule)
            M.BagItems.Edit(gray, rule)
        end
        owner[field] = before
        eq(#s.messages, 0)
    end

    E.Edit(M, "account", "quick", true)
    M.Review.open(true)
    local panel = g.EkoMerchantsReview
    local first, second = panel.rows[1], panel.rows[2]
    eq(first.mark:IsEnabled(), false)
    eq(second.mark:IsEnabled(), false)
    eq(first.keep:IsEnabled(), true)
    eq(second.reset:IsEnabled(), true)
    s.clickButton(first.keep)
    s.clickButton(second.keep)
    s.click(L.kept)
    eq(first.mark:IsEnabled(), false)
    eq(second.mark:IsEnabled(), false)
    local revision, undo = R.revision, E.undo
    local sell = s.dropTarget("sell")
    s.pick(0, 1)
    sell.handlers.OnReceiveDrag(sell)
    eq(s.held, nil)
    explained(item.hyperlink)
    s.pick(0, 2)
    sell.handlers.OnClick(sell, "LeftButton")
    eq(s.held, nil)
    explained(gray.hyperlink)
    s.mouseFocus = buttons[2]
    s.key("J")
    explained(gray.hyperlink)

    -- A price that is still loading or restricted is not known to be missing.
    local restricted = {}
    g.issecretvalue = function(value) return value == restricted end
    s.mouseFocus = buttons[1]
    local function silent(owner, field, value)
        local before = owner[field]
        owner[field] = value
        s.key("J")
        s.pick(0, 1)
        sell.handlers.OnReceiveDrag(sell)
        owner[field] = before
        eq(s.held, nil)
        eq(#s.messages, 0)
    end
    silent(s.prices, item.hyperlink, nil)
    silent(s.prices, item.hyperlink, restricted)
    silent(item, "hasNoValue", nil)
    silent(item, "hasNoValue", restricted)
    g.issecretvalue = nil

    -- One worthless copy blocks the item ID even when the hovered copy has a price.
    s.item(3, 21, 1, 1).hasNoValue = true
    s.key("J")
    explained(item.hyperlink)
    s.slots[3], s.prices[item.hyperlink] = nil, 0
    eq(R.get(21), "keep")
    eq(R.get(22), "keep")
    eq(R.revision, revision)
    eq(E.undo, undo)

    -- Recheck on release, including a different copy of the same ID.
    s.prices[item.hyperlink] = 1
    s.click(L.bags)
    eq(first.mark:IsEnabled(), true)
    s.item(3, 21, 1, 1).hasNoValue = true
    s.clickButton(first.mark)
    eq(R.get(21), "keep")
    s.click(L.refresh)
    eq(first.mark:IsEnabled(), false)
    s.slots[3] = nil
    s.click(L.refresh)
    s.prices[item.hyperlink] = 0
    s.clickButton(first.mark)
    eq(R.get(21), "keep")
    s.slots[1] = nil
    s.click(L.kept)
    eq(first.mark:IsEnabled(), false)
    s.prices[item.hyperlink] = nil
    s.click(L.refresh)
    eq(first.mark:IsEnabled(), false)
    s.prices[item.hyperlink] = 1
    s.fire("ITEM_DATA_LOAD_RESULT", 21, true)
    eq(first.mark:IsEnabled(), true)
    s.clickButton(first.mark)
    eq(R.get(21), "sell")

    -- A pre-existing mark stays removable, but never paints an unpriced copy.
    s.slots[1] = item
    s.prices[item.hyperlink] = nil
    host:UpdateItems()
    eq(junkBadge(buttons[1]), nil)
    s.prices[item.hyperlink] = 1
    s.fire("ITEM_DATA_LOAD_RESULT", 21, true)
    local badge = junkBadge(buttons[1])
    eq(badge:IsVisible(), true)
    s.prices[item.hyperlink] = 0
    host:UpdateItems()
    eq(badge:IsVisible(), false)
    s.click(L.marked)
    eq(first.mark:IsEnabled(), true)
    s.clickButton(first.mark)
    eq(R.get(21), nil)
    eq(#s.messages, 0)

    -- Keep and removing an older Sell rule need no price.
    g.EkoBagsDB.sell[21] = "Item"
    s.mouseFocus = buttons[1]
    s.key("J")
    eq(R.get(21), nil)
    eq(s.messages[1]:find(L.unsetJunk:format(item.hyperlink), 1, true) ~= nil, true)
    s.pick(0, 1)
    local keep = s.dropTarget("keep")
    keep.handlers.OnReceiveDrag(keep)
    eq(R.get(21), "keep")
    eq(s.messages[2]:find(L.unsetJunk:format(item.hyperlink), 1, true) ~= nil, true)
    eq(#s.messages, 2)
    eq(#s.sold, 0)
    eq(#s.errors, 0)
end
