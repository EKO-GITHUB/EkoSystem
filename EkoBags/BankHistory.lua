local _, B = ...
local E, C = EkoSystem, C_Container
local H = {}
B.BankHistory = H
local events, updates = CreateFrame("Frame"), CreateFrame("Frame")
local visit, enabled, hooked
local bank = Enum and Enum.BankType and Enum.BankType.Character
local bags = Enum and Enum.BagIndex
local interactions = Enum and Enum.PlayerInteractionType
-- Bound work even for corrupt SavedVariables or a bogus container size.
local maxCapacity = 4096

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

local function integer(value, minimum)
    return not secret(value) and type(value) == "number" and value >= minimum and value % 1 == 0
end

local function text(value)
    return not secret(value) and type(value) == "string" and value ~= ""
end

local function known(value, expected)
    return not secret(value) and value == expected
end

local function character()
    local guid = E.context and E.context.keys.character
    if not text(guid) then return end
    local ok, current = pcall(UnitGUID, "player")
    if ok and known(current, guid) then return guid end
end

-- Position is an ordinal across the entire display. Never retain a live
-- container ID, item location or button. The link only feeds the tooltip,
-- so a missing or unreadable one never rejects a stack.
local function valid(item)
    return not secret(item) and type(item) == "table" and integer(item.id, 1)
        and integer(item.count, 1) and integer(item.icon, 1) and text(item.name)
        and not secret(item.quality) and (item.quality == nil or integer(item.quality, 0))
end

function H.saved()
    local guid = character()
    local history = E.db.bankHistory
    if not guid or type(history) ~= "table" then return end
    local saved = history[guid]
    if type(saved) ~= "table" or not integer(saved.time, 1) or not integer(saved.tabs, 1)
        or type(saved.items) ~= "table" or #saved.items > maxCapacity then return end
    -- Older snapshots contain stacks in display order without free space.
    if saved.capacity ~= nil and (not integer(saved.capacity, 1) or saved.capacity > maxCapacity) then return end
    -- Older Forever saves included carried money. It has no bearing on the bank.
    if E.context.client == "Retail" and saved.copper ~= nil and not integer(saved.copper, 0) then return end
    if saved.sections ~= nil then
        if type(saved.sections) ~= "table" or #saved.sections ~= saved.tabs or saved.tabs > maxCapacity then return end
        local last = 0
        for i = 1, saved.tabs do
            local section = saved.sections[i]
            if type(section) ~= "table" or not integer(section.last, last+1)
                or (section.name ~= nil and not text(section.name)) then return end
            last = section.last
        end
        if last ~= saved.capacity then return end
    end
    local previous = 0
    for i = 1, #saved.items do
        local item = saved.items[i]
        if not valid(item) then return end
        if saved.capacity then
            if not integer(item.position, previous+1) or item.position > saved.capacity then return end
            previous = item.position
        end
    end
    return saved
end

-- Both clients share BankFrame with the account bank. Neither visibility
-- alone nor an interaction with an account-only banker grants access.
local function accessible(session)
    local combat = InCombatLockdown()
    if visit ~= session or not B.active or B.failed or session.db ~= E.db
        or secret(combat) or combat or E.InventoryCursor() ~= nil
        or not known(character(), session.guid) then return false end
    if secret(BankFrame) or not BankFrame or not known(BankFrame:IsForbidden(), false) or not known(BankFrame:IsVisible(), true)
        or not known(BankFrame:GetActiveBankType(), bank) then return false end
    local interacting = C_PlayerInteractionManager.IsInteractingWithNpcOfType
    local banker = interacting(interactions.Banker)
    if secret(banker) or type(banker) ~= "boolean"
        or (not banker and not known(interacting(interactions.CharacterBanker), true)) then return false end
    return known(C_Bank.CanViewBank(bank), true) and known(C_Bank.CanUseBank(bank), true)
        and known(C_Bank.FetchBankLockedReason(bank), nil)
end

