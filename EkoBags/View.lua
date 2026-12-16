local _, B = ...
local E = EkoSystem
local W, L, I = E.Widgets, B.L, B.Inventory
local V = {}
B.View = V
local C = C_Container
local inventory = Constants and Constants.InventoryConstants
local regular = inventory and inventory.NumBagSlots or NUM_BAG_SLOTS or 4
local last = regular + (inventory and inventory.NumReagentBagSlots or 0)
local reagent = last > regular and last
local host, companion, cover, observer
local original, pending, opening, joining, dragging
local function gamepad()
    return InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled()
end

-- IDs are stable even if an equipped bag is removed or replaced. Never save a slot address as an item.
V.defaultOrder = ""
for id = 0, last do V.defaultOrder = V.defaultOrder .. id end

local function bagName(id)
    if id > regular then return L.reagents end
    if id == 0 then return L.backpack end
    return C and C.GetBagName and C.GetBagName(id) or L.bag:format(id)
end

function V.sequence(value)
    local result, seen = {}, {}
    for digit in ((type(value) == "string" and value or "") .. V.defaultOrder):gmatch("%d") do
        local id = tonumber(digit)
        if id <= last and not seen[id] then
            result[#result+1] = { key = digit, name = bagName(id), id = id }
            seen[id] = true
        end
    end
    return result
end

function V.available()
    local manager = ContainerFrameSettingsManager
    local container = ContainerFrameCombinedBags
    return container and container.CalculateExtraHeight and container.EnumerateValidItems and container.UpdateItemLayout and container.UpdateFrameSize
        and manager and manager.IsUsingCombinedBags and manager.OnCombinedBagSettingChanged
        and C and C.GetContainerNumFreeSlots and C.GetContainerNumSlots and C.GetContainerItemInfo
        and C_CVar and C_CVar.GetCVarBool and not gamepad()
end

local function indexButtons(frame, bags)
    for _, button in frame:EnumerateValidItems() do
        local id, slot = button:GetBagID(), button:GetID()
        if id >= 0 and id <= last then
            local bag = bags[id]
            if not bag then
                bag = { size = C.GetContainerNumSlots(id), locked = {} }
                bags[id] = bag
            end
            if slot > bag.size then
                bag.locked[#bag.locked+1] = button
            else
                bag[slot] = button
            end
        end
    end
end

-- Separate the visual order from the original button IDs, secure click handlers and native sort.
local function collect(settings)
    local bags, groups = {}, {}
    indexButtons(host, bags)
    if companion and companion:IsShown() and companion:GetBagID() == reagent then
        indexButtons(companion, bags)
    end
    dragging = GetCursorInfo() == "item"
    local showEmpty = settings.empty == "slots" or dragging
    local total, free = 0, 0
    local main, reagents
    for _, entry in ipairs(V.sequence(settings.order)) do
        local id = entry.id
        local bag = bags[id]
        if bag then
            local group
            if settings.mode == "separate" then
                group = { title = entry.name }
                groups[#groups+1] = group
            elseif settings.mode == "regular" and id > regular then
                reagents = reagents or { title = L.reagents }
                group = reagents
            else
                if not main then
                    main = {}
                    groups[#groups+1] = main
                end
                group = main
            end
            for n = 1, bag.size do
                local slot = settings.reverse and bag.size - n + 1 or n
                local button = bag[slot]
                if button then
                    local empty = not C.GetContainerItemInfo(id, slot)
                    total = total + 1
                    if empty then free = free + 1 end
                    local visible = showEmpty or not empty
                    button:SetShown(visible)
                    if visible then group[#group+1] = button end
                end
            end
            for _, button in ipairs(bag.locked) do
                button:SetShown(not settings.hideUpgrade)
                if not settings.hideUpgrade then group[#group+1] = button end
            end
        end
    end
    if reagents then groups[#groups+1] = reagents end
    return groups, total, free
end

local function conceal(frame, part)
    local child = frame and frame[part]
    if child then
        if original.hidden[child] == nil then original.hidden[child] = child:IsShown() end
        child:Hide()
    end
end

local function skin(frame, extra)
    for _, key in ipairs({ "NineSlice", "PortraitContainer", "Bg", "TitleContainer", "CloseButton" }) do
        conceal(frame, key)
    end
    if extra then
        conceal(frame, "FilterIcon")
        conceal(frame, "PortraitButton")
        if original.mouse == nil then original.mouse = frame:IsMouseEnabled() end
        frame:EnableMouse(false)
        frame:SetSize(1, 1)
    else
        conceal(frame.MoneyFrame, "Border")
        -- Blizzard refreshes the sort button on every bag update. Keep its saved state intact.
        local sort = BagItemAutoSortButton
        if sort and sort:GetParent() == host then
            if not original.sort then original.sort = { alpha = sort:GetAlpha(), mouse = sort:IsMouseEnabled() } end
            sort:SetAlpha(0)
            sort:EnableMouse(false)
        end
    end
end

local function restore()
    if not original then return end
    cover:Hide()
    cover.backdrop:Hide()
    for frame, shown in pairs(original.hidden) do frame:SetShown(shown) end
    if original.sort then
        BagItemAutoSortButton:SetAlpha(original.sort.alpha)
        BagItemAutoSortButton:EnableMouse(original.sort.mouse)
    end
    if companion and original.mouse ~= nil then companion:EnableMouse(original.mouse) end
    local function reset(frame)
        if not frame or not frame:IsShown() then return end
        for _, button in frame:EnumerateValidItems() do button:Show() end
        if frame.UpdateAddSlots then frame:UpdateAddSlots() end
        frame:UpdateFrameSize()
        frame:UpdateItemLayout()
    end
    original = nil
    reset(host)
    reset(companion)
    if UpdateContainerFrameAnchors then UpdateContainerFrameAnchors() end
end

local function manualSort()
    if B.active and not I.sort() then
        W.Message(B.name, I.sortBlocked and E.L.unavailable or L.busy)
        cover.sort:SetState(false, C.SortBags ~= nil and not I.sortBlocked)
    end
end

local function makeCover()
    local f = CreateFrame("Frame", nil, host)
    f:Hide()
    f:SetAllPoints()
    f:SetFrameLevel(host:GetFrameLevel()+1)
    f.backdrop = W.Fill(host, W.ink)
    f.backdrop:Hide()
    f.rule = W.Block(f, 0, 0, 1, 2, W.accent)
    f.icon = W.Icon(f, 12, 6, 28, B.icon)
    W.Label(f, 48, 4, 104, 32, W.font.title):SetText(B.name)
    f.count = W.Label(f, 154, 4, 138, 32, nil, W.muted, "CENTER")
    f.sort = W.Button(f, 0, 4, 100, 30, L.sortNow, manualSort)
    f.sort:ClearAllPoints()
    f.sort:SetPoint("TOPRIGHT", -50, -5)
    f.close = W.Close(f, 0, 0, function() CloseAllBags() end)
    f.close:ClearAllPoints()
    f.close:SetPoint("TOPRIGHT", -10, -4)
    f.summary = W.Label(f, 16, 0, 360, 28, nil, W.accent)
    f.labels = {}
    return f
end

local function draw()
    if not B.active or not host:IsShown() then return end
    if InCombatLockdown() then return end
    if gamepad() then restore() V.unavailable = true return end
    V.unavailable = nil
    if companion and C.GetContainerNumSlots(reagent) > 0 and not companion:IsShown() then
        joining = true
        OpenBag(reagent)
        joining = nil
    end
    original = original or { hidden = {} }
    skin(host)
    if companion and companion:IsShown() and companion:GetBagID() == reagent then skin(companion, true) end
    local settings = B.settings
    local groups, total, free = collect(settings)
    local columns = math.max(10, math.ceil(total/12))
    local width = columns * 42 + 32
    local y, labels = 72, 0
    cover.rule:SetSize(width, 2)
    cover.count:SetText(L.free:format(free, total))
    cover.count:SetShown(settings.count and settings.empty == "slots")
    cover.sort:SetState(false, C.SortBags ~= nil and not I.sortBlocked)
    if host.AddSlotsButton then
        if original.upgrade == nil then original.upgrade = host.AddSlotsButton:IsShown() end
        host.AddSlotsButton:SetShown(original.upgrade and not settings.hideUpgrade)
        host.AddSlotsButton:ClearAllPoints()
        host.AddSlotsButton:SetPoint("TOPRIGHT", host, "TOPRIGHT", -16, -38)
    end
    for _, group in ipairs(groups) do
        if group.title and (#group > 0 or settings.empty == "slots") then
            labels = labels + 1
            local label = cover.labels[labels] or W.Label(cover, 16, 0, 410, 28, nil, W.accent)
            cover.labels[labels] = label
            label:ClearAllPoints()
            label:SetPoint("TOPLEFT", 16, -y)
            label:SetText(group.title)
            label:Show()
            y = y + 30
        end
        for n, button in ipairs(group) do
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", host, "TOPLEFT", 18 + ((n-1)%columns)*42, -y - math.floor((n-1)/columns)*42)
        end
        y = y + math.ceil(#group/columns)*42
    end
    for i = labels+1, #cover.labels do cover.labels[i]:Hide() end
    local summary = settings.empty == "summary" and free > 0 and GetCursorInfo() ~= "item"
    cover.summary:SetShown(summary)
    if summary then
        cover.summary:ClearAllPoints()
        cover.summary:SetPoint("TOPLEFT", 16, -y)
        cover.summary:SetText(L.openSlots:format(free))
        y = y + 28
    end
    local height = y + 12 + host:CalculateExtraHeight()
    if host:GetHeight() ~= height or host:GetWidth() ~= width then
        host:SetSize(width, height)
        if UpdateContainerFrameAnchors then UpdateContainerFrameAnchors() end
    end
    cover.backdrop:Show()
    cover:Show()
end

local function safeDraw()
    local ok, err = pcall(draw)
    if not ok then
        joining = nil
        V.unavailable = true
        V.disable()
        E.Redraw()
        geterrorhandler()(err)
    end
end

local function schedule()
    if not B.active or pending or not host:IsShown() then return end
    local token = {}
    pending = token
    C_Timer.After(0, function()
        if pending ~= token then return end
        pending = nil
        safeDraw()
    end)
end

local function opened()
    if not B.active then return end
    schedule()
    if not B.settings.sort or InCombatLockdown() or gamepad() then return end
    local token = {}
    opening = token
    C_Timer.After(0, function()
        if opening == token and B.active and B.settings.sort and host:IsVisible() then
            I.sort()
            if I.sortBlocked then cover.sort:SetState(false, false) end
        end
    end)
end

local function closed()
    opening, pending = nil, nil
    if not B.active then return end
    local paired = original and original.mouse ~= nil
    if not InCombatLockdown() then restore() end
    -- ToggleAllBags counts open bags while closing them. Let that pass finish first.
    if paired then
        C_Timer.After(0, function()
            if B.active and not host:IsShown() and companion:IsShown() and not InCombatLockdown() then
                CloseBag(reagent)
            end
        end)
    end
end

local function setup()
    host = ContainerFrameCombinedBags
    cover = makeCover()
    observer = CreateFrame("Frame", nil, host)
    observer:Hide()
    observer:SetScript("OnShow", opened)
    observer:SetScript("OnHide", closed)
    observer:SetScript("OnEvent", function(_, event)
        if event == "CURSOR_CHANGED" and dragging == (GetCursorInfo() == "item") then return end
        if event == "PLAYER_REGEN_ENABLED" and not host:IsShown() then restore() return end
        schedule()
    end)
    cover:SetScript("OnSizeChanged", schedule)
    V.panel = cover
    if reagent and OpenBag and CloseBag then
        companion = _G["ContainerFrame" .. (reagent + 1)]
        if companion then
            local watcher = CreateFrame("Frame", nil, companion)
            watcher:Hide()
            watcher:SetScript("OnShow", function()
                if not B.active or joining then return end
                if host:IsShown() then
                    schedule()
                elseif OpenBackpack and companion:GetBagID() == reagent then
                    C_Timer.After(0, function()
                        if B.active and companion:IsShown() and not host:IsShown() and not InCombatLockdown() then
                            OpenBackpack()
                        end
                    end)
                end
            end)
            watcher:SetScript("OnHide", function()
                if not B.active or joining or not host:IsShown() then return end
                C_Timer.After(0, function()
                    if not B.active or not host:IsShown() or InCombatLockdown() then return end
                    if not companion:IsShown() and C.GetContainerNumSlots(reagent) > 0 and CloseBackpack then
                        CloseBackpack()
                    else
                        schedule()
                    end
                end)
            end)
            observer.watcher = watcher
        end
    end
end

function V.enable()
    if not observer then setup() end
    if not B.active then
        for _, event in ipairs({ "BAG_UPDATE_DELAYED", "CURSOR_CHANGED", "PLAYER_REGEN_ENABLED",
            "BAG_CONTAINER_UPDATE", "DISPLAY_SIZE_CHANGED" }) do E.Listen(observer, event) end
        -- Enabling the view over an open bag must never request a sort.
        observer:Show()
        if observer.watcher then observer.watcher:Show() end
        B.active = true
    end
    schedule()
end

function V.disable()
    B.active, pending, opening = false, nil, nil
    if not observer then return end
    observer:UnregisterAllEvents()
    observer:Hide()
    if observer.watcher then observer.watcher:Hide() end
    restore()
end
