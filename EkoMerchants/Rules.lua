local _, B = ...
local E = EkoSystem
local R = { revision = 0 }
B.Rules = R

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

local function validID(id)
    return not secret(id) and type(id) == "number" and id > 0 and id % 1 == 0
end

-- Reads never create SavedVariables. Reset and Undo can replace the whole root.
function R.ensure()
    if not E.Profiles.supported(EkoBagsDB) then error(E.L.versionError) end
    EkoBagsDB = EkoBagsDB or { version = 1 }
    EkoBagsDB.keep = EkoBagsDB.keep or {}
    EkoBagsDB.sell = EkoBagsDB.sell or {}
    return EkoBagsDB
end

function R.get(id)
    local db = EkoBagsDB
    if not db or not validID(id) then return end
    if db.keep and db.keep[id] then return "keep" end
    if db.sell and db.sell[id] then return "sell" end
end

function R.isJunk(id, quality)
    if not validID(id) or secret(quality) then return false end
    local rule = R.get(id)
    return rule == "sell" or (rule ~= "keep" and quality == 0)
end

function R.list(rule)
    local items = {}
    for id, name in pairs(EkoBagsDB and EkoBagsDB[rule] or {}) do
        if R.get(id) == rule then
            items[#items+1] = { id = id, name = type(name) == "string" and name or "#" .. id, rule = rule }
        end
    end
    return items
end

local function writable()
    return B.settings and not B.failed and not InCombatLockdown() and E.Profiles.supported(EkoBagsDB)
end

-- A refused mark also returns whether the item is known to have no vendor price.
function R.set(id, name, rule)
    if not validID(id) or secret(name) or secret(rule) or (rule ~= nil and rule ~= "keep" and rule ~= "sell")
        or not writable() then return false end
    if rule == "sell" then
        local allowed, unpriced = B.Inventory.canMark(id)
        if not allowed then return false, unpriced end
    end
    local db = EkoBagsDB
    local progress = db and type(db.junkVisits) == "table" and db.junkVisits[id] or nil
    -- A pickup alone can be forgotten. It has no durable state to restore,
    -- so leave the previous Undo available and avoid creating empty lists.
    if not rule and not R.get(id) and not progress then
        if not B.Learning.ignore(id) then return false end
        R.revision = R.revision + 1
        B.Merchant.RulesChanged()
        return true
    end
    db = R.ensure()
    if type(name) ~= "string" or name == "" then name = "#" .. id end
    local oldKeep, oldSell = db.keep[id], db.sell[id]
    local function write(keep, sell, visits)
        B.Learning.ignore(id)
        B.Learning.setCount(db, id, visits)
        db.keep[id], db.sell[id] = keep, sell
        R.revision = R.revision + 1
        B.Merchant.RulesChanged()
    end
    E.undo = function() write(oldKeep, oldSell, progress) end
    write(rule == "keep" and name or nil, rule == "sell" and name or nil)
    E.Redraw()
    return true
end

function R.reset(id, label)
    if not R.set(id, label, nil) then return false end
    if type(label) ~= "string" or label == "" then label = "#" .. id end
    E.Widgets.Message(B.name, B.L.itemReset:format(label))
    return true
end

function R.toggle(id, quality, name)
    if not validID(id) or secret(quality) or type(quality) ~= "number" or quality < 0
        or not writable() then return false end
    local rule = "sell"
    if R.isJunk(id, quality) then
        if not R.get(id) then
            local allowed, unpriced = B.Inventory.canMark(id)
            if not allowed then return false, unpriced end
        end
        -- Clearing Sell alone would immediately put a gray item back on the sale list.
        rule = quality == 0 and "keep" or nil
    end
    return R.set(id, name, rule)
end
