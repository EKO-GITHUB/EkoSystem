local _, B = ...
local E = EkoSystem
local W, L, S = E.Widgets, B.L, B.Stock
local read = S.read
local columns, rows, area = 2, 6, 266
local width, gutter = 146, 4
local left, room, gap = 32, 110, 4

-- Every cell uses the same small font. A hidden label measures its text and
-- arrange sets the height of a line.
local ruler, textHeight, line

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
    local cell = owner.cell or owner
    if not B.Shop.ready() or not S.current(cell) then return leave(owner) end
    if cell == owner then
        MerchantItemButton_OnEnter(cell)
    elseif owner.slot then
        GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
        GameTooltip:SetMerchantCostItem(cell.offer.index, owner.slot)
    end
end

local function tooltip(owner, guard)
    owner.UpdateTooltip = guard(describe)
    owner:HookScript("OnEnter", owner.UpdateTooltip)
    owner:HookScript("OnLeave", guard(leave))
    owner:HookScript("OnHide", guard(leave))
end

local function dock(region, x, y)
    region:ClearAllPoints()
    region:SetPoint("LEFT", x, y)
    return region
end

local function makeCell(list, guard)
    local cell = W.Button(list, 0, 0, width, 0, "", guard(S.click), nil, W.font.small)
    cell:Hide()
    S.bind(cell, guard)
    tooltip(cell, guard)
    cell.icon = dock(W.Icon(cell, 0, 0, 24), 4, 0)
    cell.quest = dock(W.Icon(cell, 0, 0, 24, TEXTURE_ITEM_QUEST_BANG), 4, 0)
    cell.warn = dock(W.Glyph(cell, 0, 0, 16, "warning", W.warning), 15, -9)
    cell.check = dock(W.Glyph(cell, 0, 0, 16, "check", W.success), 15, -9)
    cell.label:SetJustifyH("LEFT")
    cell.quantity = W.Label(cell, 0, 0, 0, 0, W.font.small, W.accent)
    cell.stock = W.Label(cell, 0, 0, 0, 0, W.font.small, W.muted)
    cell.money = W.Label(cell, 0, 0, 0, 0, W.font.small, W.muted, "RIGHT")
    cell.money:SetWordWrap(false)
    cell.gold = W.Label(cell, 0, 0, 0, 0, W.font.small, W.muted, "RIGHT")
    cell.gold:SetWordWrap(false)
    cell.parts = {}
    for i = 1, MAX_ITEM_COST do
        local part = CreateFrame("Frame", nil, cell)
        part.cell = cell
        part.amount = W.Label(part, 0, 0, 0, 0, W.font.small, W.muted, "RIGHT")
        part.amount:SetWordWrap(false)
        part.icon = W.Icon(part, 0, 0, 14)
        part.icon:ClearAllPoints()
        part.icon:SetPoint("RIGHT")
        -- Show the cost's tooltip, but let the cell receive the click.
        part:EnableMouse(true)
        part:SetMouseClickEnabled(false)
        tooltip(part, guard)
        cell.parts[i] = part
    end
    return cell
end

-- A cell always holds three lines of text. Larger fonts get fewer, taller rows.
-- Ignore a fraction from pixel rounding. The spare units in seat cover it.
local function arrange(f)
    textHeight = math.floor(S.expect(ruler:GetLineHeight(), "number"))
    local count = math.min(rows, math.floor(area/(3*textHeight+2)))
    assert(textHeight > 0 and count > 0)
    if f.capacity == count*columns then return end
    local pitch = math.floor(area/count)
    line = math.floor((pitch-2)/3)
    f.capacity = count*columns
    f.scroll:SetRows(count, pitch)
    for i, cell in ipairs(f.cells) do
        local column = (i-1) % columns
        cell:SetPoint("TOPLEFT", column*(width+gutter), -2-(i-1-column)/columns*pitch)
        cell:SetSize(width, pitch-2)
    end
end

local function measure(text)
    ruler:SetText(text)
    return math.ceil(S.expect(ruler:GetUnboundedStringWidth(), "number")) + 2
end

-- Center text on its lines. Two spare units on each side absorb pixel
-- rounding, which could otherwise hide the second line of a name.
local function seat(label, x, first, size, count)
    label:SetPoint("TOPLEFT", x, 2-(first-1)*line)
    label:SetSize(size, (count or 1)*line+4)
end

-- Fill the bottom line from its right edge, then the line above. Never clip
-- a required cost. Keep the native view if two lines cannot show it.
local function reserve(free, size)
    if free.line == 3 and size > free[3] then free.line = 2 end
    local at = free.line
    assert(size <= free[at])
    local x = left+free[at]-size
    free[at] = free[at]-size-gap
    return x, at
end

local function coins(label, text, free)
    label:SetText(text)
    label:SetShown(text ~= "")
    if text ~= "" then
        local size = measure(text)
        local x, at = reserve(free, size)
        seat(label, x, at, size)
    end
end

local function prices(cell, item, free)
    local money, gold = "", ""
    if item.price > 0 or not item.extended then
        money = S.expect(GetMoneyString(item.price, true), "string")
        -- Split a long amount after the gold instead of clipping it.
        local change = item.price % 10000
        if change > 0 and change < item.price and measure(money) > room then
            money = S.expect(GetMoneyString(change, true), "string")
            gold = S.expect(GetMoneyString(item.price-change, true), "string")
        end
    end
    coins(cell.money, money, free)
    coins(cell.gold, gold, free)
    for i = MAX_ITEM_COST, 1, -1 do
        local part, cost = cell.parts[i], item.costs[i]
        part.slot = cost and cost.slot
        W.SetIcon(part.icon, cost and cost.texture)
        if cost then
            local text = tostring(cost.amount)
            local size = measure(text)
            local x, at = reserve(free, size+16)
            part.amount:SetText(text)
            seat(part.amount, 0, 1, size)
            part:SetPoint("TOPLEFT", x, -(at-1)*line)
            part:SetSize(size+16, line)
        end
        part:SetShown(cost ~= nil)
    end
