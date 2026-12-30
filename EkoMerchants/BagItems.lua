local _, B = ...
local E, C, R = EkoSystem, C_Container, B.Rules
local bags = CreateFrame("Frame")
B.BagItems = bags
local containers, badges = {}, {}

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

local function accessible(frame)
    if secret(frame) or not frame or not frame.IsForbidden then return false end
    local forbidden = frame:IsForbidden()
    return not secret(forbidden) and forbidden == false
end

local function visible(frame)
    if not accessible(frame) then return false end
    local shown = frame:IsVisible()
    return not secret(shown) and shown
end
bags.Accessible, bags.Visible = accessible, visible

local function integer(value, minimum)
    return not secret(value) and type(value) == "number" and value >= minimum and value % 1 == 0
end

function bags.Source(bag, slot)
    local button, frame = ContainerFrameUtil_GetItemButtonAndContainer(bag, slot)
    if not visible(frame) or not containers[frame] or not visible(button)
        or not button.GetBagID or not button.GetID then return end
    local parent, from, index = button:GetParent(), button:GetBagID(), button:GetID()
    if secret(parent) or parent ~= frame or secret(from) or from ~= bag or secret(index) or index ~= slot then return end
    local id = C.GetContainerItemID(bag, slot)
    if integer(id, 1) then return button, frame, id end
end

-- Reset restores the default gray rule. Only the key toggles junk status.
function bags.Edit(item, rule)
    local id, link, name = item.itemID, item.hyperlink, item.itemName
    if type(name) ~= "string" or name == "" then
        name = type(link) == "string" and link:match("%[(.-)%]") or "#" .. id
    end
    if type(link) ~= "string" or link == "" then link = name end
    local done, unpriced
    if rule == "reset" then
        return R.reset(id, link)
    elseif rule == "toggle" then
        done, unpriced = R.toggle(id, item.quality, name)
    elseif R.get(id) ~= rule then
        done, unpriced = R.set(id, name, rule)
    end
    if not done and not unpriced then return end
    local message = unpriced and B.L.unpricedJunk or R.isJunk(id, item.quality) and B.L.setJunk or B.L.unsetJunk
    E.Widgets.Message(B.name, message:format(link))
end

local function read(button)
    if not button.GetBagID or not button.GetID then return end
    return bags.ReadSlot(button:GetBagID(), button:GetID())
end

-- Only ordinary carried inventory and the equipped reagent bag. Never treat a
-- bank slot, the keyring or a locked backpack expansion as a carried item.
function bags.ReadSlot(bag, slot)
    if not integer(bag, 0) or bag > E.LastBag() or not integer(slot, 1) then return end
    local size = C.GetContainerNumSlots(bag)
    if not integer(size, 1) or slot > size then return end
    local item = C.GetContainerItemInfo(bag, slot)
    if secret(item) or type(item) ~= "table" or not integer(item.itemID, 1) or not integer(item.stackCount, 1)
        or secret(item.quality) or secret(item.isFiltered) then return end
    return item, bag, slot
end

local function toggle()
    if not bags.active or not GetMouseFoci or not ContainerFrameUtil_GetItemButtonAndContainer
        or not C.GetContainerItemID or E.InventoryBusy() then return end
    local foci = GetMouseFoci()
    if secret(foci) or not foci then return end
    local button = foci[1]
    if secret(button) or not button then return end
    -- Check membership before calling any methods on a mouse target. A sibling
    -- addon can expose the same methods or cover the real slot with a child.
    for frame, slots in pairs(containers) do
        local painted = slots[button]
        if painted and visible(frame) and visible(button) and button.IsMouseMotionFocus and button.HasItem then
            local focus, occupied = button:IsMouseMotionFocus(), button:HasItem()
            if secret(focus) or not focus or secret(occupied) or not occupied then return end
            local item, bag, slot = read(button)
            if not item or item.isFiltered or painted.id ~= item.itemID or painted.bag ~= bag or painted.slot ~= slot
                or not integer(item.quality, 0) or secret(item.isLocked) or item.isLocked ~= false
                or secret(item.hyperlink) or secret(item.itemName) then return end
            local live, owner, id = bags.Source(bag, slot)
            if live ~= button or owner ~= frame or id ~= item.itemID then return end
            return bags.Edit(item, "toggle")
        end
    end
