local stock = dofile("tests/merchant/fixtures/stock.lua")
local left, room, gap = 32, 110, 4

return function(newClient, eq)
    local s = newClient()
    local g = s.env
    stock(s, eq)
    -- Coins as wide as the text, as in the game's own money strings.
    g.GetMoneyString = function(value)
        local parts = {}
        for _, unit in ipairs({ { "gold", 10000 }, { "silver", 100 }, { "copper", 1 } }) do
            local amount = math.floor(value/unit[2])
            value = value % unit[2]
            if amount > 0 then parts[#parts+1] = amount .. "|T" .. unit[1] .. ":14:14:2:0|t" end
        end
        return table.concat(parts, " ")
    end
    local function offer(index, name, price, count, supply, costs)
        local item = s.stock[index]
        item.name, item.price, item.stackCount, item.numAvailable = name, price, count, supply
        item.hasExtendedCost, item.costs = costs ~= nil, costs
        return item
    end
    local currencies = { {201, 25, nil, "Badges"}, {202, 40, "item:222"}, {203, 5, nil, "Marks"} }
    offer(1, "Formula: Enchant Bracer - Minor Health", 800, 1, -1)
    offer(2, "Verzauberungsformelsammlung", 800, 1, 7)
    offer(3, "Rough Arrow", 1, 200, -1)
    offer(4, "Light Shot", 120456, 200, 7)
    offer(5, "Epaulets", 10000, 1, -1, currencies)
    offer(6, "Mantle", 0, 5, 7, currencies)
    offer(30, "Marked cloak", 0, 1, -1, { currencies[2] })
    s.stock[32] = nil
    local E, _, M = s.load(false, "EkoBags")
    s.fire("PLAYER_LOGIN")
    s.open()
    local f = M.Shop.view
    local cells = f.cells
    local function wheel(delta) f.list.handlers.OnMouseWheel(f.list, delta) end

    -- Read the text line, left edge and width of a region in a cell.
    local pitch, line
    local function place(region)
        local x, y = region.point[2], region.point[3]
        if region.kind == "FontString" then y = y-2 end
        eq(y % line, 0)
        return 1-y/line, x, region:GetWidth()
    end
    local function intact(cell)
        local name = cell.label
        local count = (name:GetHeight()-4)/line
        local first, x, width = place(name)
        eq(first, 1)
        eq(x, left)
        eq(name.wordWrap, count == 2)
        eq(name.nonSpaceWrap, count == 2)
        eq(count*name.fontSize <= name:GetHeight(), true)
        local spans = {}
        for i = 1, count do spans[i] = { { x, x+width } } end
        local function add(region, size)
            if not region:IsVisible() then return end
            local at, start = place(region)
            spans[at] = spans[at] or {}
            table.insert(spans[at], { start, start+size })
        end
        for _, label in ipairs({ cell.stock, cell.quantity, cell.money, cell.gold }) do
            if label:IsVisible() then
                eq(label:GetUnboundedStringWidth() <= label:GetWidth(), true)
                eq(label.fontSize >= 12 and label.fontSize <= line, true)
            end
            add(label, label:GetWidth())
        end
        for _, part in ipairs(cell.parts) do
            if part:IsVisible() then
                eq(part.amount:GetUnboundedStringWidth()+part.icon:GetWidth() <= part:GetWidth(), true)
            end
            add(part, part:GetWidth())
        end
        eq(#spans <= 3, true)
        eq(3*line <= cell:GetHeight(), true)
        for _, texts in pairs(spans) do
            table.sort(texts, function(a, b) return a[1] < b[1] end)
            local edge = left
            for _, span in ipairs(texts) do
                eq(span[1] >= edge, true)
                edge = span[2]
            end
            eq(edge <= left+room, true)
        end
        return count
    end

    local ruler = f:CreateFontString()
    local frames = #s.frames
    for _, size in ipairs({ 12, 15, 20 }) do
        E.Widgets.ApplyFont(nil, size)
        local font = math.max(12, size-1)
        local rows = size == 20 and 4 or 6
        eq(f:IsVisible(), true)
        eq(f:GetHeight(), 304)
        eq(cells[1].label.fontSize, font)
        eq(f.scroll.max, 16-rows)
        pitch = cells[1].point[3]-cells[3].point[3]
        line = math.floor((pitch-2)/3)
        eq(pitch, size == 20 and 66 or 44)
        eq(line >= font, true)
        eq(rows*pitch+2 <= f.list:GetHeight(), true)
        eq(f.scroll:GetHeight(), rows*pitch)
        for i, cell in ipairs(cells) do
            local column = (i-1) % 2
            eq(cell.point[2], column*150)
            eq(cell.point[3], -2-(i-1-column)/2*pitch)
            eq(cell:GetWidth(), 146)
            eq(cell:GetHeight(), pitch-2)
        end
        eq(cells[2].point[2]+146 < 320-2-f.scroll:GetWidth(), true)
        for offset = 0, f.scroll.max do
            f.scroll:SetValue(offset)
            eq(f:IsVisible(), true)
            for i, cell in ipairs(cells) do
                local index = i <= rows*2 and offset*2+i or 32
                eq(cell:IsVisible(), index < 32)
                if index < 32 then
                    eq(cell:GetID(), index)
                    intact(cell)
                end
            end
        end
        f.scroll:SetValue(0)
        -- Names keep both lines until the price, bundle or stock needs one.
        eq(intact(cells[1]), 2)
        eq(cells[1].label:GetText(), s.stock[1].name)
        eq(place(cells[1].money), 3)
        local function supply(cell)
            local at, x = place(cell.stock)
            eq(x, left)
            return at
        end
        ruler.fontSize = font
        ruler:SetText(M.L.inStock:format(7))
        local beside = math.ceil(ruler:GetUnboundedStringWidth())+2+gap+cells[2].money:GetWidth() <= room
        eq(cells[2].stock:GetText(), ruler:GetText())
        eq(supply(cells[2]), beside and 3 or 2)
        eq(intact(cells[2]), beside and 2 or 1)
        eq(cells[3].stock:IsVisible(), false)
        eq(cells[3].quantity:GetText(), "×200")
        eq(place(cells[3].quantity), 3)
        eq(intact(cells[3]), 2)
        -- Gold, silver and copper stay on one line until the font is too wide.
        eq(cells[4].money:GetText():find("silver", 1, true) ~= nil, true)
        eq(cells[4].gold:IsVisible(), size == 20)
        if size == 20 then
            eq(cells[4].gold:GetText(), "12|Tgold:14:14:2:0|t")
            eq(cells[4].money:GetText(), "4|Tsilver:14:14:2:0|t 56|Tcopper:14:14:2:0|t")
            eq(place(cells[4].gold), 2)
            eq(place(cells[4].money), 3)
        else
            eq(cells[4].money:GetText():find("12|Tgold", 1, true), 1)
        end
        local shown = cells[4].stock:GetText()
        if cells[4].quantity:IsVisible() then shown = cells[4].quantity:GetText() .. " · " .. shown end
        eq(shown, "×200 · " .. M.L.inStock:format(7))
        -- Costs keep their order across two lines, with money last.
        eq(intact(cells[5]), 1)
        local last
        for _, region in ipairs({ cells[5].parts[1], cells[5].parts[2], cells[5].parts[3], cells[5].money }) do
            eq(region:IsVisible(), true)
            local at, x = place(region)
            local position = at*1000+x
            eq(not last or position > last, true)
            last = position
        end
        eq(place(cells[5].parts[1]), 2)
        eq(cells[5].parts[2].amount:GetText(), "40")
        eq(cells[6].money:IsVisible(), false)
        eq(cells[6].quantity:IsVisible() or cells[6].stock:GetText():find("×5", 1, true) == 1, true)
    end
    eq(#s.frames, frames)
    E.Widgets.ApplyFont(nil, nil)
    eq(f.scroll.max, 10)
    eq(cells[12]:IsVisible(), true)
    -- Pixel rounding can add a fraction to the line height at some UI scales.
    s.leading = 0.9
    s.fire("MERCHANT_UPDATE")
    eq(f.scroll.max, 10)
    eq(cells[12]:IsVisible(), true)
    eq(2*cells[1].label:GetLineHeight() <= cells[1].label:GetHeight(), true)
    s.leading = nil
    s.fire("MERCHANT_UPDATE")
    -- A cost shows its own tooltip and leaves the click to its cell.
    for _, cell in ipairs(cells) do
        for _, part in ipairs(cell.parts) do
            eq(part:IsMouseEnabled(), true)
            eq(part.clicks, false)
        end
    end

    -- The last offer has no neighbor. Its cell and tooltip follow the scroll.
    s.hover(cells[12])
    eq(g.GameTooltip.index, 12)
    wheel(-1)
    eq(g.GameTooltip.index, 14)
    wheel(1)
    eq(g.GameTooltip.index, 12)
    f.scroll:SetValue(9)
    eq(g.GameTooltip.index, 30)
    wheel(-1)
    eq(f.scroll:GetValue(), 10)
    eq(cells[11]:GetID(), 31)
    eq(cells[12]:IsVisible(), false)
    eq(g.GameTooltip:IsShown(), false)
    s.use(cells[12])
    eq(#s.actionsTaken, 0)
    wheel(-1)
    eq(f.scroll:GetValue(), 10)
    eq(cells[1]:GetID(), 21)
    f.scroll:SetValue(0)
    -- A cost under the pointer follows the offer as well.
    s.hover(cells[6].parts[1])
    eq(g.GameTooltip.index, 6)
    eq(g.GameTooltip.slot, 1)
    wheel(-1)
    eq(cells[6].parts[1]:IsVisible(), false)
    eq(g.GameTooltip:IsShown(), false)
    s.hover(cells[10].parts[1])
    f.scroll:SetValue(10)
    eq(cells[10]:GetID(), 30)
    eq(g.GameTooltip.index, 30)
    eq(g.GameTooltip.slot, 1)
    s.mouseFocus = nil

    -- Blizzard's pages take over only while a cost cannot be shown in full.
    f.scroll:SetValue(0)
    local costs = s.stock[6].costs
    s.stock[6].costs = { {201, 1234567890123, nil, "Badges"} }
    s.fire("MERCHANT_UPDATE")
    eq(f:IsVisible(), false)
    eq(g.MerchantItem1:IsVisible(), true)
    eq(g.MerchantNextPageButton:IsVisible(), true)
    s.stock[6].costs = costs
    s.fire("MERCHANT_UPDATE")
    eq(f:IsVisible(), true)
    eq(g.MerchantItem1:IsVisible(), false)
    -- Three coins and three currencies fit until the largest font.
    s.stock[5].price = 10101
    s.fire("MERCHANT_UPDATE")
    eq(f:IsVisible(), true)
    E.Widgets.ApplyFont(nil, 20)
    eq(f:IsVisible(), false)
    eq(g.MerchantItem1:IsVisible(), true)
    E.Widgets.ApplyFont(nil, nil)
    s.fire("MERCHANT_UPDATE")
    eq(f:IsVisible(), true)
    eq(#s.frames, frames)
    eq(#s.errors, 0)
    eq(#E.Diagnostics.List(), 0)
end
