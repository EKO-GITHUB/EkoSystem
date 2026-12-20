local _, B = ...
local E = EkoSystem
local W, L, I = E.Widgets, B.L, B.Inventory
local P = B.Placement
local A = B.Assignments
local V = {}
B.View = V
local C = C_Container
local inventory = Constants and Constants.InventoryConstants
local regular = inventory and inventory.NumBagSlots or NUM_BAG_SLOTS or 4
local last = regular + (inventory and inventory.NumReagentBagSlots or 0)
local reagent = last > regular and last
local keyring = Enum and Enum.BagIndex and Enum.BagIndex.Keyring
local host, cover, observer, activeDB
local extras = {}
local original, pending, opening, closing, joining, dragging, drawing
local deferOpen, openBlocked

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

local function shown(region, value)
    local current = region:IsShown()
    if not secret(current) and current ~= value then region:SetShown(value) end
end

local function resize(region, width, height)
    local w, h = region:GetWidth(), region:GetHeight()
    if not secret(w) and not secret(h) and (w ~= width or h ~= height) then region:SetSize(width, height) end
end

-- Check the actual anchor. Blizzard can reuse a button or reset its grid between events.
local function place(region, point, relative, x, y)
    if region:GetNumPoints() == 1 then
        local from, target, to, dx, dy = region:GetPoint(1)
        if secret(from) or secret(target) or secret(to) or secret(dx) or secret(dy) then return end
        if from == point and target == (relative or region:GetParent()) and to == point
            and math.abs(dx-x) < 0.01 and math.abs(dy-y) < 0.01 then return end
    end
    region:ClearAllPoints()
    if relative then region:SetPoint(point, relative, point, x, y) else region:SetPoint(point, x, y) end
end

-- Check the whole native grid before changing any part of it in lockdown.
-- Protection can propagate from a child or an anchor, including other addons.
local function accessible(frame)
    if secret(frame) or not frame or not frame.IsForbidden then return false end
    local forbidden = frame:IsForbidden()
    return not secret(forbidden) and not forbidden
end

local function visibility(frame)
    if not accessible(frame) then return end
    local visible = frame:IsShown()
    if not secret(visible) then return visible end
end

local function unrestricted(frame)
    if secret(frame) then return false end
    if not frame then return true end
    if not accessible(frame) then return false end
    if not frame.IsProtected or not frame.IsAnchoringRestricted then return false end
    local protected = frame:IsProtected()
    if secret(protected) or protected then return false end
    local restricted = frame:IsAnchoringRestricted()
    return not secret(restricted) and not restricted
end

local function slotReady(button)
    if not unrestricted(button) or not button then return false end
    if not button.GetBagID then return true end -- Other children of a pooled frame.
    local count = button.Count
    if secret(count) then return false end
    if count and (B.settings.slotSize ~= 100 or (original and original.scaled[button])) then
        local forbidden = count.IsForbidden and count:IsForbidden()
        if secret(forbidden) or forbidden then return false end
        local protected = count.IsProtected and count:IsProtected()
        if secret(protected) or protected then return false end
    end
    return true
end

local function canLayout(frame)
    if not unrestricted(frame) then return false end
    for _, button in frame:EnumerateValidItems() do
        if not slotReady(button) or secret(button:GetBagID()) or secret(button:GetID()) then return false end
    end
    return true
end

local function combatReady()
    if not canLayout(host) or not unrestricted(BagItemSearchBox) or not unrestricted(BagItemAutoSortButton)
        or not unrestricted(host.AddSlotsButton) then return false end
    for _, frame in ipairs(extras) do
        local visible = visibility(frame)
        if visible == nil then return false end
        if visible or (original and original.extras[frame]) then
            if not unrestricted(ContainerFrameContainer) or not canLayout(frame) or secret(frame:GetBagID()) then return false end
        end
    end
    if original then
        for button in pairs(original.scaled) do
            if not slotReady(button) then return false end
        end
    end
    return true
end

local function gamepad()
    local enabled = InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled()
    return secret(enabled) or enabled
end

local function holdingItem()
    if not GetCursorInfo then return false end
    local kind = GetCursorInfo()
    return not secret(kind) and kind == "item"
end

V.columns = { min = 6, max = 20, auto = true }
V.slotSize = { min = 80, max = 150, step = 5, suffix = "%" }

-- IDs are stable even if an equipped bag is removed or replaced. Never save a slot address as an item.
V.defaultOrder = ""
for id = 0, last do V.defaultOrder = V.defaultOrder .. id end

local function bagName(id)
    if id > regular then return L.reagents end
    if id == 0 then return L.backpack end
    local name = C and C.GetBagName and C.GetBagName(id)
    return not secret(name) and name or L.bag:format(id)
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

-- Individual container frames come from a pool. A frame number does not identify a keyring.
local function hasKeysBag()
    if not keyring or not C_ActionBar or not C_ActionBar.ShouldShowKeyring or not GetKeyRingSize then return false end
    local enabled = C_ActionBar.ShouldShowKeyring()
    if secret(enabled) or not enabled then return false end
    local visible = C_CVar.GetCVarBool("showKeyring")
    return not secret(visible) and visible
end

local function extraID(frame)
    local id = frame:GetBagID()
    if secret(id) then return end
    if (reagent and id == reagent) or (id == keyring and hasKeysBag()) then return id end
end

-- Blizzard's combined highlight loop cannot see the individual container
-- pools. Keep only the native indicators we turned on, even if a redraw
-- releases their buttons before the pointer leaves the bag bar.
local indicators, highlighted = {}, nil
local function clearIndicators(id)
    if id and id ~= highlighted then return end
    highlighted = nil
    for region in pairs(indicators) do
        if accessible(region) then shown(region, false) end
        indicators[region] = nil
    end
end

