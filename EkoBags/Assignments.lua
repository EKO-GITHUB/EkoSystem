local _, B = ...
local E = EkoSystem
local W, L, C = E.Widgets, B.L, C_Container
local A = {}
B.Assignments = A
local panel, blocked

-- Only the item classes in Blizzard's Assign To menu. Never expose cleanup,
-- vendor exclusions or unrelated flags. Use the client's localized class names.
local categories = {}
for _, key in ipairs({ "ClassEquipment", "ClassConsumables", "ClassProfessionGoods",
    "ClassJunk", "ClassQuestItems", "ClassReagents" }) do
    local flag = Enum and Enum.BagSlotFlags and Enum.BagSlotFlags[key]
    local name = flag and BAG_FILTER_LABELS and BAG_FILTER_LABELS[flag]
    if name then categories[#categories+1] = { flag = flag, name = name } end
end

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

-- Keep the equipped bag's identity with the displayed choices. Two identical
-- bags can swap places without changing the name, capacity or icon.
local function read(id)
    local slot = C.ContainerIDToInventoryID(id)
    if secret(slot) or not slot then return end
    local location = ItemLocation:CreateFromEquipmentSlot(slot)
    local valid = location:IsValid()
    if secret(valid) or not valid then return end
    local allowed = ContainerFrame_CanContainerUseFilterMenu(id)
    if secret(allowed) or not allowed then return end
    local guid = C_Item.GetItemGUID(location)
    if secret(guid) or not guid then return end
    local bag = { id = id, guid = guid, values = {} }
    local names = {}
    for _, item in ipairs(categories) do
        local value = C.GetBagSlotFlag(id, item.flag)
        if secret(value) or type(value) ~= "boolean" then return end
        bag.values[item.flag] = value
        if value then names[#names+1] = item.name end
    end
    if #names > 0 then bag.summary = table.concat(names, LIST_DELIMITER or ", ") end
    return bag
end

function A.read(id)
    if not B.active or B.settings.mode ~= "separate" or #categories == 0 or not C.GetBagSlotFlag
        or not C.SetBagSlotFlag or not C.ContainerIDToInventoryID or not ContainerFrame_CanContainerUseFilterMenu
        or not ItemLocation or not ItemLocation.CreateFromEquipmentSlot or not C_Item or not C_Item.GetItemGUID then return end
    local ok, bag = pcall(read, id)
    if ok then return bag end
end

function A.close()
    if panel then panel:Hide() end
end

function A.pause()
    A.close()
    for _, label in ipairs(B.View.panel.labels) do
        if label.assign then label.assign:SetState(label.assign.selected, false) end
    end
end

function A.block()
    if blocked then return end
    blocked = true
    A.pause()
    W.Message(B.name, L.assign .. "  /  " .. E.L.unavailable)
end

local function same(a, b)
    return a and b and a.id == b.id and a.guid == b.guid
end

local function bagTitle(button)
    local name = button:GetParent().bagTitle
    local number = L.bag:format(button.bag.id)
    return name == number and number or number .. "  ·  " .. name
end

local function describe(button)
    local bag = button.bag
    if not bag then return end
    local hint = blocked and E.L.unavailable or InCombatLockdown() and E.L.locked or bag.summary or L.assignNote
    W.ShowTooltip(button, L.assign .. "  /  " .. bagTitle(button), hint)
end

local function showState(button, bag)
    button.bag = bag
    button:SetState(bag.summary ~= nil, not blocked and not InCombatLockdown())
    if GameTooltip and GameTooltip:IsShown() and GameTooltip:IsOwned(button) then describe(button) end
    if not panel or panel.owner ~= button then return end
    panel.bag:SetBag(488, bagTitle(button), button:GetParent().bagIcon)
    for _, row in ipairs(panel.rows) do row.toggle:SetValue(bag.values[row.flag], true) end
    panel.note:SetText(L.assignNote)
end

local function current(button)
    if blocked or InCombatLockdown() or not button or not button:IsVisible() or not button.bag then return end
    local cursor = GetCursorInfo()
    if secret(cursor) or cursor then return end
    local bag = A.read(button.bag.id)
    if same(bag, button.bag) then return bag end
end

local function change(flag, value)
    local button = panel.owner
    local bag = current(button)
    if not bag then A.close() return end
    if bag.values[flag] ~= button.bag.values[flag] or bag.values[flag] == value then
        showState(button, bag)
        return
    end
    local ok = E.Diagnostics.Call(B.name, "assign", "SetBagSlotFlag", C.SetBagSlotFlag, bag.id, flag, value)
    if blocked then return end
    if not ok then A.block() return end
    -- The setter has no return value. Only use confirmed state, and refresh
    -- again on BAG_SLOT_FLAGS_UPDATED if the game applies the change later.
    local after = current(button)
    if not after then A.close() return end
    showState(button, after)
    if after.values[flag] ~= value then
        panel.note:SetText(L.assignFailed)
        return
    end
    local manager = ContainerFrameSettingsManager
    if manager and manager.SetFilterFlag then pcall(manager.SetFilterFlag, manager, bag.id, flag, value) end
end

local function build()
    local bottom = 98 + 44 * #categories
    local f = W.Panel("EkoBagsAssignments", 520, bottom + 80, L.assign, B.icon)
    f.bag = W.InventoryHeading(f)
    f.bag:SetPoint("TOPLEFT", 16, -58)
    f.rows = {}
    for i, item in ipairs(categories) do
        local y, flag = 98 + (i-1)*44, item.flag
        local row = W.GroupRow(f, 16, y, 488, 44, i > 1)
        W.Label(row, 16, 0, 316, 44):SetText(item.name)
        row.toggle = W.Switch(row, 348, 6, function(value) change(flag, value) end)
        row.flag = flag
        f.rows[i] = row
    end
    f.note = W.Label(f, 20, bottom+4, 480, 70, W.font.small, W.muted)
    f.onClose = function() f.owner = nil end
    return f
end

local function open(button)
    local bag = current(button)
    if not bag then return end
    W.HideTooltip(button)
    panel = panel or build()
    panel.owner = button
    showState(button, bag)
    panel:Show()
    W.FocusWindow(panel)
end

-- Heading frames are pooled and can represent a different bag after any layout pass.
function A.bind(label, bag)
    local button = label.assign
    if not button and not bag then return end
    if not button then
        button = W.Action(label, 0, 0, 32, 28, "sliders", nil, open, "ghost")
        button:ClearAllPoints()
        button:SetPoint("RIGHT")
        button:HookScript("OnEnter", describe)
        button:HookScript("OnLeave", W.HideTooltip)
        -- Combat disables the button, which still reports the press.
        button:HookScript("OnMouseDown", function(_, key)
            if not blocked and not secret(key) and key == "LeftButton" then B.View.locked(E.L.locked) end
        end)
        button:HookScript("OnHide", function(self)
            W.HideTooltip(self)
            if panel and panel.owner == self then A.close() end
        end)
        label.assign = button
    end
    if panel and panel.owner == button and not same(button.bag, bag) then A.close() end
    if not bag then
        button.bag = nil
        button:Hide()
        return
    end
    showState(button, bag)
    button:Show()
end
