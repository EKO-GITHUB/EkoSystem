local addon, B = ...
local E, S = EkoSystem, B.Stock
local check, read = B.Skin.check, S.read
local shop = CreateFrame("Frame")
B.Shop = shop

local enabled, blocked, updating, hooked, view, filter
local hidden = {}

local function closeTo(value, expected)
    return math.abs(S.expect(value, "number") - expected) < 0.5
end

-- The reviewed shop and buyback tabs share the same first ten frames.
-- Hide only the stock controls. Keep the anchors, IDs and scripts intact.
local function native(host)
    local frames = {}
    for i = 1, 10 do
        local name = "MerchantItem" .. i
        local row = check(_G[name], host)
        assert(check(row.ItemButton, row) == read(_G[name.."ItemButton"]))
        assert(closeTo(row:GetWidth(), 153) and closeTo(row:GetHeight(), 44))
        assert(hidden[row] or read(row:IsShown()))
        frames[i] = row
    end
    frames[11] = check(MerchantPrevPageButton, host)
    frames[12] = check(MerchantNextPageButton, host)
    frames[13] = check(MerchantPageText, host)
    return frames
end

local function restore(frame)
    if (frame == MerchantPrevPageButton or frame == MerchantNextPageButton)
        and InputUtil and InputUtil.IsGamepadUIEnabled and read(InputUtil.IsGamepadUIEnabled()) then
        hidden[frame] = nil
        return
    end
    check(frame):Show()
    assert(read(frame:IsShown()))
    hidden[frame] = nil
end

local function release()
    B.Known.release()
    if view then
        view:Hide()
        view.search:ClearFocus()
        view.search:SetText("")
        view.scroll:Configure(0, 0)
        filter = nil
        for _, cell in ipairs(view.cells) do
            if cell.offer and pcall(S.retire, cell) then cell.offer = nil end
        end
        view.matches = nil
    end
    pcall(S.checkPrompt)
    for frame in pairs(hidden) do pcall(restore, frame) end
    if next(hidden) and InCombatLockdown() then E.Listen(shop, "PLAYER_REGEN_ENABLED") end
end

local function compatible()
    local frame = check(MerchantFrame)
    return hooked == frame and not read(InCombatLockdown()) and read(InputUtil.IsGamepadUIEnabled()) == false
        and read(frame:IsVisible()) and read(frame.selectedTab) == 1
        and closeTo(frame:GetWidth(), 336) and closeTo(frame:GetHeight(), 444)
        and read(C_PlayerInteractionManager.IsInteractingWithNpcOfType(Enum.PlayerInteractionType.Merchant)) == true
end

function shop.ready()
    return enabled and not blocked and view and view:IsVisible() and view:GetParent() == MerchantFrame
        and compatible()
end

local function stop()
    blocked = true
    shop:UnregisterAllEvents()
    if not updating then release() end
end

local function guard(fn)
    return E.Diagnostics.Guard(B, "stock", "Input", fn, stop)
end

local function update(reset)
    if B.Skin.unavailable or not compatible() then return false end
    local host = MerchantFrame
    local frames = native(host)
    assert(MERCHANT_ITEMS_PER_PAGE == 10 and MAX_ITEM_COST == 3 and GetCursorInfo and ClearCursor
        and MerchantItemButton_OnClick and MerchantItemButton_OnModifiedClick and MerchantItemButton_OnEnter
        and IsModifiedClick and StaticPopup_Visible and StaticPopup_Hide and GameTooltip.SetMerchantCostItem)
    check(StackSplitFrame)
    local mode = read(GetMerchantFilter())
    local count = S.expect(GetMerchantNumItems(), "number")
    local stock = {}
    for index = 1, count do stock[index] = S.offer(index) end
    S.checkPrompt(stock)
    if not view then
        view = B.StockList(host, guard)
        shop.view = view
    end
    assert(view:GetParent() == host)
    view:Filter(stock, reset or mode ~= filter)
    filter = mode
    for i, frame in ipairs(frames) do
        if read(frame:IsShown()) then
            assert(not blocked)
            hidden[frame] = i > 10 and "pager" or "row"
            frame:Hide()
            assert(not read(frame:IsShown()))
        end
    end
    view:Show()
    B.Known.watch(view)
    return true
