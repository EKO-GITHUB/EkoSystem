local _, B = ...
local E = EkoSystem
local W, L, S = E.Widgets, B.L, B.Stock
local read = S.read
local rows, pitch, width = 5, 52, 296
local right = width - 8

local function leave(owner)
    if read(GameTooltip:IsOwned(owner)) then
        GameTooltip:Hide()
        ResetCursor()
    end
    if owner.offer then
        owner.down = nil
        if B.Inventory.merchantShown() ~= nil and read(MerchantFrame.itemHover) == owner.offer.index then
            MerchantFrame.itemHover = nil
        end
    end
end

local function describe(owner)
    local row = owner.row or owner
    if not B.Shop.ready() or not S.current(row) then return leave(owner) end
    if row == owner then
        MerchantItemButton_OnEnter(row)
    elseif owner.slot then
        GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
        GameTooltip:SetMerchantCostItem(row.offer.index, owner.slot)
    end
end

local function tooltip(owner, guard)
    owner.UpdateTooltip = guard(describe)
    owner:HookScript("OnEnter", owner.UpdateTooltip)
    owner:HookScript("OnLeave", guard(leave))
    owner:HookScript("OnHide", guard(leave))
end

local function makeRow(list, i, guard)
    local row = W.Button(list, 0, 2+(i-1)*pitch, width, pitch-2, "", guard(S.click))
    row:Hide()
    S.bind(row, guard)
    tooltip(row, guard)
    row.icon = W.Icon(row, 8, 13, 24)
    row.quest = W.Icon(row, 8, 13, 24, TEXTURE_ITEM_QUEST_BANG)
    row.warn = W.Glyph(row, 22, 27, 16, "warning", W.warning)
    row.label:ClearAllPoints()
    row.label:SetPoint("TOPLEFT", 42, -1)
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)
    row.quantity = W.Label(row, right-80, 1, 80, 24, W.font.small, W.accent, "RIGHT")
    row.quantity:ClearAllPoints()
    row.quantity:SetPoint("TOPRIGHT", -8, -1)
    row.quantity:SetWordWrap(false)
    row.stock = W.Label(row, 42, 25, 100, 23, W.font.small, W.muted)
    row.stock:SetWordWrap(false)
    row.money = W.Label(row, 42, 25, right-42, 23, W.font.small, W.muted, "RIGHT")
    row.money:SetWordWrap(false)
    row.parts = {}
    for j = 1, MAX_ITEM_COST do
        local part = CreateFrame("Frame", nil, row)
        part.row = row
        part.amount = W.Label(part, 0, 0, 80, 23, W.font.small, W.muted, "RIGHT")
        part.icon = W.Icon(part, 0, 0, 16)
        part.icon:ClearAllPoints()
        part.icon:SetPoint("RIGHT")
        part:EnableMouse(true)
        tooltip(part, guard)
        row.parts[j] = part
    end
    return row
end

local function measure(label, text)
    label:SetText(text)
    if text == "" then return 0 end
    return math.ceil(S.expect(label:GetUnboundedStringWidth(), "number")) + 2
end

local function prices(row, item)
    local edge = right
    local money = item.price > 0 or not item.extended
    if money then edge = edge - measure(row.money, S.expect(GetMoneyString(item.price, true), "string")) - 8 end
    row.money:SetShown(money)
    for i = MAX_ITEM_COST, 1, -1 do
        local part, cost = row.parts[i], item.costs[i]
        part.slot = cost and cost.slot
        W.SetIcon(part.icon, cost and cost.texture)
        if cost then
            local w = measure(part.amount, tostring(cost.amount))
            part.amount:SetSize(w, 23)
            part:SetSize(w+20, 23)
            edge = edge-w-20
            part:ClearAllPoints()
            part:SetPoint("TOPLEFT", edge, -25)
            edge = edge-8
        end
        part:SetShown(cost ~= nil)
    end
    -- Never clip a required cost. Keep the native view if the price is too wide.
    assert(edge >= 34)
    local stock = item.available or item.stock
    local text = stock == 0 and L.soldOut or stock > 0 and L.inStock:format(stock) or ""
    local quantity = item.count > 1 and ("×" .. item.count) or ""
    -- On a crowded price line, put the short bundle count beside the cost
    -- and give the longer localized stock label room beside the name.
    if measure(row.stock, text) > edge-42 and text ~= "" then
        if measure(row.stock, quantity) <= edge-42 then
            text, quantity = quantity, text
        else
            quantity = quantity == "" and text or quantity .. " · " .. text
            text = ""
        end
    end
    row.stock:SetSize(math.max(1, edge-42), 23)
    row.stock:SetShown(text ~= "")
    local size = measure(row.quantity, quantity)
    assert(right-42-size >= 64)
    row.quantity:SetSize(math.max(1, size), 24)
    row.label:SetSize(right-42-(size > 0 and size+6 or 0), 24)
