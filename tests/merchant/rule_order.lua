return function(newClient, eq)
    local s = newClient("frFR")
    local g = s.env
    local _, _, M = s.load(false, "EkoBags")
    local R, L = M.Rules, M.L
    s.fire("PLAYER_LOGIN")

    -- Saved names need no carried copy. Exercise both lists past row eight.
    local db = R.ensure()
    local names = { "Янтарь", true, "руда", "ÉPÉE", "éclat", "ÉCLAT", "Diamant", "cuivre", "Bois", "bague", "Argent", "" }
    for id, name in ipairs(names) do
        db.keep[id], db.sell[id+100] = name, name
    end
    M.Review.open(true)
    local f = g.EkoMerchantsReview
    local function checkList(label, offset)
        s.click(label)
        for i, id in ipairs({ 11, 10, 9, 8, 7, 5, 6, 4 }) do
            eq(f.rows[i].item.id, offset+id)
        end
        f.scroll:SetValue(4)
        for i, id in ipairs({ 7, 5, 6, 4, 3, 1, 2, 12 }) do
            eq(f.rows[i].item.id, offset+id)
        end
        eq(f.rows[7].itemName.text, "#" .. (offset+2))
        eq(f.rows[8].itemName.text, "#" .. (offset+12))
    end
    checkList(L.kept, 0)
    checkList(L.marked, 100)
    s.clickButton(f.rows[2].keep)
    eq(R.get(105), "keep")
    eq(R.get(106), "sell")
    eq(db.keep[105], "éclat")
    eq(db.keep[12], "")

    -- A newly loaded name moves ahead of a pressed row. Release cannot
    -- transfer the pending edit to the new occupant.
    local late = s.item(1, 201, 1, nil)
    s.item(2, 202, 1, 1)
    s.click(L.bags)
    local first = f.rows[1]
    eq(first.item.id, 202)
    eq(f.rows[2].itemName.text, "#201")
    s.mouseDown(first.mark)
    s.prices[late.hyperlink] = 2
    s.fire("ITEM_DATA_LOAD_RESULT")
    eq(first.item.id, 201)
    first.mark.handlers.OnMouseUp(first.mark, "LeftButton")
    first.mark.handlers.OnClick(first.mark, "LeftButton")
    eq(R.get(201), nil)
    eq(R.get(202), nil)
    eq(s.sorts, 0)
    eq(#s.sold, 0)
    eq(#s.errors, 0)
end
