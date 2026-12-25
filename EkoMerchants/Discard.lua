local addon, B = ...
local E, W, L = EkoSystem, EkoSystem.Widgets, B.L
local C, I, bags = C_Container, B.Inventory, B.BagItems
local D = CreateFrame("Frame")
B.Discard = D
local button, dialog, pending, pressed, checking, requesting, blocked

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

local function integer(value, minimum)
    return not secret(value) and type(value) == "number" and value >= minimum and value % 1 == 0
end

local function known(value, expected)
    return not secret(value) and value == expected
end

local function available()
    return not blocked and I.canReview() and C.GetContainerNumFreeSlots and C.GetContainerItemID
        and C.IsBattlePayItem and ItemLocation and ItemLocation.CreateEmpty and C_Item.DoesItemExist
        and C_Item.GetItemGUID and C_Item.CanBeRefunded and C_Item.DeleteItem
        and C_Cursor and C_Cursor.GetCursorItem and GetCursorInfo and IsMouseButtonDown
        and StaticPopup_IsAnyDialogShown and GetMoneyString and hooksecurefunc
        and C_PlayerInteractionManager and C_PlayerInteractionManager.IsInteractingWithNpcOfType
        and Enum.PlayerInteractionType and Enum.PlayerInteractionType.Merchant
end

-- Check capacity independently of the sale flags. Family zero is the native
-- general-purpose test. Never include the reagent slot in the index range.
local function fullBags()
    local last = Constants and Constants.InventoryConstants and Constants.InventoryConstants.NumBagSlots
    if not integer(last, 1) then return end
    local sizes = {}
    for bag = 0, last do
        local size = C.GetContainerNumSlots(bag)
        if not integer(size, 0) or (bag == 0 and size == 0) then return end
        if size > 0 then
            local free, family = C.GetContainerNumFreeSlots(bag)
            if not integer(family, 0) or (bag == 0 and family ~= 0) then return end
            if family == 0 then
                if not known(free, 0) then return end
                sizes[bag] = size
            end
        end
    end
    return sizes, last
end

-- A partial result could select a more expensive item. Distinguish stacks
-- known to be ineligible from a missing price or uncertain identity.
local function candidate(location, bag, slot, excluded)
    local id = C.GetContainerItemID(bag, slot)
    if not integer(id, 1) then return nil, true end
    if excluded then return end
    local item = bags.ReadSlot(bag, slot)
    if not item or item.itemID ~= id or not integer(item.quality, 0) then return nil, true end
    local row, incomplete = I.graySlot(bag, slot, item)
    if not row then return nil, incomplete end
    location:SetBagAndSlot(bag, slot)
    if not known(C_Item.DoesItemExist(location), true) then return nil, true end
    local refund, store = C_Item.CanBeRefunded(location), C.IsBattlePayItem(bag, slot)
    if secret(refund) or secret(store) or type(refund) ~= "boolean" or type(store) ~= "boolean" then return nil, true end
    if refund or store then return end
    local guid = C_Item.GetItemGUID(location)
    if secret(guid) or type(guid) ~= "string" or guid == "" then return nil, true end
    row.guid = guid
    return row
end

local function cheapest()
    local sizes, last = fullBags()
    if not sizes then return end
    local location = ItemLocation:CreateEmpty()
    local best
    for bag = 0, last do
        if sizes[bag] then
            local excluded = I.excluded(bag)
            if excluded == nil then return end
            for slot = 1, sizes[bag] do
                local row, incomplete = candidate(location, bag, slot, excluded)
                if incomplete then return end
                -- Ascending physical bag and slot order breaks price ties.
                if row and (not best or row.value < best.value) then best = row end
            end
        end
    end
    return best
end

function D.cancel()
    pending, pressed = nil, nil
    if dialog then dialog:Hide() end
end

function D.hide()
    D.cancel()
    if button then button:Hide() end
end

local function ready()
    if secret(StackSplitFrame) or (StackSplitFrame and
        (not bags.Accessible(StackSplitFrame) or not known(StackSplitFrame:IsShown(), false))) then return end
    if InRepairMode then
        local repair = InRepairMode()
        if secret(repair) or repair then return end
    end
    return D.active and available() and B.settings and not B.failed and not B.Merchant.selling
        and E.context and E.Profiles.supported(EkoBagsDB) and bags.Visible(button)
        and known(button:IsEnabled(), true) and not E.InventoryBusy()
        and known(C_Cursor.GetCursorItem(), nil) and known(StaticPopup_IsAnyDialogShown(), false)
        and I.merchantShown() == false
        and known(C_PlayerInteractionManager.IsInteractingWithNpcOfType(Enum.PlayerInteractionType.Merchant), false)
end

local function sameItem(row, old)
    return row and row.bag == old.bag and row.slot == old.slot and row.guid == old.guid
        and row.id == old.id and row.link == old.link and row.name == old.name
        and row.count == old.count and row.value == old.value
        and row.revision == old.revision and row.rule == old.rule
end

local function readable(label, text)
    return bags.Visible(label) and known(label:GetText(), text) and known(label:IsTruncated(), false)
end

local function matches(old)
    if not ready() then return false end
    B.BagDrops.Refresh()
    if not pending or not sameItem(cheapest(), old) or not readable(dialog.itemName, old.displayName)
        or not readable(dialog.price, old.price) or not readable(dialog.warning, old.warning)
        or not readable(dialog.confirm.label, old.confirm)
        or not bags.Visible(dialog.confirm) or not known(dialog.confirm:IsEnabled(), true)
        or not known(dialog.confirm:IsMouseMotionFocus(), true)
        or not known(IsMouseButtonDown("LeftButton"), false) then return false end
    -- Check the winning slot last. A later slot read can invalidate it.
    local sizes = fullBags()
    return sizes and sizes[old.bag] and I.excluded(old.bag) == false
        and sameItem(candidate(ItemLocation:CreateEmpty(), old.bag, old.slot), old)
        and ready() and old.db == EkoBagsDB and pending == old
