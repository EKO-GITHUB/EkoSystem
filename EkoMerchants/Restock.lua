local addon, B = ...
local E, C = EkoSystem, C_Container
local W, L, I, S = E.Widgets, B.L, B.Inventory, B.Stock
local restock = CreateFrame("Frame")
B.Restock = restock
restock.limit, restock.most = 40, 9999
local field = "restockItems"
local enabled, blocked, visit, requesting, hooked, cursor
local open, button, shown, pressed

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

local function whole(value, low, high)
    return not secret(value) and type(value) == "number" and value >= low
        and value <= (high or 2147483647) and value % 1 == 0
end

local function money(copper)
    return GetMoneyString(copper, true)
end

-- The list belongs to one character. Without an identity there is none.
function restock.identity()
    return E.db and E.context and E.context.keys.character ~= nil
end

local function saved()
    if restock.identity() then return E.Profiles.get(E.db, E.context, B.name, "character", field) end
end

local function label(name, id)
    if secret(name) or type(name) ~= "string" or name == "" or name:find("[|%c]") then return "#" .. id end
    return name
end

function restock.items()
    local list, seen, source = {}, {}, saved()
    if type(source) ~= "table" then return list end
    for _, entry in ipairs(source) do
        if #list == restock.limit then break end
        if type(entry) == "table" and whole(entry.id, 1) and whole(entry.amount, 1, restock.most) and not seen[entry.id] then
            seen[entry.id] = true
            list[#list+1] = { id = entry.id, amount = entry.amount, name = label(entry.name, entry.id) }
        end
    end
    return list
end

-- Copy on edit. The core keeps the previous list for Undo. An amount changes
-- an entry, a name adds a missing one and no amount removes it.
function restock.set(id, amount, name)
    if not enabled or not restock.identity() or InCombatLockdown() or not whole(id, 1)
        or (amount ~= nil and not whole(amount, 1, restock.most)) then return false end
    local list, index = restock.items()
    for i, entry in ipairs(list) do if entry.id == id then index = i end end
    if index then
        if list[index].amount == amount then return false end
        if amount then list[index].amount = amount else table.remove(list, index) end
    elseif amount and name and #list < restock.limit then
        list[#list+1] = { id = id, amount = amount, name = label(name, id) }
    else
        return false
    end
    E.Edit(B, "character", field, list)
    return true
end

-- One pass answers both how much is carried and how much still fits.
local function scan()
    local bags = { count = {}, stacks = {}, free = {} }
    local regular = S.expect(Constants.InventoryConstants.NumBagSlots, "number")
    for bag = 0, E.LastBag() do
        local slots, empty = C.GetContainerNumSlots(bag), 0
        assert(whole(slots, bag == 0 and 1 or 0, 1000))
        for slot = 1, slots do
            local item = S.read(C.GetContainerItemInfo(bag, slot))
            if item then
                local id, count = item.itemID, item.stackCount
                assert(whole(id, 1) and whole(count, 1))
                bags.count[id] = (bags.count[id] or 0) + count
                if S.expect(item.isLocked, "boolean") == false then
                    bags.stacks[id] = bags.stacks[id] or {}
                    table.insert(bags.stacks[id], count)
                end
            else
                empty = empty+1
            end
        end
        if slots > 0 then
            local free, family = C.GetContainerNumFreeSlots(bag)
            assert(whole(free, 0))
            table.insert(bags.free, { slots = math.min(free, empty), family = S.read(family), reagents = bag > regular })
        end
    end
    return bags
end

local function overlaps(a, b)
    while a > 0 and b > 0 do
        if a % 2 == 1 and b % 2 == 1 then return true end
        a, b = math.floor(a/2), math.floor(b/2)
    end
    return false
end

-- Both clients report the general family for the reagent bag, which takes
-- only crafting reagents. A bag of unknown family offers no space.
local function accepts(bag, item, special)
    if not whole(bag.family, 0) then return false end
    if bag.reagents then return special and item.reagent end
    if bag.family == 0 then return not special end
    return special and whole(item.family, 1) and overlaps(bag.family, item.family)
end

-- Fill stacks first, then special bags, then regular ones, as the game does.
local function fits(buys, bags)
    for _, buy in ipairs(buys) do
        local item, left = buy.item, buy.quantity
        for _, count in ipairs(bags.stacks[buy.id] or {}) do left = left - math.max(0, item.stack-count) end
        local slots = math.max(0, math.ceil(left/item.stack))
        for _, special in ipairs({ true, false }) do
            for _, bag in ipairs(bags.free) do
                if accepts(bag, item, special) then
                    local used = math.min(slots, bag.slots)
                    bag.slots, slots = bag.slots-used, slots-used
                end
            end
        end
        if slots > 0 then return false end
    end
    return true
end

-- Accept only offers that Blizzard sells for money without asking again.
local function look(index)
    local offer = S.offer(index)
    if offer.currency or offer.spell or offer.extended or offer.quest or not offer.purchasable then return nil, "special" end
    local limit = S.read(GetMerchantItemMaxStack(index))
    local highest = S.expect(MERCHANT_HIGH_PRICE_COST, "number")
    local info = { C_Item.GetItemInfo(offer.link) }
    local quality, stack = S.read(info[3]), S.read(info[8])
    if S.read(info[1]) == nil then return nil, "loading" end
    if not whole(offer.price, 1, highest-1) or not whole(offer.count, 1, restock.most) or not whole(offer.stock, -1)
        or not whole(limit, offer.count) or not whole(stack, 2) or not whole(quality, 0) then return nil, "special" end
    return {
        id = offer.id, offer = offer, stack = stack, limit = limit - limit % offer.count,
        reagent = S.read(info[17]) == true, family = S.read(C_Item.GetItemFamily(offer.link)),
        junk = B.Rules.isJunk(offer.id, quality), available = offer.stock < 0 or offer.stock >= offer.count,
    }
end

local function better(a, b)
    if a.available ~= b.available then return a.available end
    local x, y = a.offer.price*b.offer.count, b.offer.price*a.offer.count
    return x < y or (x == y and a.offer.count < b.offer.count)
end

-- Find the best offer per item. One unreadable slot of an item makes the
-- whole item unknown, because that slot could be the cheaper one.
local function offers(wanted)
    local found, order = {}, {}
    for index = 1, S.expect(GetMerchantNumItems(), "number") do
        local id = S.read(GetMerchantItemID(index))
        if id and (not wanted or wanted[id]) then
            local ok, item, reason = pcall(look, index)
            local old = found[id]
            if not old then order[#order+1] = id end
            if not ok or reason == "loading" then
                found[id] = { reason = "loading" }
            elseif item then
                if not old or (old.reason ~= "loading" and (not old.item or better(item, old.item))) then
                    found[id] = { item = item }
                end
            elseif not old then
                found[id] = { reason = reason }
            end
        end
    end
    return found, order
end

local function available()
    return not blocked and not restock.failed and type(BuyMerchantItem) == "function"
        and C_Timer and type(C_Timer.After) == "function"
end
restock.available = available

-- No purchase during a sale, over a prompt or while a stack is being split.
local function ready()
    return I.merchantReady() and not B.Merchant.selling and not S.prompt()
        and S.read(B.Skin.check(StackSplitFrame):IsShown()) == false
end

-- Requests count as carried until the shop closes, even if they were refused.
-- Bag counts can lag behind them.
local function held(id, live)
    return math.max(live, visit.expected[id] or 0)
end

-- Return a reason for buying nothing or the quantity in whole bundles.
local function choose(entry, live, found)
    if not found then return "absent" end
    local item = found.item
    if not item then return found.reason end
    if item.junk then return "junk" end
    if live >= entry.amount then return "stocked" end
    local bundle, stock = item.offer.count, item.offer.stock
    local missing = entry.amount - held(entry.id, live)
    if missing < bundle and entry.amount-live >= bundle then return "requested" end
    if not item.available then return "soldOut" end
    if missing < bundle then return "bundle" end
    -- Limited stock can count items or bundles. Assume items, one request.
    if stock >= 0 then missing = math.min(missing, stock, item.limit) end
    return nil, missing - missing % bundle
end

local function byName(a, b)
    local x, y = E.FoldText(a.name), E.FoldText(b.name)
    if x ~= y then return x < y end
    return a.id < b.id
end

local function budget(plan, bags)
    if #plan.buys == 0 then return "idle" end
    local ok, able = pcall(ready)
    if not ok or not able then return "busy" end
    local balance = GetMoney()
    if not whole(balance, 0, math.huge) then return "unavailable" end
    if balance < plan.total then return "money" end
    return fits(plan.buys, bags) and "ready" or "room"
end

-- Read everything again on each call. The result decides both what the
-- button shows and what a click may buy.
function restock.evaluate()
    local plan = { rows = restock.items(), buys = {}, requests = {}, total = 0, state = "away" }
    table.sort(plan.rows, byName)
    local wanted = {}
    for _, row in ipairs(plan.rows) do wanted[row.id] = true end
    local ok, bags = pcall(scan)
    bags = ok and bags
    for _, row in ipairs(plan.rows) do row.carried = bags and (bags.count[row.id] or 0) or nil end
    if not visit or not I.merchantInteracting() then return plan end
    local found
    if available() and bags then ok, found = pcall(offers, wanted) end
    if not available() or not bags or not ok then
        plan.state = "unavailable"
        return plan
    end
    plan.state = "none"
    for _, row in ipairs(plan.rows) do
        local offer = found[row.id]
        local item = offer and offer.item
        row.reason, row.quantity = choose(row, row.carried, offer)
        row.bundle = item and item.offer.count
        if row.reason ~= "absent" then plan.state = "idle" end
        if row.quantity then
            row.cost = row.quantity/row.bundle*item.offer.price
            plan.total = plan.total + row.cost
            plan.buys[#plan.buys+1] = { id = row.id, name = row.name, amount = row.amount, item = item,
                held = held(row.id, row.carried), quantity = row.quantity, cost = row.cost }
            local left = row.quantity
            while left > 0 do
                local count = math.min(left, item.limit)
                table.insert(plan.requests, { id = row.id, amount = row.amount, item = item, quantity = count,
                    cost = count/row.bundle*item.offer.price })
                left = left-count
            end
        end
    end
    for _, row in ipairs(plan.rows) do
        if row.reason == "loading" then
            plan.state = "loading"
            return plan
        end
    end
    if plan.state == "idle" then plan.state = budget(plan, bags) end
    return plan
end

-- What this shop sells that a list can hold, in the merchant's own order.
function restock.goods()
    if not visit or not available() or not I.merchantInteracting() then return end
    local ok, found, order = pcall(offers)
    if not ok then return end
    local listed, rows = {}, {}
    for _, entry in ipairs(restock.items()) do listed[entry.id] = true end
    for _, id in ipairs(order) do
        local item = found[id].item
        if item and not item.junk then
            local bundle = item.offer.count
            local amount = math.max(bundle, math.min(item.stack, restock.most))
            rows[#rows+1] = { id = id, name = label(item.offer.name, id), icon = item.offer.texture, bundle = bundle,
                price = item.offer.price, amount = amount - amount % bundle, listed = listed[id] == true }
        end
    end
    return rows
end

local reasons = { absent = L.restockAbsent, special = L.restockSpecial, loading = L.restockLoading, junk = L.restockJunk,
    stocked = L.restockFull, requested = L.restockRequested, soldOut = L.soldOut }

function restock.describe(row)
    if row.quantity then return L.restockBuy:format(row.quantity, money(row.cost)) end
    if row.reason == "bundle" then return L.restockBundle:format(row.bundle) end
    return reasons[row.reason] or ""
end

local function caption(plan)
    local state = plan.state
    if state == "idle" then
        local text = L.restockDone
        for _, row in ipairs(plan.rows) do
            if row.reason == "requested" then return L.restockPending, L.restockPendingHint end
            if row.reason ~= "stocked" and row.reason ~= "absent" then text = L.restockIdle end
        end
        return text
    end
    if state == "loading" then return L.restockLoading end
    if state == "busy" then return L.restockBusy, L.restockBusyHint end
    if state == "money" then return L.restockPoor:format(money(plan.total)) end
    if state == "room" then return L.restockRoom:format(money(plan.total)) end
    if state ~= "ready" then return E.L.unavailable end
    local text = #plan.buys == 1 and L.restockOne:format(money(plan.total))
        or L.restockMany:format(#plan.buys, money(plan.total))
    return text, L.restockClick
end

-- List every item with its quantity and cost, then what is left out and why.
local function describe(self)
    if not shown or not GameTooltip then return end
    local lines = {}
    for _, buy in ipairs(shown.buys) do
        lines[#lines+1] = buy.quantity .. " × " .. buy.name .. "   ·   " .. money(buy.cost)
    end
    for _, row in ipairs(shown.rows) do
        if row.reason and row.reason ~= "absent" then lines[#lines+1] = row.name .. "   ·   " .. restock.describe(row) end
    end
    local title, hint = caption(shown)
    if restock.buying then title, hint = restock.progress, nil end
    W.ShowTooltip(self, title, hint)
    W.AddTooltipLines(lines)
end

local function draw(plan)
    shown = plan
    button:SetShown(plan.state ~= "none" and plan.state ~= "away")
    button.label:SetText((caption(plan)))
    button:SetState(false, plan.state == "ready")
    if GameTooltip and GameTooltip:IsShown() and GameTooltip:IsOwned(button) then describe(button) end
end

-- Off keeps only the wait for the shop to close, and only after a request.
local function listen()
    restock:UnregisterAllEvents()
    if not enabled then
        if visit then E.Listen(restock, "MERCHANT_CLOSED") end
        return
    end
    for _, event in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
        if not E.Listen(restock, event) then blocked = true end
    end
    E.Listen(restock, "MERCHANT_SHOW")
    E.Listen(restock, "MERCHANT_CLOSED")
    if not visit and not B.RestockList.shown() then return end
    for _, event in ipairs({ "MERCHANT_UPDATE", "MERCHANT_FILTER_ITEM_UPDATE", "BAG_UPDATE_DELAYED", "PLAYER_MONEY",
        "ITEM_DATA_LOAD_RESULT", "CURSOR_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
        E.Listen(restock, event)
    end
end
restock.listen = listen

local function fail()
    restock.failed = true
    restock.apply(false)
end

local function guard(event, fn)
    return E.Diagnostics.Guard(B, "restock", event, fn, fail)
end

-- Selling and the settings call this too. A failure here ends only restocking.
restock.Refresh = guard("Refresh", function()
    if not enabled or restock.buying then return end
    local list = B.RestockList.shown()
    if not list and not (visit and open) then return end
    local plan = restock.evaluate()
    if visit and open then draw(plan) end
    if list then B.RestockList.refresh(plan) end
end)

local function finish(message)
    visit.batch, restock.buying = nil, false
    W.Message(B.name, message)
    B.Review.invalidate(L.stale)
    B.Merchant.UpdateQuick()
    restock.Refresh()
end

-- A queued timer owns only its original batch. Clearing it also prevents an
-- old callback from continuing in a later one.
local function cancel()
    if visit and visit.batch then
        finish(blocked and L.restockBlocked or visit.batch.sent and L.restockStopped or L.restockChanged)
    end
end

local function stop()
    if blocked then return end
    blocked = true
    if visit and visit.batch then cancel() else restock.Refresh() end
end

-- Compare the original offer, rule and limit with the live ones just before
-- each request. The rest of the batch must stay affordable and wanted.
local function current(batch, request)
    if not enabled or blocked or B.settings.restock ~= true or E.db ~= batch.db or saved() ~= batch.source then return false end
    if not S.same(look(request.item.offer.index), request.item) then return false end
    local balance = GetMoney()
    if not whole(balance, 0, math.huge) or balance < batch.left then return false end
    local live = held(request.id, scan().count[request.id] or 0)
    if live+request.quantity > request.amount or not ready() then return false end
    -- Charge before the call, which can dispatch events synchronously.
    visit.expected[request.id] = live+request.quantity
    return true
end

local function start(plan)
    local batch = { index = 1, left = plan.total, source = saved(), db = E.db }
    visit.batch, restock.buying = batch, true
    restock.progress = L.restocking:format(0, #plan.requests)
    B.Merchant.UpdateQuick()
    local advance
    advance = E.Diagnostics.Guard(B, "restock", "Advance", function()
        if not visit or visit.batch ~= batch then return end
        local request = plan.requests[batch.index]
        local ok, valid = pcall(current, batch, request)
        if not ok or not valid then return cancel() end
        batch.sent, requesting = true, true
        ok = E.Diagnostics.Call(B.name, "restock", "BuyMerchantItem", BuyMerchantItem, request.item.offer.index, request.quantity)
        requesting = nil
        if not ok then stop() end
        if not visit or visit.batch ~= batch then return end
        batch.left = batch.left - request.cost
        if batch.index == #plan.requests then return finish(L.restockCheck:format(money(plan.total))) end
        restock.progress = L.restocking:format(batch.index, #plan.requests)
        batch.index = batch.index+1
        button.label:SetText(restock.progress)
        button:SetState(false, false)
        B.Review.progress(restock.progress)
        B.RestockList.progress(restock.progress)
        if not E.Diagnostics.Call(B.name, "restock", "After", C_Timer.After, 0.1, advance) then stop() end
    end, stop)
    advance()
end

-- Only a left press and release on the same plan can buy. Consume it before
-- reading anything that could change it.
local function click(_, key, down)
    local plan = pressed
    pressed = nil
    if not plan or secret(key) or key ~= "LeftButton" or secret(down) or down
        or not enabled or blocked or not visit or restock.buying then return end
    local fresh = restock.evaluate()
    if fresh.state ~= "ready" or fresh.total ~= plan.total or not S.same(fresh.buys, plan.buys) then
        W.Message(B.name, L.restockChanged)
        return restock.Refresh()
    end
    start(fresh)
end

function restock.Place()
    if not open then return end
    local above = B.Merchant.LastAction()
    open:ClearAllPoints()
    if above then open:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, -4)
    else open:SetPoint("TOPLEFT", MerchantFrame, "TOPRIGHT", 6, 0) end
end

-- A purchase made by hand can still be on its way when the player restocks.
local function track()
    hooksecurefunc("BuyMerchantItem", function(index, quantity)
        if requesting or not enabled or not visit then return end
        pcall(function()
            local offer = S.offer(index)
            quantity = quantity == nil and offer.count or quantity
            assert(offer.id and whole(quantity, 1))
            visit.expected[offer.id] = held(offer.id, scan().count[offer.id] or 0) + quantity
        end)
        restock.Refresh()
    end)
    if MerchantFrame_UpdateMerchantInfo then hooksecurefunc("MerchantFrame_UpdateMerchantInfo", restock.Refresh) end
    if MerchantFrame_UpdateBuybackInfo then hooksecurefunc("MerchantFrame_UpdateBuybackInfo", restock.Refresh) end
end

local function build()
    open = W.Action(MerchantFrame, 0, 0, 184, 32, "supplies", "", function() B.RestockList.toggle() end)
    W.SetFittedText(open.label, L.restockList)
    -- Blizzard can show the shop after MERCHANT_SHOW.
    open:HookScript("OnShow", restock.Refresh)
    button = W.Button(MerchantFrame, 0, 0, 322, 40, "", click):SetVariant("primary")
    button:ClearAllPoints()
    button:SetPoint("TOPLEFT", open, "BOTTOMLEFT", 0, -4)
    button:RegisterForClicks("LeftButtonUp")
    button:SetMotionScriptsWhileDisabled(true)
    button:HookScript("OnMouseDown", function(self, key)
        pressed = nil
        if not secret(key) and key == "LeftButton" and self:IsEnabled() then pressed = shown end
    end)
    button:HookScript("OnEnter", describe)
    button:HookScript("OnLeave", function(self)
        pressed = nil
        W.HideTooltip(self)
    end)
    button:HookScript("OnHide", guard("OnHide", function(self)
        pressed = nil
        W.HideTooltip(self)
        cancel()
    end))
    restock.open, restock.button = open, button
end

local function show()
    if I.merchantShown() == nil then return end
    if not hooked and hooksecurefunc and type(BuyMerchantItem) == "function" then
        hooked = true
        track()
    end
    if not open then build() end
    restock.Place()
    open:Show()
    restock.Refresh()
end

local function hide()
    shown, pressed = nil, nil
    if open then
        open:Hide()
        button:Hide()
    end
end

restock:SetScript("OnEvent", guard(nil, function(_, event, source, action)
    if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        if secret(source) or secret(action) then
            if requesting then stop() end
        elseif source == addon and (requesting or (type(action) == "string" and action:find("BuyMerchantItem", 1, true))) then
            stop()
        end
    elseif event == "MERCHANT_CLOSED" then
        cancel()
        visit = nil
        hide()
        listen()
        restock.Refresh()
    elseif event == "MERCHANT_SHOW" then
        if visit then return restock.Refresh() end
        visit = { expected = {} }
        listen()
        show()
    elseif event ~= "ITEM_DATA_LOAD_RESULT" or (not secret(action) and action) then
        -- Reading an item that failed to load would only ask for it again.
        if event == "PLAYER_REGEN_DISABLED" then
            cancel()
            B.RestockList.close()
        elseif event == "CURSOR_CHANGED" then
            if E.InventoryBusy() then cancel() end
            local now = E.InventoryCursor()
            if now == cursor then return end
            cursor = now
        end
        restock.Refresh()
        -- The client reports the lockdown only after this event.
        if event == "PLAYER_REGEN_DISABLED" and shown and shown.state == "ready" then
            shown.state = "busy"
            draw(shown)
        end
    end
end))

function restock.apply(wanted)
    wanted = wanted and not restock.failed
    -- An edited, reset or restored list ends a running batch.
    if visit and visit.batch and (not wanted or visit.batch.db ~= E.db or visit.batch.source ~= saved()) then cancel() end
    if wanted ~= (enabled == true) then
        enabled = wanted
        if enabled then
            -- Turning it on at an open shop shows the controls. Requests from
            -- earlier in the same visit still count.
            local ok, here = pcall(I.merchantShown)
            if not visit and (ok and here or I.merchantInteracting()) then visit = { expected = {} } end
        else
            if visit and not next(visit.expected) then visit = nil end
            hide()
            B.RestockList.close()
        end
        listen()
        if enabled and visit then return show() end
    end
    restock.Place()
    restock.Refresh()
end
