local _, B = ...
local E = EkoSystem
local W, L = E.Widgets, B.L
local Browser = {}
B.BankBrowser = Browser
local panel

-- Forever fills 88-slot pages across equipped bank bags. Retail keeps each
-- character tab separate. Split oversized or legacy data into bounded grids.
local function pages(saved, forever)
    local result = {}
    if not saved then return result end
    local offset, index = 0, 1
    local limit = forever and 88 or 160
    for _, section in ipairs(saved.sections or { { last = saved.capacity or #saved.items } }) do
        while offset < section.last do
            local size = math.min(limit, section.last-offset)
            local page = { size = size, name = section.name }
            result[#result+1] = page
            while index <= #saved.items do
                local item = saved.items[index]
                local position = saved.capacity and item.position or index
                if position > offset + size then break end
                page[position-offset] = item
                index = index + 1
            end
            offset = offset + size
        end
    end
    return result
end

local function clearSlots(f, used)
    for i = used+1, #f.slots do
        f.slots[i]:SetItem(nil)
        f.slots[i]:Hide()
    end
    f.summary:Hide()
end

local function draw(f)
    local page = f.pages[f.index]
    local size = page and page.size or 0
    local multiple = #f.pages > 1
    f.prev:SetShown(multiple)
    f.next:SetShown(multiple)
    f.prev:SetState(false, f.index > 1)
    f.next:SetState(false, f.index < #f.pages)
    f.page:SetText(multiple and f.index .. " / " .. #f.pages or "")
    f.tab.label:SetText(page and page.name or "")
    f.tab:SetShown(page ~= nil and page.name ~= nil)
    if GameTooltip and GameTooltip:IsShown() and GameTooltip:IsOwned(f.tab) then
        W.ShowTooltip(f.tab, f.tab.label:GetText())
    end

    local grid = B.BankLayout
    local settings = grid.settings()
    local compact = settings.empty == "none" or settings.empty == "summary"
    local used, free = 0, 0
    for i = 1, size do
        local item = page[settings.reverse and size-i+1 or i]
        if compact and not item then
            free = free+1
        else
            used = used+1
            local tile = f.slots[used] or W.ReadOnlySlot(f)
            f.slots[used] = tile
            tile:SetItem(item, item and L.bankQuantity:format(item.count))
        end
    end
    clearSlots(f, used)
    local summary = free > 0 and settings.empty == "summary"
    local count = used + (summary and 1 or 0)
    local bounds = B.BankWindow.savedBounds(f.forever)
    local scale, position, layout = grid.geometry(f, math.max(1, count), settings, bounds)
    local width = layout.width
    f.gridHeight = f.saved and layout.height-layout.bottom or 108
    f.gridWidth = width
    f.close:SetPoint("TOPLEFT", width-48, -6)
    local inline = f.tab:IsShown() and not layout.stacked
    f.title:SetSize(width-144-(inline and 310 or 0), 32)
    f.tab:ClearAllPoints()
    if layout.stacked then
        f.tab:SetPoint("TOP", 0, -82)
    else
        f.tab:SetPoint("TOP", f, "TOPRIGHT", -244, -6)
    end
    f.search:SetFieldWidth(width-32)
    f.empty:SetSize(width-32, 48)
    f.divider:SetSize(width-32, 1)
    if f.money then f.money:SetSize(width-200, 32) end
    for i = 1, used do
        local tile = f.slots[i]
        tile:SetScale(scale)
        tile.count:SetScale(1/scale)
        tile:SetPoint(unpack(position(i, scale)))
        tile:Show()
    end
    if summary then
        f.summary:SetSize(37*scale, 37*scale)
        f.summary:SetPoint(unpack(position(count, 1)))
        f.summary:SetCount(free, L.openSlots:format(free))
        f.summary:Show()
    end
end

-- Replace the purchase controls with a persistent read-only notice. Give
-- translated search results another line if the timestamp needs the room.
local function footer(f)
    local width = f.gridWidth
    local room = width-88
    local stamp = math.ceil(f.stamp:GetUnboundedStringWidth())+2
    local split = stamp+12+f.number:GetUnboundedStringWidth() > room
    f.warning:SetSize(room, 0)
    local warning = math.max(48, math.ceil(f.warning:GetStringHeight())+4)
    f.warning:SetSize(room, warning)
    f.stamp:SetPoint("TOPLEFT", 46, -warning)
    f.stamp:SetSize(split and room or stamp, 24)
    local y = warning+(split and 24 or 0)
    local w = split and room or room-stamp-12
    f.number:SetPoint("TOPLEFT", split and 46 or stamp+58, -y)
    f.number:SetSize(w, 0)
    local line = math.max(24, math.ceil(f.number:GetStringHeight())+2)
    f.number:SetSize(w, line)
    local height = y+line
    local controls = f.money ~= nil or #f.pages > 1
    local bottom = controls and 42 or 12
    f.divider:SetShown(controls and f.saved ~= nil)
    f.notice:SetPoint("BOTTOMLEFT", 16, bottom)
    f.notice:SetSize(width-32, height)
    f.edge:SetSize(3, height)
    f:SetSize(width, f.gridHeight+height+6+bottom)
end

-- A query can find a stack on a different page. Keep positions fixed and
-- allow manual paging even through pages with no matches.
local function filter(query, redraw)
    local f = panel
    if not f or not f:IsVisible() then return end
    local matches, count, first, current = {}, 0
    for n, page in ipairs(f.pages) do
        for i = 1, page.size do
            local item = page[i]
            if item and (query == "" or E.Matches(item.name, query)) then
                matches[item] = true
                count = count+1
                first = first or n
                if n == f.index then current = true end
            end
        end
    end
    if not redraw and query ~= "" and first and not current then
        f.index, redraw = first, true
    end
    if redraw then draw(f) end
    for _, tile in ipairs(f.slots) do
        tile.searchOverlay:SetShown(tile.item ~= nil and not matches[tile.item])
    end
    local total = f.saved and #f.saved.items or 0
    f.number:SetText(total == 0 and "" or count == 0 and L.bankNoMatch or L.bankStacks:format(count, total))
    footer(f)
end

local function step(delta)
    panel.index = panel.index + delta
    filter(panel.search:GetText(), true)
end

function Browser.refresh()
    local f = panel
    if not f or not f:IsVisible() then return end
    local saved = B.BankHistory.saved()
    f.saved = saved
    f.pages = pages(saved, f.forever)
    f.index = math.max(1, math.min(f.index, #f.pages))
    f.stamp:SetText(saved and L.bankSaved:format(E.Diagnostics.Time(saved.time)) or "")
    if f.money then
        local copper = saved and saved.copper
        f.money:SetText(copper and GetMoneyString and GetMoneyString(copper, true) or "")
    end
    local searchable = saved and #saved.items > 0
    if not searchable then
        f.search:ClearFocus()
        if f.search:GetText() ~= "" then f.search:SetText("") end
    end
    f.search:SetShown(searchable == true)
    f.empty:SetShown(not searchable)
    f.empty:SetText(saved and L.bankEmpty or L.bankFirst)
    filter(f.search:GetText(), true)
end

local function build()
    local forever = E.context.client == "Forever"
    local width = B.BankWindow.savedBounds(forever).minWidth
    local f = W.Panel("EkoBagsBankBrowser", width, 460, BANK or L.bankTitle)
    f.forever, f.index, f.slots = forever, 1, {}
    W.SetGlyph(f.icon, "bank")
    f.icon:SetSize(24, 24)
    f.icon:SetPoint("TOPLEFT", 16, -10)
    f.title:SetPoint("TOPLEFT", 50, -6)
    f.title:SetWordWrap(false)
    f.settings = B.BankStyle.settings(f)
    f.tab = CreateFrame("Frame", nil, f)
    f.tab:SetSize(300, 32)
    f.tab.label = W.Label(f.tab, 0, 0, 300, 32, nil, W.accent, "CENTER")
    f.tab.label:SetWordWrap(false)
    f.tab:EnableMouse(true)
    f.tab:SetScript("OnEnter", function(tab) W.ShowTooltip(tab, tab.label:GetText()) end)
    f.tab:SetScript("OnLeave", W.HideTooltip)
    f.tab:SetScript("OnHide", W.HideTooltip)

    f.search = W.Search(f, 16, 46, width-32, filter, L.bankSearch, 32)
    f.empty = W.Label(f, 16, 38, width-32, 48, nil, W.muted, "CENTER")
    local notice = W.GroupRow(f, 16, 0, width-32, 72)
    notice:ClearAllPoints()
    f.notice = notice
    f.edge = W.Block(notice, 0, 0, 3, 72, W.warning)
    W.Glyph(notice, 12, 12, 24, "warning", W.warning)
    f.warning = W.Label(notice, 46, 0, width-88, 48, W.font.body, W.warning)
    f.warning:SetText(L.bankReadOnly)
    f.stamp = W.Label(notice, 46, 48, width-88, 24, W.font.small, W.muted)
    f.number = W.Label(notice, 0, 0, 1, 24, W.font.small, W.muted, "RIGHT")
    W.OnFontChanged(f.stamp, function()
        if f:IsVisible() and f.gridWidth then footer(f) end
    end)
    f.summary = W.CountSlot(f)
    f.prev = W.Action(f, 0, 0, 32, 32, "prev", nil, function() step(-1) end, "ghost")
    f.page = W.Label(f, 0, 0, 88, 32, nil, W.white, "CENTER")
    f.next = W.Action(f, 0, 0, 32, 32, "next", nil, function() step(1) end, "ghost")
    local function place(region, x, y)
        region:ClearAllPoints()
        region:SetPoint("BOTTOMLEFT", x, y)
    end
    f.divider = W.Separator(f, 0, 0, width-32)
    place(f.divider, 16, 35)
    place(f.prev, 16, 2)
    place(f.page, 48, 2)
    place(f.next, 136, 2)
    if not forever then
        f.money = W.Label(f, 0, 0, width-200, 32, nil, W.white, "RIGHT")
        place(f.money, 184, 2)
    end
    f:HookScript("OnEvent", function() filter(f.search:GetText(), true) end)
    f.onClose = function()
        f.search:ClearFocus()
        f.search:SetText("")
        f.saved, f.pages, f.index = nil, nil, 1
        clearSlots(f, 0)
    end
    return f
end

function Browser.toggle(button)
    W.HideTooltip(button)
    if panel and panel:IsShown() then return Browser.close() end
    if not B.active or B.failed or InCombatLockdown() or E.InventoryCursor() ~= nil then return end
    panel = panel or build()
    panel:Show()
    Browser.refresh()
end

function Browser.close()
    if panel then panel:Hide() end
end

function Browser.pause(paused)
    if paused then Browser.close() end
    if B.View.panel then B.View.panel.bank:SetState(false, not paused) end
end
