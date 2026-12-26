local stock = dofile("tests/merchant/fixtures/stock.lua")

-- A vendor with a server behind it. Requests cost money and arrive in the
-- bags on s.arrive(), or at once with s.instant. Other offers are ordinary
-- blades without item data, as in the stock fixture.
return function(newClient, eq, options)
    options = options or {}
    local s = newClient()
    local g = s.env
    stock(s, eq)
    s.goods, s.families, s.requests, s.pending, s.delays = {}, {}, {}, {}, {}
    s.money = 100000
    g.MERCHANT_HIGH_PRICE_COST = 1500000

    -- Offers use the item ID for the link. Later fields override the offer.
    function s.vendor(list)
        s.stock = {}
        for i, row in ipairs(list) do
            local link = "item:" .. row.id
            s.stock[i] = { name = row.name or "Item " .. row.id, id = row.id, link = link, texture = 500+i,
                price = row.price or 100, stackCount = row.bundle or 1, numAvailable = row.left or -1, max = row.max,
                isUsable = true, isPurchasable = true, isQuestStartItem = false, hasExtendedCost = false }
            for key, value in pairs(row.offer or {}) do s.stock[i][key] = value end
            s.goods[link] = s.goods[link] or { stack = row.stack or 20, quality = row.quality or 1, reagent = row.reagent,
                family = row.family }
        end
    end
    g.GetMerchantItemMaxStack = function(i) return s.stock[i].max or s.goods[s.stock[i].link].stack end
    local info = g.C_Item.GetItemInfo
    g.C_Item.GetItemInfo = function(link)
        if type(link) == "number" then link = "item:" .. link end
        local item = s.goods[link]
        if not item then return info(link) end
        if item.loading then return end
        return link, link, item.quality, 1, 1, "Type", "Kind", item.stack, "", 1, item.value or 5, 0, 0, 0, 0, nil,
            item.reagent == true, ""
    end
    g.C_Item.GetItemFamily = function(link) return s.goods[link].family end
    g.C_Container.GetContainerNumFreeSlots = function(bag)
        local free = 0
        for slot = 1, s.sizes[bag] do if not s.contents[bag][slot] then free = free+1 end end
        return free, s.families[bag] or 0
    end

    function s.bag(bag, size, family)
        s.sizes[bag], s.contents[bag], s.families[bag] = size, s.contents[bag] or {}, family
    end
    function s.put(bag, slot, id, count)
        local link = "item:" .. id
        local item = { itemID = id, stackCount = count, hyperlink = link, quality = s.goods[link] and s.goods[link].quality or 1,
            iconFileID = id+1000, isLocked = false, hasNoValue = false, hasLoot = false }
        s.contents[bag][slot] = item
        return item
    end
    function s.carried(id)
        local total = 0
        for _, bag in pairs(s.contents) do
            for _, item in pairs(bag) do if item.itemID == id then total = total + item.stackCount end end
        end
        return total
    end
    local function store(id, count)
        local stack = s.goods["item:" .. id].stack
        for bag = 0, 5 do
            for _, item in pairs(s.contents[bag] or {}) do
                if item.itemID == id then
                    local add = math.min(count, math.max(0, stack-item.stackCount))
                    item.stackCount, count = item.stackCount+add, count-add
                end
            end
        end
        for bag = 0, 5 do
            for slot = 1, s.sizes[bag] or 0 do
                if count > 0 and not s.contents[bag][slot] then
                    count = count - s.put(bag, slot, id, math.min(count, stack)).stackCount
                end
            end
        end
        assert(count == 0, "the bags are full")
    end
    function s.arrive()
        for _, row in ipairs(s.pending) do
            s.money = s.money-row.cost
            store(row.id, row.count)
        end
        s.pending = {}
        s.fire("PLAYER_MONEY")
        s.fire("BAG_UPDATE_DELAYED")
    end
    g.BuyMerchantItem = function(index, quantity)
        assert(s.merchant and g.MerchantFrame:IsVisible() and not s.combat, "purchase outside the shop")
        local offer = s.stock[index]
        quantity = quantity or offer.stackCount
        assert(quantity % offer.stackCount == 0 and quantity <= g.GetMerchantItemMaxStack(index), "invalid quantity")
        local row = { index = index, id = offer.id, count = quantity, cost = quantity/offer.stackCount*offer.price }
        s.requests[#s.requests+1] = row
        if s.onRequest and s.onRequest(row) == false then return end
        s.pending[#s.pending+1] = row
        if s.instant then s.arrive() end
    end
    -- Describe the requests as "index:quantity" and add up what they cost.
    function s.log()
        local parts, total = {}, 0
        for _, row in ipairs(s.requests) do
            parts[#parts+1] = row.index .. ":" .. row.count
            total = total+row.cost
        end
        return table.concat(parts, " "), total
    end
    local after = g.C_Timer.After
    g.C_Timer.After = function(delay, fn)
        if delay == 0.1 then s.delays[#s.delays+1] = delay end
        after(delay, fn)
    end

    if options.vendor then s.vendor(options.vendor) end
    if options.prepare then options.prepare(s, g) end
    local settings = options.settings or { restock = true, repair = false }
    g.EkoUIDB = { values = {
        account = { account = { EkoMerchants = settings } },
        character = { ["Player-1"] = { EkoMerchants = { restockItems = options.list } } },
    } }
    local E, _, M = s.load(false, "EkoBags")
    s.fire("PLAYER_LOGIN")
    s.E, s.M, s.R = E, M, M.Restock
    function s.close()
        s.merchant = false
        g.MerchantFrame:Hide()
        s.fire("MERCHANT_CLOSED")
    end
    function s.text() return s.R.button.label:GetText() end
    -- Let every queued request run. More steps than requests show a repeat.
    function s.run(steps) for _ = 1, steps or 30 do s.tick() end end
    function s.buy()
        s.clickButton(s.R.button)
        s.run()
    end
    return s, g, E, M
end
