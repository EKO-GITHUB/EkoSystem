local addon, E = ...
local D, L = {}, E.L
E.Diagnostics = D

-- Only our own boundaries call this logger. Never replace the client's error
-- handler, examine locals or save arbitrary error text, arguments or full paths.
local limit, trail, notified = 50, {}, {}
local writing, pendingNotice
local deferred = {}
local function secret(v)
    return issecretvalue and issecretvalue(v)
end

local function text(v)
    return not secret(v) and type(v) == "string" and v or ""
end

local function id(v)
    v = text(v)
    return #v <= 50 and v:match("^[%w_%.%-]+$") or "?"
end

local function number(v)
    return not secret(v) and type(v) == "number" and v >= 0 and v < 1e12 and math.floor(v) or 0
end

local function read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b = pcall(fn, ...)
    if ok and not secret(a) and not secret(b) then return a, b end
end

local function location(line)
    local folder, file, n = line:match("(Eko%a+)/([%w_]+%.lua)[\"%]]*:(%d+)")
    if folder and #file <= 48 and #n <= 8 and file ~= "Diagnostics.lua"
        and (folder == "EkoUI" or folder == "EkoBags" or folder == "EkoMerchant"
            or folder == "EkoTools" or folder == "EkoMaps" or folder == "EkoSocial") then
        return folder .. "/" .. file .. ":" .. n
    end
end

