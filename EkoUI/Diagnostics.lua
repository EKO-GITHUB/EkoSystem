local addon, E = ...
local D, L = {}, E.L
E.Diagnostics = D

-- Only our own boundaries call this logger. Never replace the client's error
-- handler, examine locals or save arbitrary error text, arguments or full paths.
-- Save item IDs, slots and fixed tokens. Names are looked up when displayed.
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

local function integer(v, low, high)
    if not secret(v) and type(v) == "number" and v >= low and v <= high and v % 1 == 0 then return v end
end

local folders = { EkoUI = true, EkoBags = true, EkoMerchants = true, EkoTools = true, EkoMaps = true, EkoSocial = true,
    EkoMinimaps = true }

-- Keep the addon folder, file and line for the suite and for Blizzard's own
-- interface. Saved lines have the short form, live lines a path under AddOns.
local function location(line)
    local folder, file, n = line:match("(Eko%a+)/([%w_]+%.lua)[\"%]]*:(%d+)")
    if folder and folders[folder] then
        if #file <= 48 and #n <= 8 and file ~= "Diagnostics.lua" then return folder .. "/" .. file .. ":" .. n, true end
        return
    end
    folder, file, n = line:match("Interface/AddOns/(Blizzard_[%w_]+)/[%w_%-/]-([%w_]+%.lua)[\"%]]*:(%d+)")
    if not folder then folder, file, n = line:match("^(Blizzard_[%w_]+)/([%w_]+%.lua):(%d+)$") end
    if folder and #folder <= 48 and #file <= 64 and #n <= 8 then return folder .. "/" .. file .. ":" .. n end
end

