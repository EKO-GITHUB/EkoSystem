local _, B = ...
local S = {}
B.Stock = S

-- Reject an incomplete read before using it as a search result or click target.
-- MerchantItemInfo is not guaranteed to return a row, even inside the count.
local function read(value)
    assert(not (issecretvalue and issecretvalue(value)))
    return value
end
S.read = read

local function expect(value, kind)
    assert(type(read(value)) == kind)
    return value
end
S.expect = expect

local function cost(index, slot)
    local texture, amount, link, currency = GetMerchantItemCostItem(index, slot)
    if not read(texture) then return end
    read(link)
    read(currency)
    assert(expect(amount, "number") > 0 and (type(link) == "string" or type(currency) == "string"))
    return { slot = slot, texture = texture, amount = amount, link = link, currency = currency }
end

function S.offer(index)
    local info = expect(C_MerchantFrame.GetItemInfo(index), "table")
    local item = {
        index = index, id = read(GetMerchantItemID(index)), link = read(GetMerchantItemLink(index)),
        currency = read(info.currencyID), spell = read(info.spellID),
        name = read(info.name), texture = expect(info.texture, "number"),
        price = expect(info.price, "number"), count = expect(info.stackCount, "number"),
        stock = expect(info.numAvailable, "number"), usable = expect(info.isUsable, "boolean"),
        purchasable = expect(info.isPurchasable, "boolean"), quest = expect(info.isQuestStartItem, "boolean"),
        extended = expect(info.hasExtendedCost, "boolean"),
        refundable = expect(C_MerchantFrame.IsMerchantItemRefundable(index), "boolean"),
        costs = {},
    }
    assert(item.count > 0 and item.price >= 0 and (item.currency or item.spell
        or (type(item.id) == "number" and item.id > 0 and type(item.link) == "string" and item.link ~= "")))
    if item.currency then
        local display = read(C_CurrencyInfo.GetCurrencyContainerInfo(item.currency, item.stock))
        if display then
            item.name = read(display.name)
            item.texture = expect(display.icon, "number")
            item.available = expect(display.displayAmount, "number")
        end
    end
    assert(type(item.name) == "string" and item.name ~= "")
    if item.extended then
        local count = expect(GetMerchantItemCostInfo(index), "number")
        for slot = 1, MAX_ITEM_COST do
            local part = cost(index, slot)
            if part then item.costs[#item.costs+1] = part end
        end
        assert(count > 0 and count == #item.costs)
    end
    return item
end

-- Compare both directions for optional fields, including currency and spell
-- identities. Different vendors can offer the same link at different prices.
local function same(a, b)
    if a == b then return true end
    if type(a) ~= "table" or type(b) ~= "table" then return false end
    for k, v in pairs(a) do if not same(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end
S.same = same

function S.current(row)
    local item = row.offer
    if not item or not row:IsVisible() or read(row:GetID()) ~= item.index then return false end
    local ok, live = pcall(S.offer, item.index)
    return ok and same(item, live)
end

-- Blizzard's four purchase prompts all consume the shared MerchantFrame
-- index and count on acceptance. Never dispatch a second click over one.
local prompts = {
    "CONFIRM_HIGH_COST_ITEM", "CONFIRM_PURCHASE_TOKEN_ITEM",
    "CONFIRM_PURCHASE_NONREFUNDABLE_ITEM", "CONFIRM_PURCHASE_ITEM_DELAYED",
}
local pending, held
local function prompt()
    for _, key in ipairs(prompts) do
        if read(StaticPopup_Visible(key)) then return key end
    end
end
S.prompt = prompt

function S.trackPrompt(row)
    -- Native bag and equipment drops can open the same prompts later.
    local key = prompt()
    if key then
        pending = { key = key, item = row.offer, count = read(MerchantFrame.count) }
    end
end

function S.checkPrompt(stock)
    if not pending then return end
    local item, key = pending.item, pending.key
    if not read(StaticPopup_Visible(key)) then
        pending = nil
    elseif not stock or not same(item, stock[item.index]) or read(MerchantFrame.itemIndex) ~= item.index
        or read(MerchantFrame.count) ~= pending.count then
        StaticPopup_Hide(key)
        pending = nil
    end
end

function S.cursorChanged()
    if held and read(GetCursorInfo()) ~= "merchant" then held = nil end
end

-- Release references before this physical row can represent another offer.
-- A bag drop can still consult the button's ID and price while carrying it.
function S.retire(row)
    row.down, row.split = nil, nil
    if row.hasStackSplit == 1 and read(B.Skin.check(StackSplitFrame).owner) == row then
        StackSplitFrame:Hide()
    end
    if held == row then
        local kind, index = GetCursorInfo()
        if read(kind) == "merchant" then
            -- An unknown cursor must never be cleared or rebound. A blocked
            -- cancellation leaves the old row pinned until the cursor changes.
            assert(read(index) == row.offer.index and not row.cancelled)
            row.cancelled = true
            ClearCursor()
            assert(read(GetCursorInfo()) ~= "merchant")
        end
        held = nil
    end
end

local function ready(row)
    return B.Shop.ready() and B.Inventory.merchantReady() and not read(MerchantFrame.refundItem)
        and not prompt() and not read(B.Skin.check(StackSplitFrame):IsShown()) and S.current(row)
end

function S.press(row, key)
    row.down = nil
    if read(key) == "LeftButton" or key == "RightButton" then
        if ready(row) then row.down = { item = row.offer, key = key } end
    end
end

function S.click(row, key, drag)
    local down = row.down
    row.down = nil
    if not down or down.item ~= row.offer or read(key) ~= down.key or not ready(row) then return end
    if not drag and read(IsModifiedClick()) then
        MerchantItemButton_OnModifiedClick(row, key)
        if read(StackSplitFrame.owner) == row and read(StackSplitFrame:IsShown()) then
            row.split = down.item
        end
    else
        if key == "LeftButton" then held, row.cancelled = row, nil end
        MerchantItemButton_OnClick(row, key)
    end
end

function S.bind(row, guard)
    MerchantItemButton_OnLoad(row)
    local split = assert(row.SplitStack)
    row:HookScript("OnMouseDown", guard(S.press))
    row:SetScript("OnDragStart", guard(function(self) S.click(self, "LeftButton", true) end))
    -- StackSplitOkayButton hides the picker before calling the owner's
    -- SplitStack. Check the original selection again at that exact point.
    row.SplitStack = guard(function(self, amount)
        local item = self.split
        self.split = nil
        if item and item == self.offer and read(StackSplitFrame.owner) == self
            and expect(amount, "number") > 0 and amount % item.count == 0
            and amount <= expect(StackSplitFrame.maxStack, "number") and ready(self) then
            split(self, amount)
        end
    end)
end