local function trace(message, stack, depth)
    local lines = {}
    local function add(line)
        local at = location(line)
        if at and at ~= lines[#lines] then lines[#lines+1] = at end
    end
    add(text(message):sub(1, 512):gsub("\\", "/"))
    for line in text(stack):sub(1, 8192):gsub("\\", "/"):gmatch("[^\r\n]+") do
        add(line)
        if #lines >= depth then break end
    end
    return table.concat(lines, "\n")
end

-- Construct a diagnostic from a fixed vocabulary. In particular a Lua
-- assertion, a field name or a thrown string can contain player-supplied data.
local errors = {
    "attempt to index", "attempt to call", "attempt to concatenate", "attempt to compare",
    "attempt to perform arithmetic", "attempt to get length", "bad argument", "invalid value",
    "table index is nil", "stack overflow", "script ran too long", "assertion failed", "secret value",
}
local function describe(value)
    if secret(value) then return "restricted" end
    local msg = text(value):sub(1, 512)
    if msg == "restricted" or msg == "blocked" then return msg end
    for _, kind in ipairs(errors) do
        if msg:find(kind, 1, true) then
            local valueType = msg:match("a (%a+) value") or msg:match("%((%a+)%)$")
            if valueType == "nil" or valueType == "boolean" or valueType == "number"
                or valueType == "string" or valueType == "table" or valueType == "secret" then
                return kind .. " (" .. valueType .. ")"
            end
            return kind
        end
    end
    return "LuaError"
end

local function safeTrail(value)
    local steps = {}
    for line in text(value):sub(1, 1600):gmatch("[^\n]+") do
        local module, feature, event = line:match("^(Eko%a+)/([%w_.]+)/([%w_.]+)$")
        if module then
            steps[#steps+1] = id(module) .. "/" .. id(feature) .. "/" .. id(event)
            if #steps == 10 then break end
        end
    end
    if #steps > 0 then return table.concat(steps, "\n") end
end

function D.Debug()
    return E.db and E.db.debugErrors == true or false
end

function D.List()
    return E.db and E.db.errors or {}
end

function D.Time(value)
    local stamp = read(date, "%Y-%m-%d %H:%M:%S", value)
    return text(stamp):match("^%d%d%d%d%-%d%d%-%d%d %d%d:%d%d:%d%d$") or tostring(value)
end

function D.Report(r)
    local parts = {
        addon .. " " .. r.version,
        r.module .. " / " .. r.feature .. " / " .. r.event,
        r.client .. " " .. r.build .. "  " .. r.locale .. "  combat=" .. tostring(r.combat),
        "count=" .. r.count .. "  first=" .. D.Time(r.first) .. "  last=" .. D.Time(r.last),
        "", r.message,
    }
    if r.stack ~= "" then parts[#parts+1] = r.stack end
    if r.trail then parts[#parts+1] = "\n" .. r.trail end
    return table.concat(parts, "\n")
end

local function refresh()
    if D.Refresh then pcall(D.Refresh) end
end

-- Preserve the selected table when a repeat moves to the front of the viewer.
local function insert(list, r)
    local source = r.stack:match("^[^\n]*")
    for i, old in ipairs(list) do
        if old.module == r.module and old.feature == r.feature and old.event == r.event
            and old.message == r.message and old.version == r.version and old.build == r.build
            and old.stack:match("^[^\n]*") == source then
            old.last, old.count = r.last, old.count + r.count
            old.locale, old.combat, old.stack, old.trail = r.locale, r.combat, r.stack, r.trail
            r = table.remove(list, i)
            break
        end
    end
    table.insert(list, 1, r)
    if #list > limit then table.remove(list) end
end

-- Reuse the parent SavedVariables root so reset and Undo are atomic. Do not
-- allocate history on a clean login. Discard malformed records on reload.
function D.Load()
    trail, pendingNotice = {}, nil
    local db = E.db
    if secret(db.debugErrors) or db.debugErrors ~= true then db.debugErrors = nil end
    local saved = db.errors
    if secret(saved) or type(saved) ~= "table" then db.errors = nil return end
    local clean = {}
    for i = 1, math.min(limit, #saved) do
        local r = saved[i]
        if not secret(r) and type(r) == "table" and text(r.message) ~= "" and number(r.count) > 0 then
            clean[#clean+1] = {
                module = id(r.module), feature = id(r.feature), event = id(r.event), version = id(r.version),
                client = id(r.client), build = id(r.build), locale = id(r.locale),
                combat = not secret(r.combat) and r.combat == true,
                first = number(r.first), last = number(r.last), count = number(r.count),
                message = describe(r.message), stack = trace("", r.stack, 16), trail = safeTrail(r.trail),
            }
        end
    end
    db.errors = clean
end

local function update()
    refresh()
    E.Redraw()
end

function D.Clear()
    if InCombatLockdown() then E.Widgets.Message(addon, L.locked) return end
    local old = E.db.errors
    if old and #old > 0 then
        E.undo = function()
            -- Restore older entries without losing reports received since Clear.
            local recent = D.List()
            for i = #recent, 1, -1 do insert(old, recent[i]) end
            E.db.errors = old
        end
        E.db.errors = nil
    end
    pendingNotice, trail = nil, {}
    update()
    E.Widgets.Message(addon, L.errorsCleared)
end

function D.ToggleDebug()
    if InCombatLockdown() then E.Widgets.Message(addon, L.locked) return end
    local old = E.db.debugErrors
    E.undo = function() E.db.debugErrors, trail = old, {} end
    E.db.debugErrors, trail = not old, {}
    update()
    E.Widgets.Message(addon, L.debug .. "  /  " .. (D.Debug() and L.yes or L.no))
end

local function notify()
    if not pendingNotice or InCombatLockdown() then return end
    local module = pendingNotice
    pendingNotice = nil
    E.Widgets.Message(addon, L.errorNotice:format(module))
end

local function capture(module, feature, event, err, stack, blocked)
    local game, build = read(GetBuildInfo)
    local version = read(C_AddOns and C_AddOns.GetAddOnMetadata, addon, "Version")
    local now = number(read(GetServerTime))
    local debug = D.Debug()
    local r = {
        module = id(module), feature = id(feature), event = id(event), version = id(version),
        client = WOW_PROJECT_CAMELOT and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT and "Forever" or "Retail",
        build = id(game) .. "." .. id(build), locale = id(read(GetLocale)), combat = read(InCombatLockdown) == true,
        first = now, last = now, count = 1, message = blocked and "blocked" or describe(err),
        stack = trace(err, stack, debug and 16 or 6),
        trail = debug and #trail > 0 and table.concat(trail, "\n") or nil,
    }
    local list = D.List()
    insert(list, r)
    E.db.errors = list
    if not notified[r.module] then
        notified[r.module] = true
        pendingNotice = pendingNotice or r.module
        notify()
    end
    refresh()
end

function D.Capture(...)
    if writing or not E.db then return end
    writing = true
    local ok = pcall(capture, ...)
    writing = nil
    if not ok and not notified.logger then
        notified.logger = true
        pcall(function() geterrorhandler()(addon .. " / Diagnostics") end)
    end
end

-- Capture before xpcall unwinds the stack. WoW supports callback arguments
-- directly. Plain Lua 5.1 needs a closure to preserve nil arguments.
local function handler(err)
    local stack = read(debugstack, 2, 24, 0)
    return { err, stack }
end
local _, forwards = xpcall(function(v) return v end, handler, true)
local function invoke(fn, ...)
    if forwards then return xpcall(fn, handler, ...) end
    local args, n = {...}, select("#", ...)
    return xpcall(function() return fn(unpack(args, 1, n)) end, handler)
end

function D.Call(module, feature, event, fn, ...)
    if D.Debug() then
        local op = id(module) .. "/" .. id(feature) .. "/" .. id(event)
        if trail[#trail] ~= op then
            if #trail == 10 then table.remove(trail, 1) end
            trail[#trail+1] = op
        end
    end
    local ok, a, b, c = invoke(fn, ...)
    if ok then return true, a, b, c end
    if not secret(a) and type(a) == "table" then D.Capture(module, feature, event, a[1], a[2])
    else D.Capture(module, feature, event, a) end
    return false
end

function D.Fail(owner)
    if owner.failed then return end
    owner.failed = true
    if owner.deferDisable and InCombatLockdown() then
        deferred[owner] = true
    else
        D.Call(owner.name, "module", "Disable", owner.Disable, owner)
    end
end

-- Guard an EkoSystem callback, never a Blizzard function. A feature-specific
-- recovery takes precedence over disabling the entire owning module.
function D.Guard(owner, feature, event, fn, recover)
    local stopped
    return function(...)
        if stopped or owner.failed then return end
        local name = owner.name or addon
        if D.Call(name, feature, event or select(2, ...), fn, ...) then return end
        stopped = true
        if recover then D.Call(name, feature, "Disable", recover)
        elseif owner ~= E then D.Fail(owner) end
        pcall(E.Redraw)
    end
end

-- Accept only names of operations we actually use. The event also includes
-- actions from other addons and may provide a formatted argument list.
local actions = {
    OpenBag = true, SortBags = true, PickupContainerItem = true, UseContainerItem = true,
    ClearCursor = true, DeleteItem = true, RepairAllItems = true, SetBagSlotFlag = true, SendAddonMessage = true, SendChatMessage = true,
    SetMapID = true, SetAlpha = true, SetScale = true, SetPoint = true, SetColorTexture = true, CreateTexture = true,
    PerformEmote = true, InChatMessagingLockdown = true, CanSendChat = true, IsGUIDInGroup = true,
    SetTempCVar = true, RemoveTempCVar = true,
    TakeTaxiNode = true, TaxiRequestEarlyLanding = true, SelectOptionByIndex = true,
}
local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, source, action)
    if event == "PLAYER_REGEN_ENABLED" then
        for owner in pairs(deferred) do
            deferred[owner] = nil
            D.Call(owner.name, "module", "Disable", owner.Disable, owner)
        end
        notify()
        return
    end
    if secret(source) or secret(action) then return end
    if source ~= addon then
        local ours = false
        for _, module in ipairs(E.modules) do
            if module.name == source then ours = true break end
        end
        if not ours then return end
    end
    -- Never persist arguments embedded in the client's action string.
    local raw = text(action)
    local operation = raw:match("([%w_]+)%(") or raw:match("^[%w_]+%.([%w_]+)$") or raw
    D.Capture(source, actions[operation] and operation or "action", event, nil, read(debugstack, 2, 24, 0), true)
end)
E.Listen(events, "ADDON_ACTION_BLOCKED")
E.Listen(events, "ADDON_ACTION_FORBIDDEN")
E.Listen(events, "PLAYER_REGEN_ENABLED")