local function highlightBag(id)
    clearIndicators()
    if not id or not original or not B.active or not visibility(host) or gamepad() then return end
    for frame, state in pairs(original.extras) do
        if state.id == id and visibility(frame) and (not InCombatLockdown() or unrestricted(frame))
            and extraID(frame) == id then
            highlighted = id
            for _, button in frame:EnumerateValidItems() do
                if visibility(button) and (not InCombatLockdown() or unrestricted(button)) then
                    local bag, region = button:GetBagID(), button.BagIndicator
                    if not secret(bag) and bag == id and visibility(region) == false then
                        indicators[region] = true
                        region:Show()
                    end
                end
            end
        end
    end
end

-- The mouse keyring button only shows a tooltip. It never raises the
-- BagSlot.OnEnter event used by the regular bag buttons.
local function watchBagSlot(slot, id)
    if not id or not accessible(slot) or not slot.HookScript then return end
    local function leave() clearIndicators(id) end
    slot:HookScript("OnEnter", E.Diagnostics.Guard(B, "bagBar", "OnEnter", function()
        if B.active then highlightBag(id) end
    end))
    slot:HookScript("OnLeave", leave)
    slot:HookScript("OnHide", leave)
end

local function focusedBag(slot, id)
    if id and visibility(slot) and slot.IsMouseMotionFocus then
        local focused = slot:IsMouseMotionFocus()
        if not secret(focused) and focused then return id end
    end
end

local function shownExtra(id)
    for _, frame in ipairs(extras) do
        if frame:IsShown() and frame:GetBagID() == id then return frame end
    end
end

-- Match Blizzard's first compatible free frame without calling GetOpenFrame.
-- That function hides the last container if the pool is exhausted.
local function combatCandidate(id)
    if not ContainerFrameUtil_EnumerateContainerFrames or not unrestricted(ContainerFrameContainer)
        or not ContainerFrameContainer then return end
    for _, frame in ContainerFrameUtil_EnumerateContainerFrames() do
        local visible = visibility(frame)
        if visible == nil then return end
        if not visible then
            if not frame.CanUseForBagID then return end
            local eligible = frame:CanUseForBagID(id)
            if secret(eligible) then return end
            if eligible then
                if not unrestricted(frame) or not frame.GetChildren or not frame.EnumerateValidItems then return end
                -- Generation reuses released buttons outside EnumerateValidItems.
                -- Enumerating a never-opened bag can also initialize its size.
                for _, child in ipairs({ frame:GetChildren() }) do
                    if not slotReady(child) then return end
                end
                -- Only a watched container can be paired and closed again.
                for _, watched in ipairs(extras) do
                    if watched == frame then return frame end
                end
                return
            end
        end
    end
end

local function joinExtra(id, size, combat)
    if openBlocked or deferOpen or secret(size) or type(size) ~= "number" or size <= 0 or shownExtra(id) then return true end
    if combat then
        local ok, candidate = pcall(combatCandidate, id)
        if not ok or not candidate then return true end
    end
    joining = true
    local ok = pcall(OpenBag, id)
    joining = nil
    -- OpenBag generates and anchors synchronously. Its hooks can replace the
    -- buttons, change protection or even close the combined bag.
    if not B.active or gamepad() or not visibility(host) or (combat and not combatReady()) then return false end
    if combat and (not ok or not shownExtra(id)) then deferOpen = true end
    return true
end

