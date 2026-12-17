local _, B = ...
local E, I, R = EkoSystem, B.Inventory, B.Rules
local Learning = CreateFrame("Frame")
B.Learning = Learning
local CAP, THRESHOLD, MAX_ITEMS = 12, 5, 1024
local database, previous, visit
local acquired = {}

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

local function integer(value, minimum)
    return not secret(value) and type(value) == "number" and value >= minimum and value % 1 == 0
end

-- Count every copy, even in excluded bags. Only the opening scan needs prices
-- and eligibility. One protected or unknown stack disqualifies its whole ID.
local function carried(opening)
    local totals, items = {}, {}
    for bag = 0, E.LastBag() do
        local slots = C_Container.GetContainerNumSlots(bag)
        if not integer(slots, bag == 0 and 1 or 0) or slots > 256 then return end
        for slot = 1, slots do
            local item = C_Container.GetContainerItemInfo(bag, slot)
            if secret(item) then return end
            if item ~= nil then
                if type(item) ~= "table" then return end
                local id, count = item.itemID, item.stackCount
                if not integer(id, 1) or not integer(count, 1) then return end
                if opening and acquired[id] and items[id] ~= false then
                    local name = I.learnableName(bag, slot, item)
                    items[id] = name and { name = name, sold = 0 } or false
                end
                totals[id] = (totals[id] or 0) + count
            end
        end
    end
    return totals, items
end

-- Only a positive change outside the merchant can start a new observation.
-- Initial inventory, slot moves, reloads and buybacks are not acquisitions.
local function baseline(totals, pickups)
    for id in pairs(acquired) do
        if not totals or totals[id] ~= previous[id] then acquired[id] = nil end
    end
    if pickups and totals and previous then
        for id, count in pairs(totals) do
            if count > (previous[id] or 0) and not R.get(id) then acquired[id] = true end
        end
    end
    previous = totals
end

-- Explicit rules and Quick sell invalidate even an in-flight observation.
function Learning.ignore(id)
    local pending = acquired[id] or (visit and visit.items[id])
    acquired[id] = nil
    if visit then visit.items[id] = nil end
    return not not pending
end

local function buyback()
    local size = GetNumBuybackItems()
    if not integer(size, 0) or size > CAP then return end
    local list = {}
    for i = 1, size do
        local id = C_MerchantFrame.GetBuybackItemID(i)
        local _, _, _, count = GetBuybackItemInfo(i)
        if not integer(id, 1) or not integer(count, 1) then return end
        list[i] = { id = id, count = count }
    end
    return list
end

