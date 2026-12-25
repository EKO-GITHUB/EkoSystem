local _, T = ...
local E, L = EkoSystem, T.L
local W, read, secret = E.Widgets, T.read, T.secret
local events = CreateFrame("Frame")
T.rankEvents = events
-- Gamepad storage follows the normal bars. The limit only ends the walk if a
-- client never reports an invalid slot.
local lastSlot, limit = 180, 1000
-- Buttons and click bindings fail separately, each for the rest of the session.
local operations = { PickupSpell = "buttons", PlaceAction = "buttons", ClearCursor = "buttons", SetProfileByInfo = "clicks" }
local stopped, requested, answered, missing = {}, {}, {}, {}
local timer, blocked, calling, upgrade

local function plain(value)
    return type(value) == "table" and not (issecrettable and issecrettable(value))
end

local function readable(value, keys)
    if not plain(value) then return false end
    for _, key in ipairs(keys) do
        if secret(value[key]) then return false end
    end
    return true
end

local function cancel()
    if timer then timer:Cancel() end
    timer = nil
    events:UnregisterEvent("PLAYER_REGEN_ENABLED")
    events:UnregisterEvent("CURSOR_CHANGED")
end

local function disable()
    T.ranksActive = false
    missing, upgrade = {}, nil
    cancel()
    events:UnregisterAllEvents()
end

local function suspend()
    blocked = true
    disable()
end

local function stop(half)
    stopped[half], T.ranksStopped = true, true
    if stopped.buttons and stopped.clicks then suspend() end
end

local function call(operation, fn, ...)
    calling = operations[operation]
    local ok = E.Diagnostics.Call(T.name, "spellRanks", operation, fn, ...)
    calling = nil
    if not ok then stop(operations[operation]) end
end

-- Which half a blocked action belongs to, if it is ours.
function T.RankAction(action)
    if calling then return calling end
    if secret(action) or type(action) ~= "string" then return end
    for name, half in pairs(operations) do
        if action:find(name, 1, true) then return half end
    end
end

-- nil when empty, the ID of a carried spell, false for anything else.
local function cursor()
    local ok, kind, _, _, id = pcall(GetCursorInfo)
    if not ok or secret(kind) then return false end
    if kind == "spell" and T.number(id) then return id end
    if kind ~= nil then return false end
end

-- Combat locks the bars. Whatever the player is carrying stays theirs.
local function ready()
    local event = InCombatLockdown() and "PLAYER_REGEN_ENABLED" or cursor() ~= nil and "CURSOR_CHANGED"
    if event then E.Listen(events, event) end
    return not event
end

-- The number and text printed on a spell. nil without a rank, false while the
-- text is loading. Plenty of spells never have one, so ask once and accept
-- the first answer.
local function printed(id, text)
    if type(text) ~= "string" or text == "" then text = read(C_Spell.GetSpellSubtext, id) end
    if type(text) == "string" and text ~= "" then return tonumber(text:match("%d+")), text end
    if answered[id] or read(C_Spell.IsSpellDataCached, id) == true then return end
    missing[id] = true
    E.Listen(events, "SPELL_TEXT_UPDATE")
    if not requested[id] then
        requested[id] = true
        read(C_Spell.RequestLoadSpellData, id)
    end
    return false
end

local itemKeys = { "itemType", "spellID", "actionID", "name", "subName", "isPassive", "isOffSpec" }
local function knownSpells()
    local known, seen = {}, {}
    local lines = read(C_SpellBook.GetNumSpellBookSkillLines)
    for line = 1, T.number(lines) and lines or 0 do
        local info = read(C_SpellBook.GetSpellBookSkillLineInfo, line)
        local first, count = 0, 0
        if plain(info) and T.number(info.itemIndexOffset) and T.number(info.numSpellBookItems) then
            first, count = info.itemIndexOffset, info.numSpellBookItems
        end
        for index = first+1, first+count do
            local item = read(C_SpellBook.GetSpellBookItemInfo, index, Enum.SpellBookSpellBank.Player)
            if readable(item, itemKeys) and item.itemType == Enum.SpellBookItemType.Spell and not item.isPassive
                and not item.isOffSpec and T.number(item.spellID) and type(item.name) == "string" and not seen[item.spellID] then
                seen[item.spellID] = true
                known[item.name] = known[item.name] or {}
                table.insert(known[item.name], { name = item.name, id = item.spellID, text = item.subName,
                    base = T.number(item.actionID) and item.actionID or item.spellID })
            end
        end
    end
    return known
end