end

local function paint(row, item)
    if row.offer and not S.same(row.offer, item) then
        S.retire(row)
        leave(row)
        for _, part in ipairs(row.parts) do leave(part) end
        row.offer = nil
    end
    if not item then row:Hide() return end
    row.offer = row.offer or item
    -- Match the fields consumed by Blizzard's click, split and popup helpers.
    if read(row:GetID()) ~= item.index then row:SetID(item.index) end
    assert(read(row:GetID()) == item.index)
    row.hasItem, row.name, row.link, row.texture = true, item.name, item.link, item.texture
    row.count, row.extendedCost = item.count, item.extended or nil
    row.showNonrefundablePrompt = not item.refundable
    row.price = (not item.extended or item.price > 0) and item.price or nil
    local color = item.link and (item.link:match("^(|c%x%x%x%x%x%x%x%x)") or item.link:match("^(|cn%w+:)"))
    row.label:SetText(color and color .. item.name .. "|r" or item.name)
    W.SetIcon(row.icon, item.texture)
    local heirloom = item.id and read(C_Heirloom.IsItemHeirloom(item.id))
    local known = heirloom and read(C_Heirloom.PlayerHasHeirloom(item.id))
    local unavailable = known or (item.available or item.stock) == 0
    row.icon:SetDesaturated(not not unavailable)
    row.quest:SetShown(item.quest)
    row.warn:SetShown(unavailable or not item.purchasable or (not item.usable and not heirloom)
        or read(CanAffordMerchantItem(item.index)) == false)
    prices(row, item)
    row:Show()
    if read(row:IsMouseMotionFocus()) then describe(row) end
    for _, part in ipairs(row.parts) do
        if part.slot and read(part:IsMouseMotionFocus()) then describe(part) end
    end
end

function B.StockList(host, guard)
    local f = CreateFrame("Frame", nil, host)
    f:Hide()
    f:SetPoint("TOPLEFT", 8, -64)
    f:SetSize(320, 304)
    f:EnableMouse(true)
    W.Fill(f, W.panel)
    f.list = CreateFrame("Frame", nil, f)
    f.list:SetPoint("TOPLEFT", 0, -40)
    f.list:SetSize(320, rows*pitch+4)
    f.empty = W.Label(f.list, 12, 72, 296, 96, nil, W.muted, "CENTER")
    f.rows = {}
    for i = 1, rows do f.rows[i] = makeRow(f.list, i, guard) end
    local function draw()
        local offset = S.expect(f.scroll:GetValue(), "number")
        for i, row in ipairs(f.rows) do paint(row, f.matches[offset+i]) end
    end
    f.scroll = W.Scrollbar(f.list, rows, pitch, guard(function()
        if not f.configuring then B.Shop.scroll(draw) end
    end))
    function f:Filter(stock, reset)
        self.matches = {}
        local query = S.expect(self.search:GetText(), "string")
        for _, item in ipairs(stock) do
            if query == "" or E.Matches(item.name, query) then self.matches[#self.matches+1] = item end
        end
        self.empty:SetShown(#self.matches == 0)
        self.empty:SetText(#stock == 0 and L.vendorEmpty or L.vendorNoMatch)
        self.configuring = true
        self.scroll:Configure(#self.matches, reset and 0 or read(self.scroll:GetValue()) or 0)
        self.configuring = nil
        draw()
    end
    f.search = W.Search(f, 0, 0, 320, guard(function()
        if f:IsVisible() then B.Shop.refresh(true) end
    end), L.vendorSearch)
    f.search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    return f
end