local function indexButtons(frame, bags)
    for _, button in frame:EnumerateValidItems() do
        local id, slot = button:GetBagID(), button:GetID()
        if (id >= 0 and id <= last) or id == keyring then
            local bag = bags[id]
            if not bag then
                bag = { size = id == keyring and 0 or C.GetContainerNumSlots(id), locked = {} }
                bags[id] = bag
            end
            -- The native keyring grows in groups of four. Only use its live buttons.
            if id == keyring then bag.size = math.max(bag.size, slot) end
            if slot > bag.size then
                bag.locked[#bag.locked+1] = button
            else
                bag[slot] = button
            end
        end
    end
end

-- Separate the visual order from the original button IDs, secure click handlers and native sort.
local tiles = {}
local function clearSlot(button, state)
    tiles[button](false)
    for region, shown in pairs(state) do region:SetShown(shown) end
    original.empty[button] = nil
end

-- Keep the native button, scripts and search overlay. Never replace an item texture.
local function styleSlot(button, empty)
    local state = original.empty[button]
    if not empty then
        if state then clearSlot(button, state) end
        return
    end
    if not state then
        state = {}
        original.empty[button] = state
        tiles[button] = tiles[button] or W.Slot(button)
        tiles[button](true)
    end
    local function hide(region)
        if not region then return end
        if state[region] == nil then state[region] = region:IsShown() end
        shown(region, false)
    end
    hide(button.Icon or button.icon)
    hide(button.EmptyBagIcon)
    hide(button.NormalTexture)
end

-- Search, cooldowns and asynchronous item loads can repaint empty art without
-- changing the grid. Only repair regions that Blizzard has made visible again.
local function refreshEmpty(frame)
    if not original then return end
    for button, state in pairs(original.empty) do
        if (not frame or button:GetParent() == frame) and (not InCombatLockdown() or unrestricted(button)) then
            for region in pairs(state) do
                local visible = region:IsShown()
                if not secret(visible) and visible then
                    styleSlot(button, not C.GetContainerItemInfo(button:GetBagID(), button:GetID()))
                    break
                end
            end
        end
    end
end

-- The native item button resolves its containing bag, including backpack and keyring.
local function bagIcon(bag)
    local button = bag[1]
    if not button or not button.GetBagIcon then return end
    local ok, icon = pcall(button.GetBagIcon, button)
    if ok and not (issecretvalue and issecretvalue(icon)) then return icon end
end

-- Family zero is general-purpose. If the optional family is absent,
-- use the equipped item so empty specialty bags still get a section.
local function readSpecialty(id)
    local _, family = C.GetContainerNumFreeSlots(id)
    if secret(family) then return false end
    if family ~= nil then
        return type(family) == "number" and family > 0 and family % 1 == 0
    end

    local classes = Enum and Enum.ItemClass
    if not classes or not C.ContainerIDToInventoryID or not GetInventoryItemID
        or not C_Item or not C_Item.GetItemInfoInstant then return false end
    local slot = C.ContainerIDToInventoryID(id)
    if secret(slot) or not slot then return false end
    local item = GetInventoryItemID("player", slot)
    if secret(item) or not item then return false end
    local class, subtype = select(6, C_Item.GetItemInfoInstant(item))
    if secret(class) or not class then return false end
    if class == classes.Quiver then return true end
    local types = Enum.ItemContainerSubclass
    return class == classes.Container and types and types.Bag and not secret(subtype)
        and type(subtype) == "number" and subtype >= 0 and subtype % 1 == 0 and subtype ~= types.Bag
end

local function specialtyBag(id)
    if id == 0 or id > regular then return false end
    local ok, specialty = pcall(readSpecialty, id)
    return ok and specialty
end

local function collect(settings)
    local bags, groups = {}, {}
    indexButtons(host, bags)
    for frame in pairs(original.extras) do indexButtons(frame, bags) end
    dragging = holdingItem()
    local showEmpty = settings.empty == "slots" or dragging
    local total, free = 0, 0
    local main, reagents
    local styled = {}
    local function append(group, bag, id)
        if group.title then group.icon = bagIcon(bag) end
        for n = 1, bag.size do
            local slot = settings.reverse and bag.size - n + 1 or n
            local button = bag[slot]
            if button then
                local empty = not C.GetContainerItemInfo(id, slot)
                if id ~= keyring then
                    total = total + 1
                    if empty then
                        free = free + 1
                        group.free = (group.free or 0) + 1
                    end
                end
                local visible = showEmpty or not empty
                if visible and empty then styled[button] = true end
                styleSlot(button, visible and empty)
                shown(button, visible)
                if visible then group[#group+1] = button end
            end
        end
    end
    for _, entry in ipairs(V.sequence(settings.order)) do
        local id = entry.id
        local bag = bags[id]
        if bag then
            local group
            if settings.mode == "separate" or (settings.mode == "regular" and specialtyBag(id)) then
                group = { title = entry.name }
                if settings.mode == "separate" and id > 0 and id <= regular and not specialtyBag(id) then
                    group.assignment = A.read(id)
                end
                groups[#groups+1] = group
            elseif settings.mode == "regular" and id > regular then
                reagents = reagents or { title = L.reagents }
                group = reagents
            else
                main = main or {}
                group = main
            end
            append(group, bag, id)
            for _, button in ipairs(bag.locked) do
                shown(button, not settings.hideUpgrade)
                if not settings.hideUpgrade then group[#group+1] = button end
            end
        end
    end
    if main then table.insert(groups, 1, main) end
    if reagents then groups[#groups+1] = reagents end
    local ring = bags[keyring]
    if ring then
        -- A live keyring can still have four empty buttons. Leave its native
        -- frame open so keyring toggles and changes continue to reach us.
        local occupied = false
        for slot = 1, ring.size do
            if ring[slot] and C.GetContainerItemInfo(keyring, slot) then occupied = true break end
        end
        if occupied then
            local keys = { title = KEYRING or L.keyring }
            append(keys, ring, keyring)
            groups[#groups+1] = keys
        else
            for slot = 1, ring.size do
                if ring[slot] then shown(ring[slot], false) end
            end
        end
    end
    -- Releasing a pooled button can remove it from this enumeration entirely.
    for button, state in pairs(original.empty) do
        if not styled[button] then clearSlot(button, state) end
    end
    return groups, total, free
end

local function conceal(frame, part, state)
    state = state or original
    local child = frame and frame[part]
    if child then
        if state.hidden[child] == nil then state.hidden[child] = child:IsShown() end
        shown(child, false)
    end
end

-- The title routes clicks through an anonymous sibling even when the portrait is hidden.
local function portraitProxy(frame)
    if not frame.GetChildren then return end
    for _, child in ipairs({ frame:GetChildren() }) do
        if not (issecretvalue and issecretvalue(child)) then
            local forbidden = child.IsForbidden and child:IsForbidden()
            if not (issecretvalue and issecretvalue(forbidden)) and not forbidden then
                local route = child.routeToSibling
                if not (issecretvalue and issecretvalue(route)) and route == "PortraitButton" then return child end
            end
        end
    end
end

local function skin(frame, id)
    local state = original
    if id then
        state = original.extras[frame] or { id = id, mouse = frame:IsMouseEnabled(), hidden = {} }
        original.extras[frame] = state
    end
    for _, key in ipairs({ "NineSlice", "PortraitContainer", "Bg", "TitleContainer", "CloseButton" }) do
        conceal(frame, key, state)
    end
    conceal(frame, "PortraitButton", state)
    if state.proxy == nil then state.proxy = portraitProxy(frame) or false end
    conceal(state, "proxy", state)
    if id then
        conceal(frame, "FilterIcon", state)
        conceal(frame, "Background1Slot", state)
        if frame:IsMouseEnabled() then frame:EnableMouse(false) end
        resize(frame, 1, 1)
    else
        conceal(frame.MoneyFrame, "Border")
        -- Blizzard refreshes the sort button on every bag update. Keep its saved state intact.
        local sort = BagItemAutoSortButton
        if sort and sort:GetParent() == host then
            if not original.sort then original.sort = { alpha = sort:GetAlpha(), mouse = sort:IsMouseEnabled() } end
            if sort:GetAlpha() ~= 0 then sort:SetAlpha(0) end
            if sort:IsMouseEnabled() then sort:EnableMouse(false) end
        end
    end
end

local function reset(frame)
    if not frame:IsShown() then return end
    for _, button in frame:EnumerateValidItems() do button:Show() end
    if frame.UpdateAddSlots then frame:UpdateAddSlots() end
    frame:UpdateFrameSize()
    frame:UpdateItemLayout()
end

local function restoreScale(frame, state)
    if not state.scale then return end
    frame:SetScale(state.scale)
    state.scale = nil
end

-- Scale native artwork and hit areas together. Keep the stack number at
-- its original effective size, even when a button is reused between bags.
local function scaleSlot(button, factor)
    if factor == 1 then return 1 end
    local state = original.scaled[button]
    local scale = button:GetScale()
    local count = button.Count and button.Count:GetScale()
    if secret(scale) or secret(count) then
        if state then state.used = true end
        return
    end
    if not state then
        state = { scale = scale, count = count }
        original.scaled[button] = state
    end
    state.used = true
    if math.abs(scale-factor) > 0.0001 then button:SetScale(factor) end
    if count and state.count then
        local target = state.count * state.scale / factor
        if math.abs(count-target) > 0.0001 then button.Count:SetScale(target) end
    end
    -- SetPoint offsets are measured in the button's own units.
    return factor
end

local function releaseSlots(all)
    for button, state in pairs(original.scaled) do
        if all or not state.used then
            button:SetScale(state.scale)
            if state.count then button.Count:SetScale(state.count) end
            original.scaled[button] = nil
        else
            state.used = nil
        end
    end
end

local function releaseExtra(frame, state)
    restoreScale(frame, state)
    for part, shown in pairs(state.hidden) do part:SetShown(shown) end
    frame:EnableMouse(state.mouse)
    original.extras[frame] = nil
    reset(frame)
end

local function fitSearch(width)
    local box = BagItemSearchBox
    if not box or box:GetParent() ~= host or not host.SetSearchBoxPoint then return end
    if not original.search then
        original.search = { box = box, width = box:GetWidth(), height = box:GetHeight() }
        cover.searchSkin = cover.searchSkin or W.SearchSkin(box)
        cover.searchSkin(true)
    end
    for _, key in ipairs({ "Left", "Middle", "Right", "searchIcon" }) do conceal(box, key) end
    local space = host.AddSlotsButton and host.AddSlotsButton:IsShown() and 36 or 0
    place(box, "TOPLEFT", host, 36, -46)
    resize(box, width-52-space, 32)
end

-- Anchoring items to the combined bag does not change their native render tree.
-- Its opaque background must not jump above the separate container stack on a click.
local function restoreLayers()
    local layers = original.layers
    if not layers then return end
    if layers.changed then layers.stack:SetFrameLevel(layers.level) end
    if layers.top then host:SetToplevel(true) end
    original.layers = nil
end

local function alignLayers()
    if not next(original.extras) then restoreLayers() return end
    local stack = ContainerFrameContainer
    if not stack or not stack.GetFrameLevel or not host.IsToplevel or not host.SetToplevel then return end
    local top, back, front = host:IsToplevel(), host:GetFrameLevel(), stack:GetFrameLevel()
    if issecretvalue and (issecretvalue(top) or issecretvalue(back) or issecretvalue(front)) then return end
    local layers = original.layers or { stack = stack, top = top, level = front }
    original.layers = layers
    if top then host:SetToplevel(false) end
    if front <= back then
        stack:SetFrameLevel(back+1)
        layers.changed = true
    end
end

-- Both clients reuse these buttons for the separate backpack. Leave their
-- ID, amount, icon texture, scripts and tracker width entirely to Blizzard.
local function restoreCurrencies()
    local state = original.currencies
    if not state then return end
    original.currencies = nil
    for button, saved in pairs(state.buttons) do
        button:SetSize(saved.w, saved.h)
        button.Icon:SetSize(saved.iw, saved.ih)
        button.Count:SetHeight(saved.ch)
        button.Icon:SetPoint(unpack(saved.icon))
        button.Count:SetPoint(unpack(saved.count))
        if saved.restore then saved.restore() end
    end
    state.frame.Border:SetShown(state.border)
    state.frame:SetHeight(state.height)
    state.frame:UpdateTokenAnchoring()
end

local function releaseCurrencies()
    local state = original and original.currencies
    if not state or InCombatLockdown() or not accessible(state.frame) then return end
    local owner = state.frame:GetParent()
    if (not secret(owner) and owner ~= host) or visibility(state.frame) == false then restoreCurrencies() end
end

local function rightPoint(region)
    local n = region:GetNumPoints()
    if secret(n) then return end
    for i = 1, n do
        local from, relative, to, x, y = region:GetPoint(i)
        if secret(from) or secret(relative) or secret(to) or secret(x) or secret(y) then return end
        if from == "RIGHT" then return { from, relative, to, x, y } end
    end
end

local function currencyTracker(combat)
    local frame = BackpackTokenFrame
    if not visibility(frame) or not frame.UpdateTokenAnchoring then return end
    local owner = frame:GetParent()
    if secret(owner) or owner ~= host then return end
    local tokens = frame.Tokens
    if secret(tokens) or type(tokens) ~= "table" or (issecrettable and issecrettable(tokens))
        or #tokens == 0 or not accessible(frame.Border) then return end
    if combat and (not unrestricted(frame) or not unrestricted(frame.Border)) then return end
    for _, button in ipairs(tokens) do
        if not accessible(button) or not accessible(button.Icon) or not accessible(button.Count) then return end
        if combat and (not unrestricted(button) or not unrestricted(button.Icon) or not unrestricted(button.Count)) then return end
    end
    return frame
end

local function fitCurrencies(width)
    local combat = InCombatLockdown()
    local frame = currencyTracker(combat)
    if not frame then releaseCurrencies() return end
    local current = frame:GetHeight()
    if secret(current) then return end
    local state = original.currencies
    if not state then
        local border = frame.Border:IsShown()
        if secret(border) then return end
        state = { frame = frame, height = current, border = border, buttons = {} }
        original.currencies = state
    end
    for _, button in ipairs(frame.Tokens) do
        if not state.buttons[button] then
            local w, h = button:GetWidth(), button:GetHeight()
            local iw, ih = button.Icon:GetWidth(), button.Icon:GetHeight()
            local ch = button.Count:GetHeight()
            local icon, count = rightPoint(button.Icon), rightPoint(button.Count)
            if secret(w) or secret(h) or secret(iw) or secret(ih) or secret(ch) or not icon or not count then return end
            state.buttons[button] = { w = w, h = h, iw = iw, ih = ih, ch = ch, icon = icon, count = count }
        end
    end
    shown(frame.Border, false)
    local perRow = math.floor((width-32)/84)
    local height = math.ceil(#frame.Tokens/perRow)*28
    if current ~= height then frame:SetHeight(height) end
    for i, button in ipairs(frame.Tokens) do
        local saved = state.buttons[button]
        if not saved.restore then
            saved.restore = W.CurrencyAmount(button.Count, 58)
            resize(button, 80, 24)
            resize(button.Icon, 18, 18)
            button.Count:SetHeight(24)
            button.Icon:SetPoint("RIGHT", button, "RIGHT", 0, 0)
            button.Count:SetPoint("RIGHT", button.Icon, "LEFT", -4, 0)
        elseif state.tokens ~= frame.Tokens then
            W.PreviewFont(button.Count, E.db.typeface, E.db.fontSize)
        end
        -- Blizzard anchors the tracker eight units inside the bag.
        place(button, "TOPRIGHT", frame, -8-((i-1)%perRow)*84, -2-math.floor((i-1)/perRow)*28)
    end
    state.tokens = frame.Tokens
    return height-current
end

local function restore()
    clearIndicators()
    if not original then return end
    cover:Hide()
    P.moved = nil
    cover.backdrop:Hide()
    restoreCurrencies()
    for button, state in pairs(original.empty) do clearSlot(button, state) end
    releaseSlots(true)
    local search = original.search
    if search then
        cover.searchSkin(false)
        if search.box:GetParent() == host then
            search.box:SetSize(search.width, search.height)
            search.box:ClearAllPoints()
            host:SetSearchBoxPoint(search.box)
        end
    end
    for frame, shown in pairs(original.hidden) do frame:SetShown(shown) end
    if original.sort then
        BagItemAutoSortButton:SetAlpha(original.sort.alpha)
        BagItemAutoSortButton:EnableMouse(original.sort.mouse)
    end
    restoreLayers()
    restoreScale(host, original)
    for frame, state in pairs(original.extras) do releaseExtra(frame, state) end
    original = nil
    reset(host)
    if UpdateContainerFrameAnchors then UpdateContainerFrameAnchors() end
end

local function manualSort()
    if not B.active or B.settings.sort or not cover.sort:IsVisible() then return end
    if not I.sort() then
        W.Message(B.name, I.sortBlocked and E.L.unavailable or L.busy)
        cover.sort:SetState(false, C.SortBags ~= nil and not I.sortBlocked)
    end
end

local headerSize, headerGap = 32, 6
local titleInsets = 50 + 8 + 3*headerSize + 2*headerGap + 16
local function headerAction(parent, right, symbol, tooltip, click)
    local button = W.Action(parent, 0, 0, headerSize, headerSize, symbol, nil, click, "ghost")
    button:ClearAllPoints()
    button:SetPoint("RIGHT", right, "LEFT", -headerGap, 0)
    button:HookScript("OnEnter", function(self) W.ShowTooltip(self, tooltip) end)
    button:HookScript("OnLeave", W.HideTooltip)
    button:HookScript("OnHide", W.HideTooltip)
    return button
end
V.headerAction = headerAction

local function makeCover()
    local f = CreateFrame("Frame", nil, host)
    f:Hide()
    f:SetAllPoints()
    f:SetFrameLevel(host:GetFrameLevel()+1)
    f.backdrop = W.Fill(host, W.ink)
    f.backdrop:Hide()
    f.footerRule = W.Block(f, 16, 0, 1, 1, W.raised)
    f.icon = W.Glyph(f, 16, 10, 24, "EkoBags")
    f.title = W.Label(f, 50, 6, 1, 32, W.font.title)
    f.title:SetWordWrap(false)
    f.count = W.Label(f, 16, 0, 208, 26, W.font.small, W.muted)
    f.sort = W.Action(f, 16, 0, 32, 30, "order", nil, manualSort, "ghost")
    f.sort:Hide()
    f.sort:HookScript("OnEnter", function(self) W.ShowTooltip(self, L.sortNow, L.hint) end)
    f.sort:HookScript("OnLeave", W.HideTooltip)
    f.sort:HookScript("OnHide", W.HideTooltip)
    f.close = W.Close(f, 0, 0, function() CloseAllBags() end)
    f.close:ClearAllPoints()
    f.close:SetPoint("TOPRIGHT", -16, -6)
    f.settings = headerAction(f, f.close, "general", E.L.edit .. " " .. B.name, function() E.OpenModule(B) end)
    f.bank = headerAction(f, f.settings, "bank", L.bank, B.BankBrowser.toggle)
    f:HookScript("OnHide", B.BankBrowser.close)
    P.attach(host, f, place)
    W.TrackWindow(f, function(frame)
        return frame == host or (original and original.extras[frame] ~= nil)
    end)
    f.summaries = {}
    f.labels = {}
    return f
end

-- Fit around the native bottom-right anchor until the player chooses a position.
-- A moved window can use the whole screen, even when dragged against an edge.
local function availableSpace(position)
    if not host.GetScale or not host.GetRight or not host.GetBottom then return end
    local scale, screen = host:GetScale(), UIParent:GetHeight()
    if secret(scale) or secret(screen) then return end
    local availableWidth, availableHeight
    if position then
        local fullWidth = UIParent:GetWidth()
        if secret(fullWidth) then return end
        availableWidth, availableHeight = fullWidth-24, screen-24
    else
        local right, bottom = host:GetRight(), host:GetBottom()
        if secret(right) or secret(bottom) or not right or not bottom then return end
        availableWidth, availableHeight = right*scale-12, screen-bottom*scale-12
    end
    return availableWidth, availableHeight, scale
end

local function fitGrid(width, height, position)
    local availableWidth, availableHeight, scale = availableSpace(position)
    if not scale then return end
    local fit = math.min(scale, availableWidth/width, availableHeight/height)
    if fit <= 0 or (fit == scale and not original.scale) then return end
    local scales = {}
    for frame in pairs(original.extras) do
        local current = frame:GetScale()
        if issecretvalue and issecretvalue(current) then return end
        scales[frame] = current
    end
    original.scale = original.scale or scale
    if fit ~= scale then host:SetScale(fit) end
    for frame, current in pairs(scales) do
        local state = original.extras[frame]
        state.scale = state.scale or current
        if current ~= fit then frame:SetScale(fit) end
    end
end

local pitch = 42
V.pitch = pitch
local fullFooter = 10*pitch+32
local function gridScale(size, position, columns, rows, fixed, hasControls)
    if type(size) ~= "number" or size < V.slotSize.min or size > V.slotSize.max then return 1 end
    if size <= 100 then return size/100 end
    -- Limit enlargement before the window's small-screen fallback can
    -- reduce text and control sizes. Leave the saved preference intact.
    local w, h = availableSpace(position)
    if not w then return 1 end
    local limit = math.floor((w-32)/columns)
    if rows > 0 then
        limit = math.min(limit, math.floor((h-fixed)/rows))
        local step = math.min(limit, math.floor(pitch*size/100+0.5))
        if hasControls and columns*step+32 < fullFooter then
            limit = math.min(limit, math.floor((h-fixed-30)/rows))
        end
    end
    return math.max(1, math.min(size/100, limit/pitch))
end

local function draw(fromNative)
    if not B.active or not visibility(host) then return end
    local combat = InCombatLockdown()
    if combat and (gamepad() or not combatReady()) then return end
    if gamepad() then restore() V.unavailable = true return end
    V.unavailable = nil
    original = original or { hidden = {}, extras = {}, empty = {}, scaled = {} }
    for frame, state in pairs(original.extras) do
        if not frame:IsShown() or extraID(frame) ~= state.id then releaseExtra(frame, state) end
    end
    if not fromNative and #extras > 0 and OpenBag and CloseBag then
        if reagent and not joinExtra(reagent, C.GetContainerNumSlots(reagent), combat) then return end
        if hasKeysBag() and not joinExtra(keyring, GetKeyRingSize(), combat) then return end
    end
    skin(host)
    for _, frame in ipairs(extras) do
        local id = frame:IsShown() and extraID(frame)
        if id then skin(frame, id) end
    end
    local settings = B.settings
    local groups, total, free = collect(settings)
    local columns = settings.columns
    if type(columns) ~= "number" or columns < V.columns.min or columns > V.columns.max then
        columns = math.max(10, math.ceil(total/12))
    else
        columns = math.floor(columns)
    end
    local y, labels, summaries = 90, 0, 0
    local rows, headings = 0, 0
    for _, group in ipairs(groups) do
        group.summary = settings.empty == "summary" and not dragging and group.free
        local slots = #group + (group.summary and 1 or 0)
        group.heading = group.title and (slots > 0 or settings.empty == "slots" or group.assignment ~= nil)
        if group.heading then headings = headings+1 end
        rows = rows + math.ceil(slots/columns)
    end
    local position = P.current()
    local extra = host:CalculateExtraHeight()
    if secret(extra) then return end
    local footer = (settings.sort and 12 or 16) + extra
    local showCount = settings.count and settings.empty == "slots"
    local hasControls = showCount or not settings.sort
    local factor = gridScale(settings.slotSize, position, columns, rows, y+headings*30+footer, hasControls)
    local step = math.floor(pitch*factor+0.5)
    local width = math.max(V.columns.min*pitch, columns*step) + 32
    footer = footer + (fitCurrencies(width) or 0)
    local x = 18 + (width-32-columns*step)/2
    original.width = width
    resize(cover.title, width-titleInsets, 32)
    if original.free ~= free or original.total ~= total then
        original.free, original.total = free, total
        cover.count:SetText(L.free:format(free, total))
    end
    shown(cover.count, showCount)
    shown(cover.sort, not settings.sort)
    local sortable = C.SortBags ~= nil and not I.sortBlocked
    if cover.sort:IsEnabled() ~= sortable then cover.sort:SetState(false, sortable) end
    if host.AddSlotsButton then
        if original.upgrade == nil then original.upgrade = host.AddSlotsButton:IsShown() end
        shown(host.AddSlotsButton, original.upgrade and not settings.hideUpgrade)
        place(host.AddSlotsButton, "TOPRIGHT", host, -16, -48)
    end
    fitSearch(width)
    original.missingIcon = nil
    for _, group in ipairs(groups) do
        if group.summary then
            summaries = summaries + 1
            local tile = cover.summaries[summaries] or W.CountSlot(cover)
            cover.summaries[summaries] = tile
            local side = math.floor(37*factor+0.5)
            resize(tile, side, side)
            tile:SetCount(group.free, L.openSlots:format(group.free))
            shown(tile, true)
            group.tile = tile
            group[#group+1] = tile
        end
        if group.heading then
            labels = labels + 1
            local label = cover.labels[labels] or W.InventoryHeading(cover)
            cover.labels[labels] = label
            place(label, "TOPLEFT", nil, 16, -y)
            label:SetBag(width-32, group.title, group.icon, group.assignment and 40)
            A.bind(label, group.assignment)
            if not group.icon then original.missingIcon = true end
            shown(label, true)
            y = y + 30
        end
        for n, button in ipairs(group) do
            local scale = button == group.tile and 1 or scaleSlot(button, factor)
            if scale then
                local left = x + ((n-1)%columns)*step
                local top = y + math.floor((n-1)/columns)*step
                place(button, "TOPLEFT", host, left/scale, -top/scale)
            end
        end
        y = y + math.ceil(#group/columns)*step
    end
    releaseSlots(false)
    for i = labels+1, #cover.labels do shown(cover.labels[i], false) end
    for i = summaries+1, #cover.summaries do shown(cover.summaries[i], false) end
    place(cover.footerRule, "TOPLEFT", nil, 16, -y-4)
    resize(cover.footerRule, width-32, 1)
    if not settings.sort then place(cover.sort, "TOPLEFT", nil, 16, -y-8) end
    -- Both clients reserve up to 168 units for coins. Give them a separate line on narrow grids.
    local stacked = hasControls and width < fullFooter
    local left = settings.sort and 16 or 60
    place(cover.count, "TOPLEFT", nil, left, -y-10)
    resize(cover.count, width-left-16-(stacked and 0 or 168), 26)
    local height = y + footer + (stacked and 30 or 0)
    if P.moved and not position then
        P.moved = nil
        original.refit = true
    end
    local oldWidth, oldHeight = host:GetWidth(), host:GetHeight()
    if secret(oldWidth) or secret(oldHeight) then return end
    if original.refit or oldHeight ~= height or oldWidth ~= width then
        original.refit = nil
        restoreScale(host, original)
        for frame, state in pairs(original.extras) do restoreScale(frame, state) end
        resize(host, width, height)
        -- Blizzard's global pass also moves containers outside this view.
        if combat then
            original.refitAfterCombat = true
        elseif not fromNative and UpdateContainerFrameAnchors then
            UpdateContainerFrameAnchors()
        end
    end
    fitGrid(width, height, position)
    if position then P.apply(position) end
    alignLayers()
    shown(cover.backdrop, true)
    shown(cover, true)
    highlightBag(focusedBag(CharacterReagentBag0Slot, reagent) or focusedBag(KeyRingButton, keyring))
end

local function safeDraw(update, arg)
    if drawing or B.failed then return end
    drawing = true
    local ok = E.Diagnostics.Call(B.name, "layout", "Draw", update, arg)
    drawing = nil
    if not ok then
        joining = nil
        V.unavailable = true
        E.Diagnostics.Fail(B)
        E.Redraw()
    end
end

local function schedule(artOnly)
    if not B.active or B.failed or drawing or not visibility(host) then return end
    if pending then
        if not artOnly then pending.update = draw end
        return
    end
    local token = { update = artOnly and refreshEmpty or draw }
    pending = token
    C_Timer.After(0, E.Diagnostics.Guard(B, "layout", "After", function()
        if pending ~= token then return end
        pending = nil
        safeDraw(token.update)
    end))
end

-- A bank can open and close during the one-frame delay, even without a keyring.
function V.cancelSort()
    if opening then opening.cancelled = true end
    B.Keyring.cancel()
end

local function opened()
    closing = nil
    -- Native cooldown and asynchronous item refreshes can paint the empty atlas again.
    E.Listen(observer, "BAG_UPDATE_COOLDOWN")
    E.Listen(observer, "ITEM_DATA_LOAD_RESULT")
    if not B.active then return end
    schedule()
    if not B.settings.sort or gamepad() or E.InventoryBusy() or I.busy() then return end
    local token = {}
    opening = token
    B.Keyring.arm(token)
    C_Timer.After(0, E.Diagnostics.Guard(B, "sort", "After", function()
        if opening ~= token or token.cancelled then return end
        opening = nil
        if B.active and B.settings.sort and host:IsVisible() and not gamepad() then
            if not I.sort(true) then B.Keyring.cancel() end
            if I.sortBlocked then cover.sort:SetState(false, false) end
        else
            B.Keyring.cancel()
        end
    end))
end

local function finishClose()
    if not closing or InCombatLockdown() then return end
    local ids = closing
    closing = nil
    if not B.active or host:IsShown() then return end
    for frame, id in pairs(ids) do
        if frame:IsShown() and frame:GetBagID() == id then CloseBag(id) end
    end
    -- Restore only after the native parents are hidden. Releasing a visible
    -- special bag would rebuild its Blizzard window for one frame.
    if not host:IsShown() then restore() end
end

local function closed()
    clearIndicators()
    B.Keyring.cancel()
    observer:UnregisterEvent("BAG_UPDATE_COOLDOWN")
    observer:UnregisterEvent("ITEM_DATA_LOAD_RESULT")
    opening, pending = nil, nil
    if not B.active then return end
    local paired = original and original.extras
    local ids = {}
    if paired then
        for frame, state in pairs(paired) do
            ids[frame] = state.id
            -- ToggleBackpack hides only the combined parent. Slots on the
            -- separate container stack otherwise keep rendering on their own.
            if visibility(frame) and (not InCombatLockdown() or canLayout(frame)) then
                local id = frame:GetBagID()
                if not secret(id) and id == state.id then
                    for _, button in frame:EnumerateValidItems() do shown(button, false) end
                end
            end
        end
    end
    -- Let ToggleAllBags count open containers before closing our paired frames.
    closing = ids
    if not InCombatLockdown() then C_Timer.After(0, finishClose) end
end

local function watchExtra(frame)
    if not frame.GetBagID or not frame.EnumerateValidItems then return end
    extras[#extras+1] = frame
    local watcher = CreateFrame("Frame", nil, frame)
    observer.watchers[#observer.watchers+1] = watcher
    watcher:Hide()
    watcher:SetScript("OnShow", function()
        if closing then closing[frame] = nil end
        if not B.active or joining or not accessible(frame) or not extraID(frame) or gamepad() then return end
        if host:IsShown() then schedule() return end
        if not OpenBackpack or InCombatLockdown() then return end
        -- Opening the backpack can itself queue a sort. Cancel both stages together.
        opening = opening or {}
        local token = opening
        C_Timer.After(0, function()
            if opening == token and B.active and frame:IsShown() and extraID(frame) and not host:IsShown()
                and not InCombatLockdown() and not gamepad() then OpenBackpack() end
        end)
    end)
    watcher:SetScript("OnHide", function()
        if not B.active or joining or not host:IsShown() then return end
        local state = original and original.extras[frame]
        if not state then return end
        clearIndicators(state.id)
        C_Timer.After(0, function()
            if not B.active or not host:IsShown() or InCombatLockdown() then return end
            if not shownExtra(state.id) and CloseBackpack and
                ((state.id == keyring and hasKeysBag()) or C.GetContainerNumSlots(state.id) > 0) then
                CloseBackpack()
            else
                schedule()
            end
        end)
    end)
end

-- Blizzard updates these from its own OnUpdate, sometimes after our queued work.
-- Post-hooks run before paint and stay inert when the view is closed or disabled.
local function watching()
    return B.active and original and not drawing and visibility(host) and not gamepad()
end

local function watchNative()
    if not hooksecurefunc then return end
    if accessible(BackpackTokenFrame) and BackpackTokenFrame.Update then
        if BackpackTokenFrame.SetIsCombinedInventory then
            -- The native manager sets the parent immediately before this call.
            hooksecurefunc(BackpackTokenFrame, "SetIsCombinedInventory", function()
                if original and original.currencies then safeDraw(releaseCurrencies) end
            end)
        end
        hooksecurefunc(BackpackTokenFrame, "Update", function()
            -- A balance change can replace the pooled buttons without resizing the bag.
            if watching() and original.width and (not InCombatLockdown() or unrestricted(host)) then
                safeDraw(fitCurrencies, original.width)
            end
        end)
    end
    -- Full close operations finish in the same frame. A backpack-only toggle
    -- still needs the deferred pass because other bags may be counted next.
    if CloseAllBags then hooksecurefunc("CloseAllBags", finishClose) end
    if ToggleAllBags then hooksecurefunc("ToggleAllBags", finishClose) end
    -- OnShow runs in the middle of generation. Apply the finished grid now,
    -- leaving any additional bag opens and sorting to the normal opening pass.
    if ContainerFrame_GenerateFrame then
        hooksecurefunc("ContainerFrame_GenerateFrame", function(frame)
            if frame == host and B.active and not gamepad() then safeDraw(draw, true) end
        end)
    end
    if host.UpdateSearchBox then
        hooksecurefunc(host, "UpdateSearchBox", function()
            if watching() and original.search and (not InCombatLockdown()
                or (unrestricted(host) and unrestricted(BagItemSearchBox))) then
                safeDraw(fitSearch, original.width)
            end
        end)
    end
    local function itemsUpdated(frame)
        if watching() and (frame == host or original.extras[frame]) and next(original.empty) then
            safeDraw(refreshEmpty, frame)
        end
    end
    if host.UpdateItems then hooksecurefunc(host, "UpdateItems", itemsUpdated) end
    for _, frame in ipairs(extras) do
        if frame.UpdateItems then hooksecurefunc(frame, "UpdateItems", itemsUpdated) end
    end
    if UpdateContainerFrameAnchors then
        hooksecurefunc("UpdateContainerFrameAnchors", function()
            if watching() then safeDraw(draw, true) end
        end)
    end
end

local function setup()
    host = ContainerFrameCombinedBags
    cover = makeCover()
    B.Money.attach(host.MoneyFrame, cover)
    observer = CreateFrame("Frame", nil, host)
    observer:Hide()
    observer:SetScript("OnShow", E.Diagnostics.Guard(B, "layout", "OnShow", opened))
    observer:SetScript("OnHide", E.Diagnostics.Guard(B, "layout", "OnHide", closed))
    observer:SetScript("OnEvent", E.Diagnostics.Guard(B, "layout", nil, function(_, event, source, action)
        if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
            if not secret(source) and source == B.name and (joining or
                (not secret(action) and type(action) == "string" and action:find("OpenBag", 1, true))) then
                openBlocked = true
            end
            return
        end
        if event == "BAG_SLOT_FLAGS_UPDATED" and B.settings.mode ~= "separate" then return end
        I.observe(event)
        if event == "PLAYER_MONEY" then B.Money.update() return end
        if event == "PLAYER_REGEN_DISABLED" then
            opening = nil
            P.stop()
            A.pause()
            return
        end
        if event == "PLAYER_REGEN_ENABLED" then
            deferOpen = nil
            if not host:IsShown() then finishClose() return end
            if original and original.refitAfterCombat then
                original.refit, original.refitAfterCombat = true, nil
            end
        end
        if event == "BAG_UPDATE_COOLDOWN" or event == "INVENTORY_SEARCH_UPDATE" or event == "ITEM_DATA_LOAD_RESULT" then
            if original and event == "ITEM_DATA_LOAD_RESULT" and original.missingIcon then
                schedule()
            elseif original and next(original.empty) then
                schedule(true)
            end
            return
        end
        if original and (event == "DISPLAY_SIZE_CHANGED" or event == "UI_SCALE_CHANGED") then
            original.refit = true
        end
        if event == "CURSOR_CHANGED" and (B.settings.empty == "slots" or dragging == holdingItem()) then return end
        schedule()
    end))
    cover:SetScript("OnSizeChanged", function() schedule() end)
    V.panel = cover
    observer.watchers = {}
    if CloseBag then
        local frames = ContainerFrameContainer and ContainerFrameContainer.ContainerFrames
        if frames then
            for _, frame in ipairs(frames) do watchExtra(frame) end
        elseif reagent and _G["ContainerFrame" .. (reagent+1)] then
            watchExtra(_G["ContainerFrame" .. (reagent+1)])
        end
    end
    watchBagSlot(CharacterReagentBag0Slot, reagent)
    watchBagSlot(KeyRingButton, keyring)
    watchNative()
end

function V.enable()
    if not observer then setup() end
    if not B.settings.sort then opening = nil end
    -- Reset and Undo replace the profiles. Never carry a queued sort or drag across them.
    if activeDB ~= E.db then
        activeDB, opening = E.db, nil
        P.stop()
    end
    local name = E.context.labels.character
    local title = B.name
    if name and name ~= "" then title = title .. " - " .. W.CharacterName(name, E.context.keys.class) end
    cover.title:SetText(title)
    if B.settings.mode ~= "separate" then A.close() end
    if not B.active then
        for _, event in ipairs({ "PLAYER_MONEY", "BAG_UPDATE_DELAYED", "CURSOR_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
            "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN",
            "BAG_CONTAINER_UPDATE", "BAG_SLOT_FLAGS_UPDATED", "INVENTORY_SEARCH_UPDATE", "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED" }) do E.Listen(observer, event) end
        -- Enabling the view over an open bag must never request a sort.
        observer:Show()
        for _, watcher in ipairs(observer.watchers) do watcher:Show() end
        B.active = true
    end
    B.Money.update()
    schedule()
end

function V.disable()
    B.Keyring.cancel()
    activeDB, deferOpen = nil, nil
    B.active, pending, opening, closing = false, nil, nil, nil
    if not observer then return end
    observer:UnregisterAllEvents()
    observer:Hide()
    for _, watcher in ipairs(observer.watchers) do watcher:Hide() end
    restore()
end