-- Forever links some rank chains wrongly, so compare only the printed numbers.
-- Wait until every rank of the spell can be read.
local function highest(ranks)
    if ranks.best then return ranks.top, ranks.best, ranks.loading end
    ranks.top, ranks.best = 0, {}
    for _, spell in ipairs(ranks) do
        local rank, text = printed(spell.id, spell.text)
        if rank == false then
            ranks.loading = true
        elseif rank and rank >= ranks.top then
            if rank > ranks.top then ranks.top, ranks.best = rank, {} end
            spell.text = text
            table.insert(ranks.best, spell)
        end
    end
    return ranks.top, ranks.best, ranks.loading
end

-- The highest known spells of that name if they outrank this one. The second
-- result is true while a text is loading.
local function above(known, id)
    local name = read(C_Spell.GetSpellName, id)
    local ranks = type(name) == "string" and known[name]
    if not ranks or #ranks == 1 and (ranks[1].id == id or ranks[1].base == id) then return end
    local current, top, best, loading = printed(id), highest(ranks)
    if current == false or loading then return nil, true end
    if current and current < top then return best end
end

local function higher(known, id)
    local best, loading = above(known, id)
    if not best or #best == 1 then return best and best[1], loading end
    -- Two spells can share a name and rank. Take the one WoW casts by name.
    local preferred = read(C_Spell.GetSpellIDForSpellIdentifier, best[1].name)
    for _, spell in ipairs(best) do
        if spell.id == preferred then return spell end
    end
end

-- The highest ranks at the last complete check, by character. Reset all and
-- Undo swap E.db, so never keep a reference.
local function character()
    return E.context and E.context.keys.character
end

local function savedRanks()
    local id = character()
    if not id then return end
    if type(E.db.spellRanks) ~= "table" then E.db.spellRanks = {} end
    local all = E.db.spellRanks
    if type(all[id]) ~= "table" then all[id] = {} end
    return all[id]
end

function T.ForgetRanks()
    local id, all = character(), E.db.spellRanks
    if id and type(all) == "table" then all[id] = nil end
end

-- An older entry stays until a higher rank of it is known. Another
-- specialization or a short spellbook at login must not forget it.
local function remember(known, old)
    local set = {}
    local function keep(id)
        if not set[id] and T.number(id) and not above(known, id) then set[id] = true end
    end
    for _, ranks in pairs(known) do
        local best, loading = ranks, nil
        if #ranks > 1 then _, best, loading = highest(ranks) end
        for _, spell in ipairs(loading and {} or best) do
            -- A button or binding can report either one.
            set[spell.id] = true
            keep(spell.base)
        end
    end
    for id in pairs(old or {}) do keep(id) end
    return set
end

-- Only plain spells. Macros, items, flyouts and the assisted combat button stay.
local function spellIn(slot)
    local ok, kind, id, subType = pcall(GetActionInfo, slot)
    if ok and not secret(kind) and not secret(subType) and kind == "spell" and subType ~= "assistedcombat"
        and T.number(id) then return id end
end

