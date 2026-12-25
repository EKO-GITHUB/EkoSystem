local _, E = ...
local L = E.L
local Profiles = {}
E.Profiles = Profiles
Profiles.order = { "account", "role", "class", "spec", "character", "slot", "build" }
local scopes = {}
function Profiles.configure(module)
    scopes[module.name] = module.scopes or Profiles.order
end

function Profiles.allows(module, scope)
    for _, allowed in ipairs(scopes[module] or Profiles.order) do
        if allowed == scope then return true end
    end
    return false
end

Profiles.roles = { "auto", "TANK", "HEALER", "DAMAGER" }

-- A client can expose a function even when its data is unavailable for this character.
local function query(fn, ...)
    if not fn then return end
    local ok, a, b, _, _, role = pcall(fn, ...)
    if ok then return a, b, role end
end

local function positive(id)
    return type(id) == "number" and id > 0
end

-- The second return is a surname on Forever and a realm on Retail.
local function characterName(forever)
    local first, second = UnitName("player")
    if issecretvalue and (issecretvalue(first) or issecretvalue(second)) then return end
    if not forever or not first or not second or second == "" then return first end
    local formatName = NameUtil and NameUtil.GetFullNameWithoutRealm
    return query(formatName, first, second) or (first .. " " .. second)
end

function Profiles.capture()
    local specAPI, talents = C_SpecializationInfo or {}, C_ClassTalents or {}
    local forever = WOW_PROJECT_CAMELOT ~= nil and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT
    local className, class = UnitClass("player")
    local guid = UnitGUID("player")
    if issecretvalue and issecretvalue(guid) then guid = nil end
    local ctx = {
        client = forever and "Forever" or "Retail",
        keys = { account = "account", character = guid, class = class },
        labels = { account = L.account, character = characterName(forever), class = className },
        slotTitle = forever and L.slot or L.loadout,
    }
    local index = query(specAPI.GetSpecialization)
    local spec, name, role
    if positive(index) then
        spec, name, role = query(specAPI.GetSpecializationInfo, index)
    end
    if positive(spec) then
        ctx.keys.spec = class .. "/" .. spec
        ctx.labels.spec = name or tostring(spec)
        if role == "TANK" or role == "DAMAGER" or role == "HEALER" then ctx.role = role end
    end

    local config
    if forever then
        local group = query(specAPI.GetActiveSpecGroup)
        if guid and positive(group) then
            ctx.keys.slot = guid .. "/group/" .. group
            ctx.labels.slot = L.slot .. " " .. group
            config = query(specAPI.GetCombatConfigIDForSpecGroup, group)
        end
    elseif guid and ctx.keys.spec then
        local saved = query(talents.GetLastSelectedSavedConfigID, spec)
        if positive(saved) then
            ctx.keys.slot = guid .. "/loadout/" .. spec .. "/" .. saved
            local info = query(C_Traits and C_Traits.GetConfigInfo, saved)
            ctx.labels.slot = (info and info.name) or (L.loadout .. " " .. saved)
        end
    end
    config = config or query(talents.GetActiveConfigID)
    if guid and positive(config) then
        local code = query(C_Traits and C_Traits.GenerateImportString, config)
        if type(code) == "string" and code ~= "" then
            ctx.keys.build = (ctx.keys.slot or guid) .. "/build/" .. code
            ctx.labels.build = L.build
        end
    end
    ctx.binding = ctx.keys.slot or guid
    ctx.bindingName = ctx.labels.slot or ctx.labels.character
    return ctx
end

function Profiles.supported(db)
    return db == nil or (type(db) == "table" and
        (db.version == nil or (type(db.version) == "number" and db.version <= 1)))
end

-- EkoMerchant became EkoMerchants in 0.44.0. Move its rows even when the module
-- is not loaded. An existing row under the new name wins.
Profiles.retired = "EkoMerchant"
local function rename(ids, kind)
    if type(ids) ~= "table" then return end
    for _, row in pairs(ids) do
        if type(row) == "table" and type(row.EkoMerchant) == kind and row.EkoMerchants == nil then
            row.EkoMerchants, row.EkoMerchant = row.EkoMerchant, nil
        end
    end
end

function Profiles.new(db)
    if not Profiles.supported(db) then return nil end
    db = db or {}
    db.version = 1
    db.values = db.values or {}
    db.roles = db.roles or {}
    if type(db.values) == "table" then
        for _, ids in pairs(db.values) do rename(ids, "table") end
    end
    rename(db.roles, "string")
    if db.shareVersions == nil then db.shareVersions = true end
    return db
end

function Profiles.binding(db, ctx, module)
    if not Profiles.allows(module, "role") then return "auto" end
    local bindings = db.roles[ctx.binding]
    return (bindings and bindings[module]) or "auto"
end

function Profiles.role(db, ctx, module, preview)
    if not Profiles.allows(module, "role") then return end
    local selected = preview or Profiles.binding(db, ctx, module)
    if selected == "auto" then return ctx.role end
    return selected
end

function Profiles.key(db, ctx, module, scope, preview)
    if not Profiles.allows(module, scope) then return end
    if scope == "role" then return Profiles.role(db, ctx, module, preview) end
    return ctx.keys[scope]
end

function Profiles.get(db, ctx, module, scope, option, preview)
    local id = Profiles.key(db, ctx, module, scope, preview)
    local layer = db.values[scope]
    local row = layer and layer[id]
    if row and row[module] then return row[module][option] end
end

-- A scope editor must show the value it can change, even if a narrower scope wins in play.
function Profiles.resolve(db, ctx, module, option, default, preview, through)
    local limit = #Profiles.order
    if through then
        for i, key in ipairs(Profiles.order) do
            if key == through then limit = i break end
        end
    end
    for i = limit, 1, -1 do
        local scope = Profiles.order[i]
        local value = Profiles.get(db, ctx, module, scope, option, preview)
        if value ~= nil then return value, scope end
    end
    return default, "default"
end

-- A linked option follows the other field only while it has no value
-- of its own. Resolve both through the scope being edited.
function Profiles.option(db, ctx, module, opt, preview, through)
    local fallback = opt.default
    if opt.inherit then
        fallback = Profiles.resolve(db, ctx, module, opt.inherit, fallback, preview, through)
    end
    local value, source = Profiles.resolve(db, ctx, module, opt.key, fallback, preview, through)
    return value, source, fallback
end

-- Undo records point to the exact field edited, even after a character changes spec.
local function write(t, key, value)
    local old = t[key]
    t[key] = value
    return function() t[key] = old end
end

function Profiles.set(db, ctx, module, scope, option, value)
    local id = Profiles.key(db, ctx, module, scope)
    if not id then return end
    db.values[scope] = db.values[scope] or {}
    local layer = db.values[scope]
    layer[id] = layer[id] or {}
    layer[id][module] = layer[id][module] or {}
    return write(layer[id][module], option, value)
end

function Profiles.bind(db, ctx, module, role)
    if not ctx.binding or not Profiles.allows(module, "role") then return end
    db.roles[ctx.binding] = db.roles[ctx.binding] or {}
    if role == "auto" then role = nil end
    return write(db.roles[ctx.binding], module, role)
end