-- Camelot can sell a bag position before the player equips a bag there.
-- Its base container and Retail's purchased tabs must always have capacity.
local function unusedBag(index)
    if index == 1 then return false end
    local location = ItemLocation:CreateFromBagAndSlot(bags.Characterbanktab, index)
    return known(C_Item.DoesItemExist(location), false)
end

local function readTab(session, items, id, index, offset, usesBags)
    local size = C.GetContainerNumSlots(id)
    if not integer(size, 0) or size + offset > maxCapacity then return end
    if size == 0 then return usesBags and unusedBag(index) and 0 end
    local free = C.GetContainerNumFreeSlots(id)
    if not integer(free, 0) or free > size then return end
    local before = #items
    for slot = 1, size do
        local info = C.GetContainerItemInfo(id, slot)
        if visit ~= session or secret(info) then return end
        local itemID = C.GetContainerItemID(id, slot)
        if visit ~= session or secret(itemID) then return end
        if info ~= nil then
            if type(info) ~= "table" or not known(info.isLocked, false) or not known(info.itemID, itemID) then return end
            local item = { id = itemID, count = info.stackCount, icon = info.iconFileID, name = info.itemName,
                position = offset + slot, quality = info.quality,
                link = text(info.hyperlink) and info.hyperlink or nil }
            if not valid(item) then
                if integer(itemID, 1) then session.waiting = itemID end
                return
            end
            items[#items+1] = item
        elseif itemID ~= nil then
            if integer(itemID, 1) then session.waiting = itemID end
            return
        end
    end
    -- A missing item record is not proof of an empty slot during a load.
    if #items - before == size - free then return size end
end

local function capture(session, opening)
    if not accessible(session) then return end
    local count = C_Bank.FetchNumPurchasedBankTabs(bank)
    local tabs = C_Bank.FetchPurchasedBankTabData(bank)
    if not integer(count, 1) or secret(tabs) or type(tabs) ~= "table" or #tabs ~= count then return end
    for key in pairs(tabs) do
        if not integer(key, 1) or key > count then return end
    end
    local history = session.db.bankHistory
    if history ~= nil and type(history) ~= "table" then return end
    local old = history and history[session.guid]
    if type(old) == "table" and integer(old.tabs, 1) and count < old.tabs then return end
    local usesBags = C_Bank.ShouldUsePlayerBagsInBank()
    if secret(usesBags) or type(usesBags) ~= "boolean" then return end
    local items, capacity = {}, 0
    local sections = not usesBags and {} or nil
    for index = 1, count do
        local tab = tabs[index]
        local id = bags["CharacterBankTab_" .. index]
        if not integer(id, 1) or secret(tab) or type(tab) ~= "table" or not known(tab.ID, id)
            or not known(tab.bankType, bank) then return end
        local size = readTab(session, items, id, index, capacity, usesBags)
        if not size then return end
        capacity = capacity + size
        if sections then
            sections[index] = { last = capacity, name = text(tab.name) and tab.name or nil }
        end
    end
    -- Opening can briefly expose full capacity with no contents. Wait for
    -- the opening pass or a real update before replacing an older snapshot.
    if opening and #items == 0 and old then return end
    local now = GetServerTime()
    if not integer(now, 1) or not accessible(session)
        or not known(C_Bank.FetchNumPurchasedBankTabs(bank), count) or visit ~= session then return end
    session.db.bankHistory = history or {}
    local balances = E.context.client == "Retail" and session.db.bagMoney
    local player = type(balances) == "table" and balances[session.guid]
    local copper = type(player) == "table" and integer(player.copper, 0) and player.copper or nil
    session.db.bankHistory[session.guid] = { time = now, tabs = count, items = items,
        capacity = capacity, sections = sections, copper = copper }
    return true
end

local function refresh(session, opening)
    if not session or visit ~= session or session.reading then return end
    session.reading, session.waiting = true, nil
    local ok, saved = pcall(capture, session, opening)
    session.reading = nil
    session.complete = ok and saved
    if session.complete then B.BankBrowser.refresh() end
end

local function schedule()
    local session = visit
    if not session or session.pending then return end
    session.pending = true
    C_Timer.After(0, function()
        session.pending = nil
        refresh(session)
    end)
end

local function finish()
    visit = nil
    updates:UnregisterAllEvents()
end

local function start()
    local guid = character()
    if not guid or not C_Bank or not integer(bank, 0) or not bags or not interactions then return end
    if not visit then
        visit = { db = E.db, guid = guid }
        for _, name in ipairs({ "BANK_TABS_CHANGED", "PLAYERBANKSLOTS_CHANGED", "BAG_CONTAINER_UPDATE",
            "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN",
            "BAG_UPDATE", "BAG_UPDATE_DELAYED", "ITEM_LOCK_CHANGED", "ITEM_UNLOCKED", "ITEM_DATA_LOAD_RESULT", "CURSOR_CHANGED" }) do
            E.Listen(updates, name)
        end
    end
    -- Either opening event can precede the native frame. Try the second
    -- signal immediately if the first one arrived too early.
    if not visit.complete then refresh(visit, true) end
    schedule()
end

updates:SetScript("OnEvent", function(_, event, id, success)
    if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        if secret(id) or id == B.name then finish() end
        return
    end
    if not visit or secret(id) then return end
    if event == "BANK_TABS_CHANGED" and id ~= bank then return end
    if event == "ITEM_DATA_LOAD_RESULT" and (not visit.waiting or id ~= visit.waiting or not known(success, true)) then return end
    if event == "BAG_UPDATE" or event == "ITEM_LOCK_CHANGED" or event == "ITEM_UNLOCKED" then
        if not integer(id, 1) or not integer(bags.CharacterBankTab_1, 1)
            or not integer(bags.CharacterBankTab_9, 1) or id < bags.CharacterBankTab_1 or id > bags.CharacterBankTab_9 then return end
    end
    -- Read bank mutations synchronously. A player can close the bank before
    -- BAG_UPDATE_DELAYED or a next-frame callback has a chance to run.
    refresh(visit)
end)

events:SetScript("OnEvent", function(_, event, kind)
    if event == "BANKFRAME_CLOSED" or event == "PLAYER_LEAVING_WORLD" then
        finish()
    elseif event == "BANKFRAME_OPENED" then
        start()
    elseif event == "PLAYER_REGEN_DISABLED" then
        B.BankBrowser.pause(true)
    elseif event == "PLAYER_REGEN_ENABLED" then
        B.BankBrowser.pause(false)
        refresh(visit)
    elseif secret(kind) or not interactions then
        finish()
    elseif kind == interactions.Banker or kind == interactions.CharacterBanker then
        if event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then start() else finish() end
    end
end)

local function watchTabs()
    if secret(BankFrame) or not BankFrame or not known(BankFrame:IsForbidden(), false) or not BankFrame.SetTab then return end
    hooksecurefunc(BankFrame, "SetTab", function()
        if visit then refresh(visit, true) schedule() end
    end)
    hooked = true
end

function H.enable()
    if visit and (visit.db ~= E.db or visit.guid ~= character()) then finish() end
    B.BankBrowser.refresh()
    if enabled then return end
    enabled = true
    B.BankBrowser.pause(false)
    E.Listen(events, "PLAYER_REGEN_DISABLED")
    E.Listen(events, "PLAYER_REGEN_ENABLED")
    if not E.Listen(events, "BANKFRAME_CLOSED") then return end
    E.Listen(events, "BANKFRAME_OPENED")
    E.Listen(events, "PLAYER_LEAVING_WORLD")
    if E.Listen(events, "PLAYER_INTERACTION_MANAGER_FRAME_HIDE") then
        E.Listen(events, "PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
    end
    -- Switching from account to character storage need not change any slot.
    if not hooked and hooksecurefunc then pcall(watchTabs) end
end

function H.disable()
    enabled = nil
    finish()
    events:UnregisterAllEvents()
    B.BankBrowser.pause(true)
end