end

-- Use the space left of the price, then the line above. Long text may shrink
-- to the smallest font. As a last resort, shorten the name to fit it beside.
local function note(label, text, free)
    label:SetShown(text ~= "")
    if text == "" then label:SetText(text) return end
    local size = measure(text)
    local least = math.ceil(size*12/textHeight)
    local wide = free[2] > free[3] and 2 or 3
    local at = size <= free[3] and 3 or least <= free[wide] and wide or 1
    assert(least <= free[at])
    local space = math.min(size, free[at])
    W.SetFittedText(label, text, space)
    seat(label, at == 1 and left+room-space or left, at, space)
    free[at] = 0
    if at == 1 then free.name = room-space-gap end
end

local function supply(cell, item, free)
    local count = item.available or item.stock
    local stock = count == 0 and L.soldOut or count > 0 and L.inStock:format(count) or ""
    local bundle = item.count > 1 and "×" .. item.count or ""
    if stock ~= "" and bundle ~= "" then
        local both = bundle .. " · " .. stock
        if measure(both) <= math.max(free[2], free[3]) then stock, bundle = both, "" end
    end
    note(cell.stock, stock, free)
    note(cell.quantity, bundle, free)
end

-- The price comes first, then the bundle count and stock. The name gets two
-- lines when the middle one stays empty.
local function write(cell, item)
    local free = { room-24-gap, room, room, line = 3, name = room }
    prices(cell, item, free)
    supply(cell, item, free)
    local color = item.link and (item.link:match("^(|c%x%x%x%x%x%x%x%x)") or item.link:match("^(|cn%w+:)"))
    local wrap = free[2] == room
    cell.label:SetWordWrap(wrap)
    cell.label:SetNonSpaceWrap(wrap)
    cell.title = color and color .. item.name .. "|r" or item.name
    seat(cell.label, left, 1, free.name, wrap and 2 or 1)
end

-- A known item gets a green cell and a check in place of the warning. Its
-- name turns white, since rare and epic colors are hard to read on green.
local function mark(cell, known)
    cell.check:SetShown(known)
    cell.warn:SetShown(cell.warning and not known)
    cell.label:SetText(known and cell.name or cell.title)
    local variant = known and "known" or "secondary"
    if cell.variant ~= variant then cell:SetVariant(variant) end
end

-- Show at a glance whether this character can buy or use the offer.
local function status(cell, item)
    local heirloom = item.id and read(C_Heirloom.IsItemHeirloom(item.id))
    local known = heirloom and read(C_Heirloom.PlayerHasHeirloom(item.id))
    local unavailable = known or (item.available or item.stock) == 0
    W.SetIcon(cell.icon, item.texture)
    cell.icon:SetDesaturated(not not unavailable)
    cell.quest:SetShown(item.quest)
    cell.warning = unavailable or not item.purchasable or (not item.usable and not heirloom)
        or read(CanAffordMerchantItem(item.index)) == false
    mark(cell, B.Known.has(item))
end

local function paint(cell, item)
    if cell.offer and not S.same(cell.offer, item) then
        S.retire(cell)
        leave(cell)
        for _, part in ipairs(cell.parts) do leave(part) end
        cell.offer = nil
    end
    if not item then cell:Hide() return end
    cell.offer = cell.offer or item
    -- Match the fields consumed by Blizzard's click, split and popup helpers.
    if read(cell:GetID()) ~= item.index then cell:SetID(item.index) end
    assert(read(cell:GetID()) == item.index)
    cell.hasItem, cell.name, cell.link, cell.texture = true, item.name, item.link, item.texture
    cell.count, cell.extendedCost = item.count, item.extended or nil
    cell.showNonrefundablePrompt = not item.refundable
    cell.price = (not item.extended or item.price > 0) and item.price or nil
    write(cell, item)
    status(cell, item)
    cell:Show()
    if read(cell:IsMouseMotionFocus()) then describe(cell) end
    for _, part in ipairs(cell.parts) do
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
    ruler = W.Label(f, 0, 0, 1, 1, W.font.small)
    ruler:Hide()
    f.list = CreateFrame("Frame", nil, f)
    f.list:SetPoint("TOPLEFT", 0, -36)
    f.list:SetSize(320, 268)
    f.empty = W.Label(f.list, 12, 86, 296, 96, nil, W.muted, "CENTER")
    f.cells = {}
    for i = 1, columns*rows do f.cells[i] = makeCell(f.list, guard) end
    local function draw()
        local first = S.expect(f.scroll:GetValue(), "number")*columns
        for i, cell in ipairs(f.cells) do paint(cell, i <= f.capacity and f.matches[first+i] or nil) end
    end
    f.scroll = W.Scrollbar(f.list, rows, 44, guard(function()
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
        arrange(self)
        self.configuring = true
        self.scroll:Configure(math.ceil(#self.matches/columns), reset and 0 or read(self.scroll:GetValue()) or 0)
        self.configuring = nil
        draw()
    end
    -- Offers, prices and pending clicks stay as they are.
    function f:Mark()
        for _, cell in ipairs(self.cells) do
            if cell.offer then mark(cell, B.Known.has(cell.offer)) end
        end
    end
    f.search = W.Search(f, 0, 0, 320, guard(function()
        if f:IsVisible() then B.Shop.refresh(true) end
    end), L.vendorSearch, 32)
    f.search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    return f
end