end

BINDING_NAME_EKOMERCHANTS_TOGGLE_JUNK = B.L.bindJunk
E.Bindings.ToggleJunk = E.KeyBinding(toggle, B)

local function showBadge(button, show)
    local badge = badges[button]
    if show and not badge then
        local restricted, protected = button:IsAnchoringRestricted(), button:IsProtected()
        if secret(restricted) or restricted or secret(protected) or (protected and InCombatLockdown()) then return end
        badge = E.Widgets.JunkBadge(button)
        badges[button] = badge
    end
    if accessible(badge) then
        local shown = badge:IsShown()
        if not secret(shown) and shown ~= show then badge:SetShown(show) end
    end
end

-- Blizzard loads item data asynchronously. Only a native paint can vouch for
-- a button's new identity. Rule edits and bag events can invalidate it sooner.
local function refresh(frame, painted)
    local slots = containers[frame]
    if not slots then return end
    if bags.active and visible(frame) then
        for _, button in frame:EnumerateValidItems() do
            if accessible(button) then
                local item, bag, slot = read(button)
                if item then
                    local state = slots[button] or {}
                    slots[button] = state
                    state.seen = true
                    if painted then
                        state.bag, state.slot, state.id = bag, slot, item.itemID
                    elseif bag ~= state.bag or slot ~= state.slot or item.itemID ~= state.id then
                        state.id = nil
                    end
                    showBadge(button, not item.isFiltered and R.isJunk(item.itemID, item.quality)
                        and B.Inventory.hasVendorPrice(item.itemID, item))
                end
            end
        end
    end
    for button, state in pairs(slots) do
        if not state.seen then
            showBadge(button, false)
            slots[button] = nil
        end
        state.seen = nil
    end
end

local function suspend()
    bags.failed = true
    bags.Disable()
end

local updated = E.Diagnostics.Guard(B, "badges", "UpdateItems", function(frame)
    if not bags.active then return end
    refresh(frame, true)
end, suspend)

local changed = E.Diagnostics.Guard(B, "badges", "Update", function(frame)
    if not bags.active then return end
    refresh(frame, false)
end, suspend)

local function watch(frame)
    if not accessible(frame) or containers[frame] or not frame.EnumerateValidItems then return end
    containers[frame] = {}
    frame:HookScript("OnShow", changed)
    frame:HookScript("OnHide", changed)
    if frame.UpdateItemSlots then hooksecurefunc(frame, "UpdateItemSlots", changed) end
    if frame.UpdateItems then hooksecurefunc(frame, "UpdateItems", updated) end
    if frame.UpdateSearchResults then hooksecurefunc(frame, "UpdateSearchResults", changed) end
end

function bags.Refresh()
    if not bags.active then return end
    for frame in pairs(containers) do refresh(frame, false) end
end
bags:SetScript("OnEvent", E.Diagnostics.Guard(B, "badges", nil, function(_, event, id, loaded)
    if event ~= "ITEM_DATA_LOAD_RESULT" then return bags.Refresh() end
    if not integer(id, 1) or secret(loaded) or not loaded then return end
    for frame, slots in pairs(containers) do
        for _, state in pairs(slots) do
            if state.id == id then refresh(frame, false) break end
        end
    end
end, suspend))

function bags.Apply()
    if bags.failed then return end
    if bags.active then return bags.Refresh() end
    if not (C and C.GetContainerNumSlots and C.GetContainerItemInfo and hooksecurefunc) then return end
    bags.active = true
    watch(ContainerFrameCombinedBags)
    if accessible(ContainerFrameContainer) then
        for _, frame in ipairs(ContainerFrameContainer.ContainerFrames or {}) do watch(frame) end
    end
    E.Listen(bags, "BAG_UPDATE_DELAYED")
    E.Listen(bags, "ITEM_DATA_LOAD_RESULT")
    E.Listen(bags, "PLAYER_REGEN_ENABLED")
    for frame in pairs(containers) do refresh(frame, true) end
end

function bags.Disable()
    bags.active = false
    bags:UnregisterAllEvents()
    for frame in pairs(containers) do refresh(frame, false) end
end