-- Blizzard appends the newest receipt and drops the oldest at capacity.
-- Match the longest surviving suffix so repeats never manufacture a sale.
-- A shrink, unexpected edit or complete loss of overlap is ambiguous.
local function retained(old, new)
    if not new or #new < #old then return end
    if #old == 0 then return 0 end
    for length = #old, 1, -1 do
        local match = true
        for i = 1, length do
            local a, b = old[#old - length + i], new[i]
            if a.id ~= b.id or a.count ~= b.count then match = false break end
        end
        if match then return length end
        if #new < CAP then return end
    end
end

local function start()
    if not next(acquired) or not I.merchantReady(true) then return false end
    local totals, items = carried(true)
    if not totals then return false end
    for id, item in pairs(items) do
        if item and totals[id] == previous[id] then
            item.initial, item.left = totals[id], totals[id]
        else
            items[id] = nil
        end
    end
    if not next(items) then return false end
    local list = buyback()
    return list and { items = items, receipts = list } or false
end

local function update(event)
    if not I.merchantReady() then return false end
    local list = buyback()
    local kept = retained(visit.receipts, list)
    if not kept then return false end
    for i = kept + 1, #list do
        local receipt = list[i]
        local item = visit.items[receipt.id]
        if item then
            -- A buyback can restore the opening quantity before close. Never
            -- carry the original pickup over to a second visit in that case.
            acquired[receipt.id] = nil
            item.sold = item.sold + receipt.count
        end
    end
    visit.receipts = list
    if event == "MERCHANT_UPDATE" then
        visit.updated = true
    else
        local totals = carried()
        if not totals then return false end
        for id, item in pairs(visit.items) do
            local left = totals[id] or 0
            if left ~= item.left then acquired[id] = nil end
            if left > item.left then visit.items[id] = nil end
            item.left = left
        end
    end
    return visit
end

-- Give new items a chance even after many one-off sales. Make room by
-- dropping one of the least advanced counts, never a Keep or Sell rule.
function Learning.setCount(db, id, value)
    if value then db.junkVisits = db.junkVisits or {} end
    local counts = db.junkVisits
    if type(counts) ~= "table" then return end
    if value and not counts[id] then
        local size, least, lowest = 0, nil, THRESHOLD
        for key, n in pairs(counts) do
            size = size + 1
            if integer(n, 1) and n < lowest then least, lowest = key, n end
        end
        if size >= MAX_ITEMS then
            if not least then return end
            counts[least] = nil
        end
    end
    counts[id] = value
end

local function record(id, name)
    if R.get(id) then return end
    local db = R.ensure()
    local n = type(db.junkVisits) == "table" and db.junkVisits[id]
    if not integer(n, 1) or n >= THRESHOLD then n = 0 end
    if n + 1 < THRESHOLD then
        Learning.setCount(db, id, n + 1)
    elseif R.set(id, name, "sell") then
        E.Widgets.Message(B.name, B.L.learned:format(name))
    end
end

-- Wait until close so buying back a stack can still cancel the observation.
-- The interaction is gone by then, so only recheck the live bag totals.
local function finish()
    local current = visit
    visit = nil
    local totals = carried()
    baseline(totals)
    if not totals or not current or not current.updated or E.InventoryBusy() then return end
    for id, item in pairs(current.items) do
        if item.left ~= 0 or totals[id] or item.sold ~= item.initial then current.items[id] = nil end
    end
    return current.items
end

local function observe(event)
    -- nil is outside a visit. false skips everything until the matching close.
    if event == "MERCHANT_SHOW" then
        if visit == nil then visit = start() end
    elseif event == "MERCHANT_CLOSED" then
        if visit ~= nil then return finish() end
    elseif event == "PLAYER_LEAVING_WORLD" then
        previous, acquired, visit = nil, {}, nil
    elseif event == "PLAYER_ENTERING_WORLD" then
        acquired, visit = {}, nil
        baseline(carried(), false)
    elseif event == "PLAYER_REGEN_DISABLED" or event == "BAG_SLOT_FLAGS_UPDATED" then
        if visit then visit = false end
    elseif visit then
        visit = update(event)
    elseif visit == nil and event == "BAG_UPDATE_DELAYED" then
        local away = not MerchantFrame or I.merchantShown() == false
        baseline(carried(), away and not E.InventoryBusy())
    end
end

Learning:SetScript("OnEvent", function(_, event)
    if B.failed or not B.settings or not B.settings.learn or database ~= E.db
        or not E.Profiles.supported(E.db) or not E.Profiles.supported(EkoBagsDB) then
        Learning.apply(false)
        return
    end
    local ok, completed = E.Diagnostics.Call(B.name, "learning", event, observe, event)
    if not ok then
        -- An unavailable read must never turn into evidence of an empty bag.
        previous, acquired = nil, {}
        if visit ~= nil or event == "MERCHANT_SHOW" then visit = false end
    elseif completed then
        for id, item in pairs(completed) do record(id, item.name) end
    end
end)

function Learning.apply(enabled)
    if enabled and Learning.active and database == E.db then return end
    Learning.active = false
    Learning:UnregisterAllEvents()
    database, previous, acquired, visit = nil, nil, {}, nil
    if not enabled or not E.Profiles.supported(EkoBagsDB) or not I.canReview()
        or not (C_MerchantFrame and C_MerchantFrame.GetBuybackItemID and GetNumBuybackItems and GetBuybackItemInfo
            and C_PlayerInteractionManager and C_PlayerInteractionManager.IsInteractingWithNpcOfType
            and Enum.PlayerInteractionType and Enum.PlayerInteractionType.Merchant) then return end
    for _, event in ipairs({ "MERCHANT_SHOW", "MERCHANT_CLOSED", "MERCHANT_UPDATE", "BAG_UPDATE_DELAYED",
        "PLAYER_REGEN_DISABLED", "BAG_SLOT_FLAGS_UPDATED", "PLAYER_LEAVING_WORLD", "PLAYER_ENTERING_WORLD" }) do
        if not E.Listen(Learning, event) then
            Learning:UnregisterAllEvents()
            return
        end
    end
    database, Learning.active = E.db, true
    E.Diagnostics.Call(B.name, "learning", "PLAYER_ENTERING_WORLD", observe, "PLAYER_ENTERING_WORLD")
end
