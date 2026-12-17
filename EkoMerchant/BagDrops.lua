local addon, B = ...
local E, W, bags = EkoSystem, EkoSystem.Widgets, B.BagItems
local D = CreateFrame("Frame")
B.BagDrops = D
local frames, panel, active, blocked, clearing = {}

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

local function number(value)
    return not secret(value) and type(value) == "number" and value == value
end

local function available()
    return not blocked and C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemInfo
        and C_Container.GetContainerItemID and ContainerFrameUtil_GetItemButtonAndContainer
        and C_Cursor and C_Cursor.GetCursorItem and GetCursorInfo and ClearCursor and hooksecurefunc
end

local function ready(button)
    return active and available() and B.settings and B.settings.quick == true and not B.failed
        and not B.Merchant.selling and not E.InventoryInteractionBusy() and bags.Visible(button) and button:IsEnabled()
end

local function pickup()
    local kind, id, link = GetCursorInfo()
    if secret(kind) or kind ~= "item" or not number(id) or secret(link) then return end
    local location = C_Cursor.GetCursorItem()
    if secret(location) or not location or not location.GetBagAndSlot then return end
    local bag, slot = location:GetBagAndSlot()
    if number(bag) and number(slot) then return bag, slot, id, link end
end

local function source(bag, slot, id, link)
    local item = bags.ReadSlot(bag, slot)
    if not item or item.itemID ~= id or item.isFiltered or not number(item.quality) or item.quality < 0
        or secret(item.isLocked) or type(item.isLocked) ~= "boolean"
        or secret(item.itemName) or secret(item.hyperlink) or (link and link ~= item.hyperlink) then return end
    local _, _, current = bags.Source(bag, slot)
    if current == id then return item end
end

-- A drag normally locks its own slot. Validate the actual pickup instead of
-- using the sale or hover checks, which require an idle cursor and unlocked item.
local function take(button)
    if clearing or not ready(button) then return end
    local bag, slot, id, link = pickup()
    if not bag then return end
    local item = source(bag, slot, id, link)
    if not item or not ready(button) then return end
    local count, quality, original = item.stackCount, item.quality, item.hyperlink

    -- ClearCursor can dispatch synchronous events. Never place the item or
    -- retry, and commit only after observing the same stack and an empty cursor.
    local from, index, current, heldLink = pickup()
    if from ~= bag or index ~= slot or current ~= id or heldLink ~= link then return end
    clearing = true
    local ok = pcall(ClearCursor)
    clearing = nil
    if not ok then
        blocked = true
        D.Apply(false)
        return
    end
    if not ready(button) or E.InventoryCursor() ~= nil then return end
    local held = C_Cursor.GetCursorItem()
    if secret(held) or held ~= nil then return end
    item = source(bag, slot, id, original)
    if item and item.stackCount == count and item.quality == quality then return item end
end

function D.Take(button)
    local ok, item = pcall(take, button)
    if ok then return item end
end

local function receive(button)
    local item = D.Take(button)
    if item then bags.Edit(item, button.rule) end
end

local function create()
    panel = CreateFrame("Frame", nil, UIParent)
    panel:Hide()
    panel:SetFrameStrata("MEDIUM")
    panel.sell = W.DropTarget(panel, 0, B.L.dropJunk, B.L.dropJunkHint, receive)
    panel.keep = W.DropTarget(panel, 40, B.L.dropKeep, B.L.dropKeepHint, receive)
    panel.sell.rule, panel.keep.rule = "sell", "keep"
end