local function slots()
    local list = {}
    for slot = 1, lastSlot do list[slot] = slot end
    local gamepad = C_GamepadUI or {}
    local first = read(gamepad.GetFirstGamepadActionStorageSlotIndex)
    if not T.number(first) then return list end
    for slot = math.max(first, lastSlot+1), limit do
        if read(gamepad.IsValidGamepadActionStorageSlotIndex, slot) ~= true then break end
        list[#list+1] = slot
    end
    return list
end

-- The same steps as a drag from the spellbook. Another listener can change the
-- cursor or the slot in between.
local function place(slot, id, spell)
    call("PickupSpell", C_Spell.PickupSpell, spell.id)
    if not stopped.buttons and cursor() == spell.id and spellIn(slot) == id then
        call("PlaceAction", PlaceAction, slot)
    end
    call("ClearCursor", ClearCursor)
    return spellIn(slot) == spell.id
end

-- Each half returns true after a complete check, false when it cannot check now
-- and nil while combat or the cursor holds it up.
local moves = {}
function moves.buttons(find, report)
    for _, slot in ipairs(slots()) do
        if stopped.buttons then return false end
        local id = spellIn(slot)
        local spell = id and find(id)
        if spell then
            if not ready() then return end
            if place(slot, id, spell) then report(spell) end
        end
    end
    return not stopped.buttons
end

local bindingKeys = { "type", "actionID", "button", "modifiers" }
local function clickProfile()
    local profile = read(C_ClickBindings.GetProfileInfo)
    if not plain(profile) then return end
    for _, binding in ipairs(profile) do
        if not readable(binding, bindingKeys) then return end
    end
    return profile
end

local function click(binding)
    return tostring(binding.button) .. "/" .. tostring(binding.modifiers)
end

function moves.clicks(find, report)
    if not C_ClickBindings or not C_ClickBindings.SetProfileByInfo or not Enum.ClickBindingType then return true end
    -- The open Click Casting window has its own copy and would save over ours.
    local shown = ClickBindingFrame and read(ClickBindingFrame.IsShown, ClickBindingFrame) ~= false
    local profile, moved = not stopped.clicks and not shown and clickProfile(), {}
    if not profile then return false end
    for _, binding in ipairs(profile) do
        local spell = binding.type == Enum.ClickBindingType.Spell and T.number(binding.actionID) and find(binding.actionID)
        if spell then
            binding.actionID = spell.base
            moved[click(binding)] = spell
        end
    end
    if next(moved) == nil then return true end
    if not ready() then return end
    call("SetProfileByInfo", C_ClickBindings.SetProfileByInfo, profile)
    for _, binding in ipairs(clickProfile() or {}) do
        local spell = moved[click(binding)]
        if spell and binding.actionID == spell.base then report(spell) end
    end
    return not stopped.clicks
end

local function scan()
    if not ready() then return end
    local saved = savedRanks()
    if not saved then upgrade = nil return end
    missing = {}
    local all, known, names = upgrade, knownSpells(), {}
    local function report(spell)
        if spell.moved then return end
        spell.moved = true
        names[#names+1] = spell.name .. " (" .. spell.text .. ")"
    end
    for _, half in ipairs({ "buttons", "clicks" }) do
        local set, asked, waiting = type(saved[half]) == "table" and saved[half] or nil, all and all[half], {}
        local done = moves[half](function(id)
            local any = asked == true or asked and asked[id]
            if not any and not (set and set[id]) then return end
            local spell, loading = higher(known, id)
            if any and loading then waiting[id] = true end
            -- A target in the set was known before. The last spellbook just
            -- did not list it.
            if spell and (any or not set[spell.id]) then return spell end
        end, report)
        if done then saved[half] = remember(known, set) end
        if asked and done ~= nil then
            -- Afterwards wait only for the spells whose text is still loading.
            all[half] = done and next(waiting) and waiting or nil
            all.skipped = all.skipped or not done
        end
    end
    if next(missing) == nil then events:UnregisterEvent("SPELL_TEXT_UPDATE") end
    if #names > 0 then W.Message(T.name, L.ranksMoved:format(table.concat(names, ", "))) end
    if not all then return end
    all.moved = all.moved or #names > 0
    if all.buttons or all.clicks then return end
    upgrade = nil
    if not all.moved then W.Message(T.name, all.skipped and E.L.unavailable or L.ranksNone) end
end

local run = E.Diagnostics.Guard(T, "spellRanks", "Timer", function()
    timer = nil
    if T.ranksActive then scan() end
end, suspend)

-- Learning a spell sends a burst of events. Scan once after the last one.
local function schedule(delay)
    cancel()
    timer = C_Timer.NewTimer(delay, run)
end

local function onEvent(_, event, first, action)
    if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        local half = not secret(first) and first == T.name and T.RankAction(action)
        if half then stop(half) end
    elseif event == "PLAYER_LEAVING_WORLD" then
        upgrade = nil
        cancel()
    elseif event == "SPELL_TEXT_UPDATE" then
        if secret(first) or not missing[first] then return end
        missing[first], answered[first] = nil, true
        schedule(1)
    elseif event ~= "CURSOR_CHANGED" or cursor() == nil then
        schedule(1)
    end
end

local function available()
    local book, spell = C_SpellBook, C_Spell
    return not blocked and book and book.GetNumSpellBookSkillLines and book.GetSpellBookSkillLineInfo
        and book.GetSpellBookItemInfo and Enum.SpellBookItemType and Enum.SpellBookSpellBank
        and spell and spell.GetSpellName and spell.GetSpellSubtext and spell.PickupSpell
        and GetActionInfo and PlaceAction and GetCursorInfo and ClearCursor and C_Timer and C_Timer.NewTimer
end

function T.SetRanks(enabled)
    T.ranksEnabled = enabled
    if not enabled or not available() then return disable() end
    if T.ranksActive then return end
    events:SetScript("OnEvent", E.Diagnostics.Guard(T, "spellRanks", nil, onEvent, suspend))
    for _, event in ipairs({ "SPELLS_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE", "PLAYER_ENTERING_WORLD",
        "PLAYER_LEAVING_WORLD", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
        if not E.Listen(events, event) then return disable() end
    end
    T.ranksActive = true
    -- The next frame. At login the events that follow push it back.
    schedule(0)
end

-- The settings button moves every lower rank once, even one placed on purpose.
function T.UpgradeRanks()
    if not T.ranksActive or not character() then return W.Message(T.name, E.L.unavailable) end
    upgrade = { buttons = true, clicks = true }
    cancel()
    run()
end
