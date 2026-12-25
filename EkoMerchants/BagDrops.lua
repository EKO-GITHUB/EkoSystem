local addon, B = ...
local E, W, bags = EkoSystem, EkoSystem.Widgets, B.BagItems
local D, discard = CreateFrame("Frame"), B.Discard
B.BagDrops = D
local frames, panel, active, blocked, clearing = {}
local SIZE, GAP = 36, 4
local PAIR = 2*SIZE + GAP

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

local function number(value)
    return not secret(value) and type(value) == "number" and value == value
end

local function available()
    return B.settings and B.settings.quick == true and not blocked
        and C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemInfo
        and C_Container.GetContainerItemID and ContainerFrameUtil_GetItemButtonAndContainer
        and C_Cursor and C_Cursor.GetCursorItem and GetCursorInfo and ClearCursor and hooksecurefunc
end

local function ready(button)
    return active and available() and not B.failed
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
    local ok = E.Diagnostics.Call(B.name, "drops", "ClearCursor", ClearCursor)
    clearing = nil
    if not ok then
        blocked = true
        D.Apply(active)
        return
    end
    if not ready(button) or E.InventoryCursor() ~= nil then return end
    local held = C_Cursor.GetCursorItem()
    if secret(held) or held ~= nil then return end
    item = source(bag, slot, id, original)
    if item and item.stackCount == count and item.quality == quality then return item end
end

function D.Take(button)
    local ok, item = E.Diagnostics.Call(B.name, "drops", "Take", take, button)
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
    panel:SetSize(SIZE, PAIR)
    panel.sell = W.DropTarget(panel, 0, SIZE, "junk", B.L.dropJunk, B.L.dropJunkHint, receive)
    panel.keep = W.DropTarget(panel, SIZE+GAP, SIZE, "check", B.L.dropKeep, B.L.dropKeepHint, receive)
    panel.reset = W.DropTarget(panel, 0, SIZE, "reset", B.L.reset, B.L.resetHint, receive)
    panel.sell.rule, panel.keep.rule, panel.reset.rule = "sell", "keep", "reset"
end

-- Blizzard can wrap its separate bags into several columns. Include the
-- keyring when reserving space, but never attach to a lone keyring. EkoBags
-- folds special bags into its combined grid and collapses their empty shells.
local function bounds(scale, screenHeight)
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
                rect.bag = frame == ContainerFrameCombinedBags and 0 or bag
                if frame == ContainerFrameCombinedBags or (number(bag) and bag >= 0 and bag <= E.LastBag()) then
                    carried = true
                end
                factor = factor / scale
                l, t, r, b = l*factor, t*factor, r*factor, b*factor
                rect.left, rect.top, rect.right, rect.bottom = l, t, r, b
                top, bottom = math.max(top or t, t), math.min(bottom or b, b)
            end
        end
    end
    if not carried or top <= 0 or bottom >= screenHeight then return end
    return math.min(screenHeight, top), math.max(0, bottom)
end

-- A short bag in another column may occupy just one of the two corners.
-- Reserve the slots and currency area of every frame crossing this band.
local function edges(top, bottom)
    local left, right
    for _, rect in pairs(frames) do
        if rect.top and rect.top > bottom-GAP and rect.bottom < top+GAP then
            left = math.min(left or rect.left, rect.left)
            right = math.max(right or rect.right, rect.right)
        end
    end
    return left, right
end

local function placeReset(w, h, top, bottom, pairX, pairY)
    local function place(x, y)
        if x < 0 or x+SIZE > w or y > h or y < SIZE then return end
        if math.abs(pairX-x) < SIZE+GAP and y > pairY-PAIR-GAP and y-SIZE < pairY+GAP then return end
        panel.reset:ClearAllPoints()
        panel.reset:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
        return { x = x, y = y }
    end
    local lower = math.min(h, bottom+SIZE)
    local left, right = edges(lower, lower-SIZE)
    if not left or right <= 0 or left >= w then return end
    local aligned = math.max(0, math.min(w-SIZE, left))
    local beside = aligned+SIZE+GAP
    return place(left-SIZE-GAP, lower) or place(right+GAP, lower)
        or place(aligned, bottom-GAP) or place(beside, bottom-GAP)
        or place(aligned, top+SIZE+GAP) or place(beside, top+SIZE+GAP)
end