-- Blizzard can wrap its separate bags into several columns. Include the
-- keyring when reserving space, but never attach to a lone keyring. EkoBags
-- folds special bags into its combined grid and collapses their empty shells.
local function bounds(scale, screenHeight, height)
    local top, bottom, carried
    for frame, rect in pairs(frames) do
        rect.top = nil
        if bags.Visible(frame) then
            local restricted = frame:IsAnchoringRestricted()
            if secret(restricted) or restricted then return end
            local l, t, r, b = frame:GetLeft(), frame:GetTop(), frame:GetRight(), frame:GetBottom()
            local factor = frame:GetEffectiveScale()
            if not number(l) or not number(t) or not number(r) or not number(b)
                or not number(factor) or factor <= 0 then return end
            if r-l > 1 and t-b > 1 then
                local bag = frame:GetBagID()
                if secret(bag) then return end
                if frame == ContainerFrameCombinedBags or (number(bag) and bag >= 0 and bag <= E.LastBag()) then
                    carried = true
                end
                factor = factor / scale
                l, t, r, b = l*factor, t*factor, r*factor, b*factor
                rect.left, rect.top, rect.right = l, t, r
                top, bottom = math.max(top or t, t), math.min(bottom or b, b)
            end
        end
    end
    if not carried or top <= 0 or bottom >= screenHeight then return end
    -- A short reagent bag in the next column can leave the entire upper
    -- corner of the combined bag free. Stay beside the topmost visible row.
    local left, right
    local y = math.max(height, math.min(screenHeight, top))
    for _, rect in pairs(frames) do
        if rect.top and rect.top > y-height-4 then
            left = math.min(left or rect.left, rect.left)
            right = math.max(right or rect.right, rect.right)
        end
    end
    return left, y, right, bottom
end

local function position()
    local combat = InCombatLockdown()
    if secret(combat) or combat or not available() then return end
    local scale, w, h = UIParent:GetEffectiveScale(), UIParent:GetWidth(), UIParent:GetHeight()
    if not number(scale) or scale <= 0 or not number(w) or not number(h) then return end
    local height = 76
    local left, top, right, bottom = bounds(scale, h, height)
    if not left or right <= 0 or left >= w then return end
    if not panel then create() end
    local sell, keep = panel.sell.label:GetUnboundedStringWidth(), panel.keep.label:GetUnboundedStringWidth()
    if not number(sell) or not number(keep) then return end
    local width = math.max(144, math.ceil(math.max(sell, keep)) + 24)
    if width > w or height > h then return end
    local x = math.max(0, math.min(w-width, left))
    local y = top
    if left >= width+4 then
        x = left-width-4
    elseif right+width+4 <= w then
        x = right+4
    elseif top+height+4 <= h then
        y = top+height+4
    elseif bottom >= height+4 then
        y = bottom-4
    else
        return
    end
    if panel:GetWidth() ~= width then
        panel:SetSize(width, height)
        panel.sell:SetDropWidth(width)
        panel.keep:SetDropWidth(width)
    end
    panel:ClearAllPoints()
    panel:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
    return true
end

local function refresh()
    if not active then return end
    local ok, show = pcall(position)
    if panel then panel:SetShown(ok and show == true) end
end

local function watch(frame)
    if not bags.Accessible(frame) or frames[frame] or not frame.GetBagID then return end
    frames[frame] = {}
    frame:HookScript("OnShow", refresh)
    frame:HookScript("OnHide", refresh)
    frame:HookScript("OnSizeChanged", refresh)
    -- The combined bag may also move independently during a title-bar drag.
    if frame == ContainerFrameCombinedBags then
        hooksecurefunc(frame, "SetPoint", refresh)
        hooksecurefunc(frame, "SetScale", refresh)
    end
end

D:SetScript("OnEvent", function(_, event, owner, action)
    if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        if secret(owner) or secret(action) then
            if not clearing then return end
        elseif owner ~= addon or type(action) ~= "string" or not action:find("ClearCursor", 1, true) then
            return
        end
        blocked = true
        D.Apply(false)
    elseif event == "PLAYER_REGEN_DISABLED" then
        if panel then panel:Hide() end
    else
        refresh()
    end
end)

function D.Apply(enabled)
    if not enabled or not available() then
        active = false
        D:UnregisterAllEvents()
        if panel then panel:Hide() end
        return
    end
    if not next(frames) then
        watch(ContainerFrameCombinedBags)
        if bags.Accessible(ContainerFrameContainer) then
            for _, frame in ipairs(ContainerFrameContainer.ContainerFrames or {}) do watch(frame) end
        end
        if not next(frames) then return end
        if UpdateContainerFrameAnchors then hooksecurefunc("UpdateContainerFrameAnchors", refresh) end
        hooksecurefunc(W, "RefreshFonts", refresh)
    end
    if not active then
        for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "UI_SCALE_CHANGED",
            "DISPLAY_SIZE_CHANGED", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
            E.Listen(D, event)
        end
        active = true
    end
    refresh()
end