end

function shop.refresh(reset)
    if updating or not enabled or blocked then return end
    updating = true
    local ok, active = pcall(update, reset)
    if not ok or not active or blocked then release() end
    updating = nil
end

function shop.scroll(draw)
    if updating or not enabled or blocked then return end
    updating = true
    local ok, ready = pcall(shop.ready)
    if not ok or not ready or not pcall(draw) or blocked then release() end
    updating = nil
end

local function nativeUpdate()
    if not enabled or blocked then return end
    -- These controls have just been updated for the active tab and stock.
    -- The prior page visibility no longer applies, especially on Buyback.
    for frame, pager in pairs(hidden) do
        if pager == "pager" then hidden[frame] = nil end
    end
    shop.refresh()
end

local function confirm(button)
    if enabled and not blocked and view then
        for _, cell in ipairs(view.cells) do
            if cell == button and cell.offer then S.trackPrompt(cell) end
        end
    end
end

local function hooks()
    local host = check(MerchantFrame)
    assert(MerchantFrame_UpdateMerchantInfo and MerchantFrame_UpdateBuybackInfo
        and MerchantFrame_ConfirmExtendedItemCost and MerchantFrame_ConfirmHighCostItem)
    hooksecurefunc("MerchantFrame_UpdateMerchantInfo", nativeUpdate)
    hooksecurefunc("MerchantFrame_UpdateBuybackInfo", nativeUpdate)
    hooksecurefunc("MerchantFrame_ConfirmExtendedItemCost", guard(confirm))
    hooksecurefunc("MerchantFrame_ConfirmHighCostItem", guard(confirm))
    hooksecurefunc(E.Widgets, "RefreshFonts", function() if view and view:IsVisible() then shop.refresh() end end)
    host:HookScript("OnHide", function() if enabled then release() end end)
    host:HookScript("OnSizeChanged", function() if enabled then shop.refresh() end end)
    hooked = host
end

shop:SetScript("OnEvent", guard(function(_, event, source, action)
    if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        if issecretvalue and (issecretvalue(source) or issecretvalue(action)) then
            if updating or (view and view:IsVisible()) then stop() end
        elseif source == addon and type(action) == "string" and (updating
            or action:find("BuyMerchantItem", 1, true) or action:find("PickupMerchantItem", 1, true)) then
            stop()
        end
    elseif event == "CURSOR_CHANGED" then
        S.cursorChanged()
    elseif event == "MERCHANT_CLOSED" or event == "PLAYER_REGEN_DISABLED" then
        release()
    elseif not enabled or blocked then
        shop:UnregisterAllEvents()
        release()
    elseif event == "MERCHANT_SHOW" or event == "PLAYER_REGEN_ENABLED" then
        shop.Apply(true)
    elseif event == "ITEM_DATA_LOAD_RESULT" and view and view:IsVisible() then
        return
    elseif (view and view:IsVisible()) or B.Inventory.merchantShown() then
        shop.refresh()
    end
end))

function shop.Apply(wanted)
    if enabled ~= wanted then
        enabled = wanted
        shop:UnregisterAllEvents()
        if enabled and not blocked then
            for _, event in ipairs({ "MERCHANT_SHOW", "MERCHANT_CLOSED", "MERCHANT_UPDATE",
                "MERCHANT_FILTER_ITEM_UPDATE", "ITEM_DATA_LOAD_RESULT", "PLAYER_MONEY", "CURSOR_CHANGED",
                "INPUT_DEVICE_INTERFACE_TRANSITION", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
                "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do E.Listen(shop, event) end
        end
    end
    if not wanted or blocked then return release() end
    if not hooked and not InCombatLockdown() then pcall(hooks) end
    if hooked then shop.refresh() end
end