local function placeDrops(w, h, top, bottom)
    if not available() then return end
    top = math.max(PAIR, top)
    local left, right = edges(top, top-PAIR)
    if not left or right <= 0 or left >= w then return end
    if SIZE > w or PAIR > h then return end
    local x = math.max(0, math.min(w-SIZE, left))
    local y = top
    if left >= SIZE+GAP then
        x = left-SIZE-GAP
    elseif right+SIZE+GAP <= w then
        x = right+GAP
    elseif top+PAIR+GAP <= h then
        y = top+PAIR+GAP
    elseif bottom >= PAIR+GAP then
        y = bottom-GAP
    else
        return
    end
    if not panel then create() end
    panel:ClearAllPoints()
    panel:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
    local reset = placeReset(w, h, top, bottom, x, y)
    panel.reset:SetShown(reset ~= nil)
    return x, y, reset
end

-- Reserve the original three targets first. The warning button can use
-- another edge or sit on its own when Quick sell is off.
local function discardPosition(w, h, top, bottom, pairX, pairY, reset)
    local step = SIZE+GAP
    local function fits(x, y)
        if x < 0 or x+SIZE > w or y > h or y < SIZE then return end
        if pairX and math.abs(pairX-x) < step and y > pairY-PAIR-GAP and y < pairY+step then return end
        if reset and math.abs(reset.x-x) < step and math.abs(reset.y-y) < step then return end
        return true
    end
    local first = pairX and top-PAIR-GAP or top
    for _, y in ipairs({ first, top, bottom+SIZE, top+step, bottom-GAP }) do
        local left, right = edges(y, y-SIZE)
        if left and left < w and right > 0 then
            if fits(left-step, y) then return left-step, y end
            if fits(right+GAP, y) then return right+GAP, y end
        elseif not left and (y > top or y <= bottom) then
            local edge = edges(top, top-SIZE)
            if not edge then return end
            local start = math.max(0, math.min(w-3*step, edge))
            for i = 0, 2 do
                local x = start+i*step
                if fits(x, y) then return x, y end
            end
        end
    end
end

local function position()
    local combat = InCombatLockdown()
    if secret(combat) or combat then return end
    local scale, w, h = UIParent:GetEffectiveScale(), UIParent:GetWidth(), UIParent:GetHeight()
    if not number(scale) or scale <= 0 or not number(w) or not number(h) then return end
    local top, bottom = bounds(scale, h)
    if not top then return end
    local pairX, pairY, reset = placeDrops(w, h, top, bottom)
    if not discard.active then return pairX end
    return pairX, discardPosition(w, h, top, bottom, pairX, pairY, reset)
end

local function suspend()
    D.failed = true
    D.Apply(false)
end

local refresh = E.Diagnostics.Guard(B, "drops", "Position", function()
    if not active then return end
    local pair, x, y = position()
    if panel then panel:SetShown(pair ~= nil) end
    discard.place(x, y, SIZE, frames)
end, suspend)
D.Refresh = refresh

local function watch(frame)
    if not bags.Accessible(frame) or frames[frame] or not frame.GetBagID then return end
    frames[frame] = {}
    frame:HookScript("OnShow", refresh)
    frame:HookScript("OnHide", function()
        if active then discard.cancel() end
        refresh()
    end)
    frame:HookScript("OnSizeChanged", refresh)
    hooksecurefunc(frame, "SetPoint", refresh)
    hooksecurefunc(frame, "SetScale", refresh)
end

D:SetScript("OnEvent", function(_, event, owner, action)
    if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        if secret(owner) or secret(action) then
            if not clearing then return end
        elseif owner ~= addon or type(action) ~= "string" or not action:find("ClearCursor", 1, true) then
            return
        end
        blocked = true
        D.Apply(active)
    elseif event == "PLAYER_REGEN_DISABLED" then
        if panel then panel:Hide() end
        discard.hide()
    else
        refresh()
    end
end)

function D.Apply(enabled)
    if not enabled or D.failed or not (available() or discard.active) then
        active = false
        D:UnregisterAllEvents()
        if panel then panel:Hide() end
        discard.hide()
        return
    end
    if not next(frames) then
        watch(ContainerFrameCombinedBags)
        if bags.Accessible(ContainerFrameContainer) then
            for _, frame in ipairs(ContainerFrameContainer.ContainerFrames or {}) do watch(frame) end
        end
        if not next(frames) then return end
        if UpdateContainerFrameAnchors then hooksecurefunc("UpdateContainerFrameAnchors", refresh) end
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
