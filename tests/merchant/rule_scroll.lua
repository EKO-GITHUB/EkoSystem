return function(newClient, eq)
    local s = newClient()
    local g = s.env
    local E, _, M = s.load(false, "EkoBags")
    local R, L, W = M.Rules, M.L, E.Widgets
    s.fire("PLAYER_LOGIN")

    -- Three stacks across two bags and a different ID with the same name.
    local dew = s.item(1, 8766, 20, 4)
    s.item(2, 8766, 20, 4)
    s.item(3, 8767, 3, 7)
    for i = 4, 12 do s.item(i, 2000+i, 1, 1) end
    s.sizes[1], s.contents[1] = 1, { s.item(13, 8766, 5, 4) }
    s.slots[13] = nil
    local getItemInfo = g.C_Item.GetItemInfo
    g.C_Item.GetItemInfo = function(link)
        if link == "item:8766" or link == "item:8767" then
            return "Fresh Water", select(2, getItemInfo(link))
        end
        return getItemInfo(link)
    end
    M.Review.open(true)
    local f, tip = g.EkoMerchantsReview, g.GameTooltip
    local first, last = f.rows[1], f.rows[8]
    eq(f.total.text, L.itemTypes:format(11))
    eq(first.itemName.text, "Fresh Water")
    eq(first.amount.text, L.unitPrice:format("4"))
    eq(f.rows[2].item.id, 8767)
    eq(f.rows[2].itemName.text, first.itemName.text)
    eq(f.rows[2].amount.text, L.unitPrice:format("7"))
    eq(f.scroll:IsVisible(), true)
    eq(f.refresh.point[2] > f.note.point[2]+f.note:GetWidth(), true)
    eq(f.scroll.max, 3)
    eq(f.scroll.step, 1)
    eq(first:GetWidth() < f.list:GetWidth()-f.scroll:GetWidth(), true)
    eq(#M.Inventory.scan(), 13)

    -- One variant with a different value cannot stand in for all copies.
    s.contents[1][1].hyperlink = "item:8766:variant"
    s.prices["item:8766:variant"] = 9
    s.click(L.refresh)
    eq(f.total.text, L.itemTypes:format(11))
    eq(first.amount.text, "—")
    eq(first.mark:IsEnabled(), true)
    s.contents[1][1].hyperlink = dew.hyperlink
    s.click(L.refresh)

    local function wheel(delta) f.list.handlers.OnMouseWheel(f.list, delta) end
    first.handlers.OnEnter(first)
    eq(tip.hint, "#8766   " .. first.amount.text)
    wheel(-1)
    eq(tip.hint, "#8767   " .. first.amount.text)
    first.handlers.OnLeave(first)
    first.mark.handlers.OnEnter(first.mark)
    eq(tip.text, L.mark)
    eq(tip.hint, "Fresh Water   #8767")
    s.mouseDown(first.mark)
    wheel(-1)
    eq(first.item.id, 2004)
    eq(tip.hint, "item:2004   #2004")
    first.mark.handlers.OnMouseUp(first.mark, "LeftButton")
    first.mark.handlers.OnClick(first.mark, "LeftButton")
    eq(g.EkoBagsDB, nil)
    s.clickButton(first.mark)
    eq(R.get(2004), "sell")
    eq(f.scroll:GetValue(), 2)
    eq(first.mark.marker:IsVisible(), true)
    eq(first.mark.icon.body.color[1], W.ink[1])
    eq(tip.hint, "item:2004   #2004\n" .. L.removeRule)
    f.scroll:SetValue(99)
    eq(first.item.id, 2005)
    eq(last.item.id, 2012)
    eq(first.mark.marker:IsVisible(), false)
    eq(first.mark.icon.body.color[1], W.accent[1])
    eq(tip.hint, "item:2005   #2005")
    first.mark.handlers.OnLeave(first.mark)
    f.scroll:SetValue(0)
    s.clickButton(first.keep)
    eq(#M.Inventory.scan(), 10)
    eq(R.get(8767), nil)
    eq(first.keep.icon.vertex[1], W.ink[1])
    eq(first.keep.marker:IsVisible(), true)
    s.clickButton(first.keep)
    eq(R.get(8766), nil)
    eq(#M.Inventory.scan(), 13)

    -- Before the delayed bag event, stale or restricted reads block edits.
    dew.stackCount = 19
    s.clickButton(first.mark)
    eq(R.get(8766), nil)
    eq(f.note.text, L.stale)
    eq(f.scroll:IsVisible(), false)
    wheel(-1)
    eq(first.keep:IsEnabled(), false)
    dew.stackCount = 20
    s.click(L.refresh)
    local token = {}
    g.issecretvalue = function(value) return value == token end
    dew.hyperlink = token
    s.clickButton(first.keep)
    eq(R.get(8766), nil)
    eq(f.note.text, L.stale)
    dew.hyperlink = "item:8766"
    s.click(L.refresh)
    first.reset.handlers.OnEnter(first.reset)
    s.fire("BAG_UPDATE_DELAYED")
    eq(tip:IsShown(), false)
    eq(first.reset:IsEnabled(), false)

    -- Saved entries remain editable even without a carried copy. A rule
    -- changing during a press must not transfer the click to its successor.
    for id = 301, 311 do R.set(id, "Saved " .. id, "keep") end
    s.click(L.kept)
    eq(f.scroll:GetValue(), 0)
    f.scroll:SetValue(3)
    eq(first.item.id, 304)
    first.reset.handlers.OnEnter(first.reset)
    s.mouseDown(first.reset)
    s.prices["item:304"] = 1
    R.set(304, "Saved 304", "sell")
    first.reset.handlers.OnMouseUp(first.reset, "LeftButton")
    first.reset.handlers.OnClick(first.reset, "LeftButton")
    eq(R.get(304), "sell")
    eq(R.get(305), "keep")
    eq(f.scroll:GetValue(), 2)
    eq(first.item.id, 303)
    eq(tip.hint, "Saved 303   #303\n" .. L.resetHint)
    s.clickButton(first.reset)
    eq(R.get(303), nil)
    eq(R.get(302), "keep")
    eq(f.scroll:GetValue(), 1)
    f:Hide()
    eq(tip:IsShown(), false)
    eq(first.item, nil)
    eq(f.items, nil)
    eq(f.scroll:IsShown(), false)
    M.Review.open(true)
    eq(f.scroll:GetValue(), 0)
    eq(first.item.id, 8766)
    eq(#s.sold, 0)
    eq(#s.errors, 0)

    -- Same-name stacks sort by ID, bag and slot, even across bags.
    E.Edit(M, "account", "junk", true)
    s.merchant = true
    g.MerchantFrame:Show()
    s.fire("MERCHANT_SHOW")
    s.click(L.sale)
    eq(f.scroll:IsVisible(), false)
    eq(f.refresh.point[2]+f.refresh:GetWidth() < f.sell.point[2], true)
    eq(f.number.text, "1 / 2")
    eq(f.total.text, L.total:format(13, "210"))
    eq(f.sell.label.text, L.sell:format("205"))
    eq(first.itemName.text, "20 × Fresh Water")
    eq(first.amount.text, "80")
    eq(f.rows[2].itemName.text, first.itemName.text)
    eq(f.rows[2].item.slot, 2)
    eq(f.rows[3].itemName.text, "5 × Fresh Water")
    eq(f.rows[3].item.bag, 1)
    eq(f.rows[4].item.id, 8767)
    eq(first.keep:IsVisible(), true)
    eq(first.mark:IsVisible(), false)
    eq(first.reset:IsVisible(), false)
    wheel(-1)
    eq(first.item.slot, 1)
    f.next.handlers.OnEnter(f.next)
    eq(tip.text, L.nextPage)
    f.next.handlers.OnLeave(f.next)
    s.clickButton(f.next)
    eq(f.rows[5].item.id, 2012)
    eq(f.sell.label.text, L.sell:format("5"))
    s.clickButton(f.prev)
    s.click(L.sell:format("205"))
    eq(table.concat(s.sold, ","), "8766,8766,8766,8767,2004,2005,2006,2007")
    eq(s.contents[1][1], nil)
    eq(f.sell:IsVisible(), false)
    eq(#s.errors, 0)
end