-- Count suite and Blizzard locations separately so neither displaces the other.
local function trace(message, stack, depth, native)
    local lines, own, others = {}, 0, 0
    local function add(line)
        local at, ours = location(line)
        if not at or at == lines[#lines] then return end
        if ours then own = own+1 else others = others+1 end
        if (ours and own <= depth) or (not ours and others <= native) then lines[#lines+1] = at end
    end
    add((text(message):sub(1, 512):gsub("\\", "/")))
    for line in text(stack):sub(1, 8192):gsub("\\", "/"):gmatch("[^\r\n]+") do
        add(line)
        if own >= depth and others >= native then break end
    end
    return table.concat(lines, "\n")
end

-- Repeats match on the suite's own source line when there is one.
local function origin(stack)
    return stack:match("^Eko[^\n]*") or stack:match("\n(Eko[^\n]*)") or stack:match("^[^\n]*")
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

-- One entry per operation. A repeat adds to the count and becomes the latest.
local function remember(steps, op, count)
    for i, step in ipairs(steps) do
        if step.op == op then count = count + table.remove(steps, i).count break end
    end
    if #steps == 10 then table.remove(steps, 1) end
    steps[#steps+1] = { op = op, count = math.min(count, 9999) }
end

local function activity(steps)
    local lines = {}
    for i, step in ipairs(steps) do
        lines[i] = step.count > 1 and step.op .. " x" .. step.count or step.op
    end
    if #lines > 0 then return table.concat(lines, "\n") end
end

-- Reports saved before 0.38.0 repeat a line instead of counting it.
local function safeTrail(value)
    local steps = {}
    for line in text(value):sub(1, 2000):gmatch("[^\n]+") do
        local module, feature, event, rest = line:match("^(Eko%a+)/([%w_.]+)/([%w_.]+)(.*)$")
        local count = rest == "" and 1 or tonumber(text(rest):match("^ x(%d%d?%d?%d?)$"))
        if count and count > 0 then remember(steps, id(module) .. "/" .. id(feature) .. "/" .. id(event), count) end
    end
    return activity(steps)
end

-- Accept only names of operations we actually use. The event also includes
-- actions from other addons and may provide a formatted argument list.
local actions = {
    OpenBag = true, SortBags = true, PickupContainerItem = true, UseContainerItem = true,
    ClearCursor = true, DeleteItem = true, RepairAllItems = true, BuyMerchantItem = true, SetBagSlotFlag = true, SendAddonMessage = true, SendChatMessage = true,
    SetMapID = true, SetAlpha = true, SetScale = true, SetPoint = true, SetColorTexture = true, CreateTexture = true,
    PerformEmote = true, InChatMessagingLockdown = true, CanSendChat = true, IsGUIDInGroup = true,
    SetTempCVar = true, RemoveTempCVar = true,
    SetOverrideBinding = true, SetOverrideBindingClick = true, ClearOverrideBindings = true, SetAttribute = true,
    SetMaskTexture = true, SetZoom = true,
    TakeTaxiNode = true, TaxiRequestEarlyLanding = true, SelectOptionByIndex = true,
    PickupSpell = true, PlaceAction = true, SetProfileByInfo = true,
}

local wrappers = { pcall = true, xpcall = true, securecall = true, securecallfunction = true,
    securecallmethod = true, secureexecuterange = true }

-- WoW often reports UNKNOWN(). The event is synchronous, so the blocked call
-- is still the innermost C function on the stack. Look no further than that:
-- an outer C function only led to the blocked one.
local function blockedCall(action, stack)
    local raw = text(action)
    local name = raw:match("([%w_]+)%(") or raw:match("^[%w_]+%.([%w_]+)$") or raw
    if actions[name] then return name end
    for called in text(stack):gmatch("%[C%]: in function ['`]([%w_.]+)'") do
        name = called:match("[%w_]+$")
        if not wrappers[name] then return actions[name] and name or "action" end
    end
    return "action"
end

-- Each window has a saved token, Blizzard's own label with an English
-- fallback, and the frames that show it.
local windows = {
    { "bags", "HUD_EDIT_MODE_BAGS_LABEL", "Bags", "ContainerFrameCombinedBags" },
    { "merchant", "MERCHANT", "Merchant", "MerchantFrame" },
    { "bank", "BANK", "Bank", "BankFrame" },
    { "guildBank", "GUILD_BANK", "Guild bank", "GuildBankFrame" },
    { "mail", "INBOX", "Inbox", "MailFrame" },
    { "trade", "TRADE", "Trade", "TradeFrame" },
    { "auctionHouse", "BUTTON_LAG_AUCTIONHOUSE", "Auction house", "AuctionHouseFrame" },
    { "worldMap", "WORLD_MAP", "World map", "WorldMapFrame" },
    { "flightMap", "FLIGHT_MAP", "Flight map", "FlightMapFrame", "TaxiFrame" },
    { "character", "CHARACTER_BUTTON", "Character", "CharacterFrame" },
    { "professions", "TRADE_SKILLS", "Professions", "ProfessionsFrame", "ProfessionsBookFrame" },
    { "spells", "PLAYERSPELLS_BUTTON", "Talents and spells", "PlayerSpellsFrame" },
    { "quest", "QUESTS_LABEL", "Quests", "QuestFrame" },
    { "ekoSystem", nil, addon, "EkoSystemOptions" },
}

local function accessible(frame)
    if secret(frame) or type(frame) ~= "table" or not frame.IsForbidden then return false end
    local forbidden = frame:IsForbidden()
    return not secret(forbidden) and forbidden == false
end

local function visible(frame)
    if not accessible(frame) then return false end
    local shown = frame:IsVisible()
    return not secret(shown) and shown and true or false
end

local function separateBags()
    if not accessible(ContainerFrameContainer) then return false end
    for _, frame in ipairs(ContainerFrameContainer.ContainerFrames) do
        if visible(frame) then return true end
    end
    return false
end

local function openWindows()
    local open = {}
    for _, window in ipairs(windows) do
        local shown = window[1] == "bags" and read(separateBags)
        for i = 4, #window do shown = shown or read(visible, _G[window[i]]) end
        if shown then open[#open+1] = window[1] end
    end
    if #open > 0 then return table.concat(open, ",") end
end

-- The fields a click on a bag slot reads. This names the first one that WoW
-- marks insecure, which is not proof that it caused the block.
local slotKeys = { "GetBagID", "bagID", "OnClick", "GetID" }
local function taintOf(button)
    if type(issecurevariable) ~= "function" then return end
    for _, key in ipairs(slotKeys) do
        local ok, secure, by = pcall(issecurevariable, button, key)
        if not ok or secret(secure) or secret(by) then return end
        if not secure then return ((by == addon or folders[by or ""]) and by or "other") .. "/" .. key end
    end
    return "none"
end

-- Bag frames and bag bar buttons share GetBagID and GetID. Only trust a frame
-- that the client itself resolves back from the same bag and slot.
local function pointer(r, blocked)
    local foci = GetMouseFoci()
    local button = not secret(foci) and type(foci) == "table" and foci[1]
    if not accessible(button) or not button.GetBagID or not button.GetID then return end
    local bag, slot = integer(button:GetBagID(), -1, 20), integer(button:GetID(), 1, 200)
    if not bag or not slot or read(ContainerFrameUtil_GetItemButtonAndContainer, bag, slot) ~= button then return end
    r.bag, r.slot = bag, slot
    r.item = integer(read(C_Container and C_Container.GetContainerItemID, bag, slot), 1, 1e9)
    if blocked then r.taint = taintOf(button) end
end

local function situation(r, blocked)
    r.targeting = read(SpellIsTargeting) and true or nil
    r.cursor = read(GetCursorInfo) == "item" or nil
    r.open = openWindows()
    pcall(pointer, r, blocked)
end

-- Rebuild saved context from the same fixed vocabulary.
local function safeSituation(r, saved)
    r.targeting = not secret(saved.targeting) and saved.targeting == true or nil
    r.cursor = not secret(saved.cursor) and saved.cursor == true or nil
    local bag, slot = integer(saved.bag, -1, 20), integer(saved.slot, 1, 200)
    if bag and slot then
        r.bag, r.slot, r.item = bag, slot, integer(saved.item, 1, 1e9)
        local owner, key = text(saved.taint):match("^(%a+)/(%a+)$")
        for _, known in ipairs(slotKeys) do
            if key == known and (owner == "other" or owner == addon or folders[owner]) then r.taint = owner .. "/" .. key end
        end
        if text(saved.taint) == "none" then r.taint = "none" end
    end
    local tokens, open = "," .. text(saved.open):sub(1, 200) .. ",", {}
    for _, window in ipairs(windows) do
        if tokens:find("," .. window[1] .. ",", 1, true) then open[#open+1] = window[1] end
    end
    if #open > 0 then r.open = table.concat(open, ",") end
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

-- Blizzard's text in the player's language, without color or texture codes.
local function phrase(name, fallback)
    local value = text(name and _G[name])
    return value ~= "" and not value:find("[|\n]") and value or fallback
end

local function pointedAt(r)
    local item = L.reportEmptySlot
    if r.item then
        item = L.reportItem:format(r.item)
        local name = text(read(C_Item and C_Item.GetItemInfo, r.item))
        if name ~= "" and not name:find("[|\n]") then item = name .. " (" .. item .. ")" end
    end
    local inv = Constants and Constants.InventoryConstants
    local bag
    if r.bag == 0 then bag = phrase("BACKPACK_TOOLTIP", "Backpack")
    elseif r.bag == -1 then bag = phrase("KEYRING", "Keyring")
    elseif r.bag > (inv and inv.NumBagSlots or 4) then bag = L.reportReagentBag
    else bag = L.reportBag:format(r.bag) end
    return L.reportPointer:format(item, bag, r.slot)
end

local function openLabels(open)
    local labels = {}
    for token in open:gmatch("%a+") do
        for _, window in ipairs(windows) do
            if window[1] == token then labels[#labels+1] = phrase(window[2], window[3]) end
        end
    end
    return table.concat(labels, ", ")
end

-- A setting's own label says more than its key.
local function featureLabel(r)
    for _, module in ipairs(E.modules) do
        for _, opt in ipairs(module.name == r.module and module.allOptions or {}) do
            if opt.key == r.feature and text(opt.label) ~= "" then return opt.label end
        end
    end
    return r.feature
end

-- What happened, in the player's language. Leave out anything not recorded.
local function overview(r)
    local lines = {}
    local function add(line) lines[#lines+1] = line end
    if r.message == "blocked" then
        add(L.reportBlocked:format(r.module))
        add(r.feature == "action" and L.reportNoFunction or L.reportFunction:format(r.feature))
    else
        add(L.reportProblem:format(r.module))
        if r.message ~= "LuaError" and r.message ~= "restricted" then add(L.reportError:format(r.message)) end
        add(L.reportDuring:format(featureLabel(r) .. " / " .. r.event))
    end
    if r.bag then add(pointedAt(r)) end
    if r.targeting then add(L.reportTargeting) end
    if r.cursor then add(L.reportCursor) end
    if r.open then add(L.reportOpen:format(openLabels(r.open))) end
    add(D.Time(r.last) .. "  ·  " .. (r.combat and L.reportCombat or L.reportNoCombat) .. "  ·  " .. L.occurrences:format(r.count))
    return table.concat(lines, "\n")
end

-- Stable English identifiers, readable whatever language the report came from.
local function details(r)
    local lines = {
        L.reportDetails,
        addon .. " " .. r.version .. ", " .. r.client .. " " .. r.build .. ", " .. r.locale,
        r.module .. " / " .. r.feature .. " / " .. r.event,
    }
    local function add(line) lines[#lines+1] = line end
    if r.message ~= "blocked" then add(r.message) end
    add("combat=" .. tostring(r.combat) .. "  count=" .. r.count .. "  first=" .. D.Time(r.first) .. "  last=" .. D.Time(r.last))
    local context = {}
    for _, key in ipairs({ "targeting", "cursor", "bag", "slot", "item", "open" }) do
        if r[key] then context[#context+1] = key .. "=" .. tostring(r[key]) end
    end
    if #context > 0 then add(table.concat(context, "  ")) end
    if r.taint == "none" then
        add("Slot taint: none on " .. table.concat(slotKeys, ", "))
    elseif r.taint then
        local owner, key = r.taint:match("^(%a+)/(%a+)$")
        add("Slot taint: " .. (owner == "other" and "another addon or macro" or owner) .. " (" .. key .. ")")
    end
    if r.stack ~= "" then add(r.stack) end
    if r.trail then add("\n" .. L.reportActivity .. "\n" .. r.trail) end
    return table.concat(lines, "\n")
end

function D.Report(r)
    return overview(r) .. "\n\n" .. details(r)
end

local function refresh()
    if D.Refresh then pcall(D.Refresh) end
end

-- Preserve the selected table when a repeat moves to the front of the viewer.
-- The latest occurrence describes the situation.
local latest = { "last", "locale", "combat", "stack", "trail", "targeting", "cursor", "bag", "slot", "item", "open", "taint" }
local function insert(list, r)
    local source = origin(r.stack)
    for i, old in ipairs(list) do
        if old.module == r.module and old.feature == r.feature and old.event == r.event
            and old.message == r.message and old.version == r.version and old.build == r.build
            and origin(old.stack) == source then
            old.count = old.count + r.count
            for _, key in ipairs(latest) do old[key] = r[key] end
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
                message = describe(r.message), stack = trace("", r.stack, 16, 8), trail = safeTrail(r.trail),
            }
            safeSituation(clean[#clean], r)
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
    local notice = pendingNotice
    pendingNotice = nil
    E.Widgets.Message(addon, notice)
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
        stack = trace(err, stack, debug and 16 or 6, debug and 8 or 4),
        trail = debug and activity(trail) or nil,
    }
    pcall(situation, r, blocked)
    local list = D.List()
    insert(list, r)
    E.db.errors = list
    if not notified[r.module] then
        notified[r.module] = true
        pendingNotice = pendingNotice or (blocked and L.blockedNotice or L.errorNotice):format(r.module)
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
        remember(trail, id(module) .. "/" .. id(feature) .. "/" .. id(event), 1)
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
        if owner.Suspend then D.Call(owner.name, "module", "Suspend", owner.Suspend, owner) end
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
    -- Level 2 starts at this file's own frames, which name no operation.
    local stack = read(debugstack, 2, 24, 0)
    D.Capture(source, blockedCall(action, stack), event, nil, stack, true)
end)
E.Listen(events, "ADDON_ACTION_BLOCKED")
E.Listen(events, "ADDON_ACTION_FORBIDDEN")
E.Listen(events, "PLAYER_REGEN_ENABLED")
