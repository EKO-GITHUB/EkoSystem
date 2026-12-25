-- A spellbook with printed ranks, action slots and one cursor. The client
-- fires CURSOR_CHANGED for addon pickups too, and returns copies of a profile.
local function make(s)
    local g = s.env
    local book = { now = 0, timers = {}, scans = 0, spells = {}, items = {}, slots = {}, profile = {},
        requests = {}, placed = {}, saves = 0, gamepad = 0, byName = {} }
    s.combat = false
    g.issecretvalue = function(value) return book.secret ~= nil and value == book.secret end
    g.C_Timer.NewTimer = function(seconds, fn)
        local timer = { at = book.now+seconds, fn = fn }
        function timer:Cancel() self.cancelled = true end
        table.insert(book.timers, timer)
        return timer
    end
    g.Enum.SpellBookItemType = { None = 0, Spell = 1, FutureSpell = 2, PetAction = 3, Flyout = 4 }
    g.Enum.SpellBookSpellBank = { Player = 0, Pet = 1 }
    g.Enum.ClickBindingType = { None = 0, Spell = 1, Macro = 2, Interaction = 3, PetAction = 4 }

    -- Two skill lines, so the offset of the second one matters.
    local function split() return math.floor(#book.items/2) end
    g.C_SpellBook = {
        GetNumSpellBookSkillLines = function() book.scans = book.scans+1 return 2 end,
        GetSpellBookSkillLineInfo = function(line)
            if line == 1 then return { itemIndexOffset = 0, numSpellBookItems = split() } end
            return { itemIndexOffset = split(), numSpellBookItems = #book.items-split() }
        end,
        GetSpellBookItemInfo = function(index, bank)
            assert(bank == 0)
            local item = book.items[index]
            local spell = book.spells[item.spellID]
            local copy = { itemType = 1, actionID = item.spellID, name = spell.name, subName = spell.loaded and spell.text or "",
                isPassive = false, isOffSpec = false }
            for key, value in pairs(item) do copy[key] = value end
            return copy
        end,
    }
    local function field(key)
        return function(id) return book.spells[id] and book.spells[id][key] end
    end
    g.C_Spell = {
        GetSpellName = field("name"),
        GetSpellSubtext = function(id)
            local spell = book.spells[id]
            return spell and (spell.loaded and spell.text or "")
        end,
        IsSpellDataCached = field("loaded"),
        RequestLoadSpellData = function(id) table.insert(book.requests, id) end,
        GetSpellIDForSpellIdentifier = function(name) return book.byName[name] end,
        PickupSpell = function(id)
            if book.onPickup then book.onPickup(id) end
            book.hold("spell", 1, 0, id, id)
        end,
    }

    function book.hold(...)
        if not book.cursor and select("#", ...) == 0 then return end
        book.cursor = select("#", ...) > 0 and { ... } or nil
        s.fire("CURSOR_CHANGED", book.cursor == nil)
    end
    g.GetCursorInfo = function()
        if book.cursor then return unpack(book.cursor, 1, 5) end
    end
    g.ClearCursor = function() book.hold() end
    g.GetActionInfo = function(slot)
        if book.slots[slot] then return unpack(book.slots[slot], 1, 3) end
    end
    g.PlaceAction = function(slot)
        if book.onPlace then book.onPlace(slot) end
        if book.locked == slot or not book.cursor then return end
        local old = book.slots[slot]
        table.insert(book.placed, slot)
        book.slots[slot] = { "spell", book.cursor[4], "spell" }
        if old then book.hold(old[1], 1, 0, old[2], old[2]) else book.hold() end
    end
    g.C_GamepadUI = {
        GetFirstGamepadActionStorageSlotIndex = function() return 181 end,
        IsValidGamepadActionStorageSlotIndex = function(slot) return slot > 180 and slot <= 180+book.gamepad end,
    }
    local function copy(profile)
        local result = {}
        for i, binding in ipairs(profile) do
            result[i] = {}
            for key, value in pairs(binding) do result[i][key] = value end
        end
        return result
    end
    g.C_ClickBindings = {
        GetProfileInfo = function() return copy(book.profile) end,
        SetProfileByInfo = function(profile)
            if book.onSave then book.onSave() end
            book.saves = book.saves+1
            if not book.ignoreSave then book.profile = copy(profile) end
        end,
    }

    function book.define(id, name, text, loaded)
        book.spells[id] = { name = name, text = text or "", loaded = loaded ~= false }
    end
    function book.learn(id, name, text, fields)
        book.define(id, name, text)
        local item = { spellID = id }
        for key, value in pairs(fields or {}) do item[key] = value end
        table.insert(book.items, item)
    end
    function book.forget(...)
        for _, id in ipairs({ ... }) do
            for i = #book.items, 1, -1 do
                if book.items[i].spellID == id then table.remove(book.items, i) end
            end
        end
    end
    function book.put(slot, id, kind, subType) book.slots[slot] = { kind or "spell", id, subType or "spell" } end
    function book.bind(id, button, modifiers, kind)
        table.insert(book.profile, { type = kind or 1, actionID = id, button = button, modifiers = modifiers or 0 })
    end
    function book.at(slot) return book.slots[slot] and book.slots[slot][2] end
    function book.pending()
        local count = 0
        for _, timer in ipairs(book.timers) do if not timer.cancelled then count = count+1 end end
        return count
    end
    function book.advance(seconds)
        book.now = book.now+seconds
        local due = {}
        for i = #book.timers, 1, -1 do
            local timer = book.timers[i]
            if timer.cancelled or timer.at <= book.now then
                table.remove(book.timers, i)
                if not timer.cancelled then table.insert(due, timer) end
            end
        end
        for _, timer in ipairs(due) do timer.fn() end
    end
    -- The burst a trainer visit or a talent change sends, then the wait.
    function book.changed()
        s.fire("SPELLS_CHANGED")
        book.advance(1)
    end
    function book.load(enable)
        local E = s.load(true)
        local T = s.loadAddon("EkoTools")
        s.fire("PLAYER_LOGIN")
        if enable then
            E.Edit(T, "account", "spellRanks", true)
            book.advance(0)
        end
        return E, T
    end
    -- Everything above these ranks counts as learned since the last check.
    function book.before(...)
        local entry = { buttons = {}, clicks = {} }
        for _, id in ipairs({ ... }) do entry.buttons[id], entry.clicks[id] = true, true end
        g.EkoUIDB.spellRanks = { ["Player-1"] = entry }
    end
    function book.saved(half, guid)
        local ids = {}
        for id in pairs(g.EkoUIDB.spellRanks[guid or "Player-1"][half]) do ids[#ids+1] = id end
        table.sort(ids)
        return table.concat(ids, ",")
    end
    -- A fresh session with the saved settings, the same bars and spells.
    function book.reload(newClient, prepare)
        local function clone(value)
            if type(value) ~= "table" then return value end
            local result = {}
            for key, field in pairs(value) do result[key] = clone(field) end
            return result
        end
        local state = newClient()
        local other = make(state)
        for _, key in ipairs({ "spells", "items", "slots", "profile", "byName" }) do other[key] = clone(book[key]) end
        state.env.EkoUIDB = clone(g.EkoUIDB)
        if prepare then prepare(state.env, other, state) end
        local E, T = other.load()
        return state, other, E, T
    end
    return book
end

return make