end

local function stop()
    blocked = true
    D.apply(false)
    B.BagDrops.Apply(B.settings ~= nil)
    W.Message(B.name, L.discardBlocked)
end

-- Only a left press and release on this exact preview can submit a request.
-- Consume it before entering Blizzard code, even if the request returns silently.
local function confirm(self, key, down)
    local old = pressed
    pressed = nil
    if not old or old ~= pending or checking or requesting or self ~= dialog.confirm
        or not known(key, "LeftButton") or secret(down) or down then return end
    checking = true
    local ok, same = E.Diagnostics.Call(addon, "discard", "Check", matches, old)
    checking = nil
    if not ok or not same then
        D.cancel()
        W.Message(B.name, L.discardChanged)
        return
    end
    pending, requesting = nil, true
    ok = E.Diagnostics.Call(addon, "discard", "DeleteItem", C_Item.DeleteItem, old.guid)
    requesting = nil
    D.cancel()
    if not ok and not blocked then stop() end
end

local function canPress(self)
    return ready() and known(IsMouseButtonDown("LeftButton"), true) and known(self:IsMouseMotionFocus(), true)
end

local function createDialog()
    dialog = W.Panel("EkoMerchantsDiscard", 536, 276, L.discard, B.icon)
    dialog.onClose = function() pending, pressed = nil, nil end
    dialog.itemName = W.Label(dialog, 16, 54, 504, 64, W.font.body, W.white, "CENTER")
    dialog.itemName:SetWordWrap(true)
    dialog.price = W.Label(dialog, 16, 118, 504, 32, W.font.body, W.muted, "CENTER")
    dialog.warning = W.Label(dialog, 16, 154, 504, 60, W.font.body, W.warning, "CENTER")
    dialog.warning:SetWordWrap(true)
    dialog.cancel = W.Button(dialog, 16, 224, 248, 36, E.L.back, D.cancel)
    dialog.confirm = W.Action(dialog, 272, 224, 248, 36, "warning", L.discardConfirm, confirm, "destructive")
    dialog.confirm:RegisterForClicks("LeftButtonUp")
    dialog.confirm:HookScript("OnMouseDown", function(self, key)
        pressed = nil
        if not pending or not known(key, "LeftButton") then return end
        local ok, allowed = E.Diagnostics.Call(addon, "discard", "OnMouseDown", canPress, self)
        if ok and allowed then pressed = pending else D.cancel() end
    end)
    dialog.confirm:HookScript("OnLeave", function() pressed = nil end)
end

local function preview()
    if not ready() then return end
    B.BagDrops.Refresh()
    if not ready() then return end
    local row = cheapest()
    if not row then return W.Message(B.name, L.discardNone) end
    local money = GetMoneyString(row.value, true)
    if secret(money) or type(money) ~= "string" or money == "" or not ready() then return end
    if not dialog then createDialog() end
    local stack = row.count > 1
    row.db, row.price = EkoBagsDB, L.discardValue:format(money)
    row.displayName = stack and (row.count .. " × " .. row.name) or row.name
    row.warning = stack and L.discardStackWarning or L.discardWarning
    row.confirm = stack and L.discardStack or L.discardConfirm
    W.SetIcon(dialog.icon, row.icon or B.icon)
    W.SetFittedText(dialog.title, stack and L.discardStack or L.discard)
    dialog.itemName:SetText(row.displayName)
    dialog.price:SetText(row.price)
    dialog.warning:SetText(row.warning)
    W.SetFittedText(dialog.confirm.label, row.confirm)
    pending = row
    dialog:Show()
end

local function open()
    if checking or requesting or pending then return end
    checking = true
    local ok = E.Diagnostics.Call(addon, "discard", "Preview", preview)
    checking = nil
    if not ok then D.cancel() end
end

local function regularBagOpen(frames)
    local sizes = fullBags()
    if not sizes then return false end
    for _, rect in pairs(frames) do
        if rect.top and sizes[rect.bag] then return true end
    end
    return false
end

function D.place(x, y, size, frames)
    if not D.active or not x or not available() or not regularBagOpen(frames) then return D.hide() end
    if not button then
        button = W.BagAction(UIParent, 0, size, "warning", L.discard, L.discardHint, open, W.warning)
        button:SetFrameStrata("MEDIUM")
        button:HookScript("OnHide", D.cancel)
        D.button = button
    end
    button:ClearAllPoints()
    button:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
    button:Show()
end

D:SetScript("OnEvent", function(_, event, owner, action)
    if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        if secret(owner) or secret(action) then
            if requesting then stop() end
        elseif owner == addon and (requesting or (type(action) == "string" and action:find("DeleteItem", 1, true))) then
            stop()
        end
        return
    end
    if pending then D.cancel() end
    if event == "BAG_UPDATE" or event == "BAG_UPDATE_DELAYED" then B.BagDrops.Refresh() end
end)

function D.apply(enabled)
    D.cancel()
    if not enabled or not available() then
        D.active = false
        D:UnregisterAllEvents()
        D.hide()
        return
    end
    if D.active then return end
    for _, event in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "BAG_UPDATE", "BAG_UPDATE_DELAYED",
        "BAG_CLOSED", "BAG_SLOT_FLAGS_UPDATED", "ITEM_LOCK_CHANGED", "CURSOR_CHANGED", "DELETE_ITEM_CONFIRM",
        "MERCHANT_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_LEAVING_WORLD" }) do
        if not E.Listen(D, event) then return D.apply(false) end
    end
    D.active = true
end
