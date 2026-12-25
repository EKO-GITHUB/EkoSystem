local addon, E = ...
-- Sibling addons receive their own private tables. Only the core publishes a namespace.
_G.EkoSystem = E
local P, L = E.Profiles, E.L
local events = CreateFrame("Frame")
local queued, deferred
E.modules = {}

local function showVersion(name)
    local version = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(name, "Version")
    E.Widgets.Message(name, version or "?")
end

local function help()
    local message = E.Widgets.Message
    message(SLASH_EKOSYSTEM1 .. "  /  " .. SLASH_EKOSYSTEM2, L.helpSettings)
    message("/eko help", L.helpCommands)
    message("/eko status", L.helpStatus)
    message("/eko errors", L.helpErrors)
    message("/eko errors clear", L.helpClearErrors)
    message("/eko debug", L.helpDebug)
    message("/eko font reset", L.helpFont)
    message("/eko reset all", L.helpResetAll:format(L.undo))
    for _, module in ipairs(E.modules) do
        for _, entry in ipairs(module.commands or {}) do message(entry[1], entry[2]) end
    end
end

local function read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, value = pcall(fn, ...)
    if ok and not (issecretvalue and issecretvalue(value)) then return value end
end

-- Name the loaded addons from a module's list, in list order. An entry is a
-- folder name or { folder, label, title }. Unrelated addons can share a folder
-- name, so a title has to match exactly. Nothing else about them is read.
function E.Competing(list)
    local names = {}
    for _, entry in ipairs(list) do
        local folder, label, title = entry, entry
        if type(entry) == "table" then folder, label, title = unpack(entry, 1, 3) end
        if read(C_AddOns and C_AddOns.IsAddOnLoaded, folder)
            and (not title or read(C_AddOns.GetAddOnMetadata, folder, "Title") == title) then
            names[#names+1] = label
        end
    end
    return names
end

-- Three names and a count of the rest always fit the settings footer.
function E.NameList(names)
    local text = table.concat(names, ", ", 1, math.min(3, #names))
    return #names > 3 and text .. " +" .. #names-3 or text
end

function E.Listen(frame, event)
    if C_EventUtils and C_EventUtils.IsEventValid and not C_EventUtils.IsEventValid(event) then return false end
    return pcall(frame.RegisterEvent, frame, event)
end

local function apply(module)
    local settings = {}
    for _, opt in ipairs(module.allOptions) do
        if not opt.action then
            settings[opt.key] = P.option(E.db, E.context, module.name, opt)
        end
    end
    settings.role = P.role(E.db, E.context, module.name)
    module:Apply(settings)
end

function E.Refresh()
    if not E.context then return end
    if InCombatLockdown() then
        deferred = true
        E.Redraw()
        return
    end
    for _, module in ipairs(E.modules) do
        if not module.failed then
            if not E.Diagnostics.Call(module.name, "module", "Apply", apply, module) then
                E.Diagnostics.Fail(module)
            end
        end
    end
    E.Redraw()
    if E.Diagnostics.Refresh then E.Diagnostics.Refresh() end
end

-- A module can have one subpage. That subpage can split its options into
-- groups. The first group is the subpage itself.
function E.Pages(module)
    local pages = { module }
    local subpage = module.subpage
    for _, page in ipairs(subpage and (subpage.groups or { subpage }) or {}) do pages[#pages+1] = page end
    return pages
end

function E.Register(module)
    assert(type(module.name) == "string" and module.Apply and module.Disable and module.options)
    for _, current in ipairs(E.modules) do assert(current.name ~= module.name) end
    P.configure(module)
    module.allOptions = module.options
    if module.subpage then
        module.allOptions = {}
        assert(not module.subpage.groups or module.subpage.groups[1] == module.subpage)
        for _, page in ipairs(E.Pages(module)) do
            for _, opt in ipairs(page.options) do table.insert(module.allOptions, opt) end
        end
    end
    table.insert(E.modules, module)
    if E.context then E.Refresh() end
end

function E.Edit(module, scope, key, value)
    if InCombatLockdown() or not E.context or module.failed then return end
    for _, opt in ipairs(module.allOptions or module.options or {}) do
        if opt.key == key and opt.action then return end
    end
    local undo = P.set(E.db, E.context, module.name, scope, key, value)
    if undo then
        E.undo = undo
        E.Refresh()
    end
end

function E.Bind(module, role)
    if InCombatLockdown() or not E.context or module.failed then return end
    local undo = P.bind(E.db, E.context, module.name, role)
    if undo then
        E.undo = undo
        E.Refresh()
    end
end

function E.Undo()
    if E.undo and not InCombatLockdown() then
        E.Widgets.FinishMotion()
        E.undo()
        E.undo = nil
        E.Refresh()
    end
end

local function replaceData(db, bags)
    E.Widgets.FinishMotion()
    E.CancelPreview()
    E.db, EkoUIDB, EkoBagsDB = db, db, bags
    E.Diagnostics.Load()
    E.Widgets.RefreshFonts()
    E.SetupMinimap()
    E.SetupUpdates()
end

local function resetAll()
    if InCombatLockdown() then E.Widgets.Message(addon, L.locked) return end
    if not E.context then return end
    if not P.supported(EkoUIDB) or not P.supported(EkoBagsDB) then
        E.Widgets.Message(addon, L.versionError)
        return
    end
    -- Keep both original roots for one Undo, including data for unloaded modules.
    local db, bags = E.db, EkoBagsDB
    E.undo = function() replaceData(db, bags) end
    replaceData(P.new(), nil)
    E.Refresh()
    E.Widgets.Message(addon, L.resetAllDone:format(L.undo))
end

local function updateContext()
    queued = nil
    if InCombatLockdown() then deferred = true return end
    deferred = nil
    E.context = P.capture()
    E.CancelPreview()
    E.Refresh()
end

local function schedule()
    if queued then return end
    queued = true
    C_Timer.After(0, function() E.Diagnostics.Call(addon, "profiles", "After", updateContext) end)
end

events:RegisterEvent("ADDON_LOADED")
local function onEvent(self, event, unit)
    if event == "ADDON_LOADED" then
        if unit ~= addon then return end
        self:UnregisterEvent(event)
        E.db = P.new(EkoUIDB)
        if not E.db then E.Widgets.Message(addon, L.versionError) return end
        EkoUIDB = E.db
        E.Diagnostics.Load()
        for _, name in ipairs({
            "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
            "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_SPECIALIZATION_CHANGED", "PLAYER_TALENT_UPDATE",
            "SELECTED_LOADOUT_CHANGED", "TRAIT_CONFIG_UPDATED", "TRAIT_CONFIG_LIST_UPDATED",
        }) do
            E.Listen(self, name)
        end
        SLASH_EKOSYSTEM1 = "/eko"
        SLASH_EKOSYSTEM2 = "/ekoui"
        local function dispatch(command)
            command = (command or ""):lower():match("^%s*(.-)%s*$"):gsub("%s+", " ")
            if command == "help" then
                help()
            elseif command == "errors" then
                E.Diagnostics.Open()
            elseif command == "errors clear" then
                E.Diagnostics.Clear()
            elseif command == "debug" then
                E.Diagnostics.ToggleDebug()
            elseif command == "font reset" then
                E.Widgets.ApplyFont(nil, nil)
            elseif command == "reset all" then
                resetAll()
            elseif command == "status" then
                showVersion(addon)
                for _, module in ipairs(E.modules) do showVersion(module.name) end
            else
                local path = SLASH_EKOSYSTEM1 .. " " .. command
                for _, module in ipairs(E.modules) do
                    for _, entry in ipairs(module.commands or {}) do
                        if entry.run and entry[1] == path and not module.failed then
                            E.Diagnostics.Call(module.name, "command", "Slash", entry.run)
                            return
                        end
                    end
                end
                E.Toggle()
            end
        end
        SlashCmdList.EKOSYSTEM = function(command)
            E.Diagnostics.Call(addon, "command", "Slash", dispatch, command)
        end
    elseif event == "PLAYER_LOGIN" then
        local run = E.Diagnostics.Call
        run(addon, "profiles", event, updateContext)
        run(addon, "settings", event, E.AddSettingsEntry)
        run(addon, "minimap", event, E.SetupMinimap)
        run(addon, "updates", event, E.SetupUpdates)
    elseif event == "PLAYER_REGEN_DISABLED" then
        E.Widgets.FinishMotion()
        E.CancelPreview()
        E.Redraw()
    elseif event == "PLAYER_REGEN_ENABLED" then
        if deferred then updateContext() else E.Redraw() end
    elseif event ~= "PLAYER_SPECIALIZATION_CHANGED" or unit == "player" then
        if E.context then schedule() end
    end
end

events:SetScript("OnEvent", function(self, event, unit)
    if event == "ADDON_LOADED" then
        onEvent(self, event, unit)
    else
        E.Diagnostics.Call(addon, "core", event, onEvent, self, event, unit)
    end
end)
