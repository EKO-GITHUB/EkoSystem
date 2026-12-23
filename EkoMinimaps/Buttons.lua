local _, M = ...
local read, available = M.read, M.available
local B = M.feature("buttons")
M.buttons = B
local records, hooked = {}, {}
local lib, working, pending

-- Every addon that embeds LibDBIcon shares the newest copy through LibStub.
local function library()
    local found = read(LibStub and LibStub.GetLibrary, LibStub, "LibDBIcon-1.0", true)
    if type(found) == "table" and type(found.GetButtonList) == "function"
        and type(found.GetMinimapButton) == "function" then return found end
end

-- Another collector can own a button by giving it a new parent.
local function onMap(button)
    return available(button) and read(button.GetParent, button) == Minimap and read(button.IsProtected, button) == false
end

local function hiddenByOwner(button)
    return type(button.db) == "table" and button.db.hide and true or false
end

-- The library reads GetMinimapShape only when it positions a button.
function M.placeButtons()
    local icons = library()
    if not icons or type(icons.SetButtonToPosition) ~= "function" then return end
    for _, name in ipairs(icons:GetButtonList()) do
        local button = icons:GetMinimapButton(name)
        if onMap(button) then
            icons:SetButtonToPosition(button, button.db and button.db.minimapPos or button.minimapPos)
        end
    end
end

local function menu()
    local frame = AddonCompartmentFrame
    if available(frame) and type(frame.RegisterAddon) == "function" and type(frame.UpdateDisplay) == "function"
        and type(frame.registeredAddons) == "table" then return frame end
end

function B.supported()
    return B.mode ~= "menu" or menu() ~= nil
end

function B.holding()
    return B.mode == "menu" and next(records) ~= nil
end

-- Call the library or Blizzard without reacting to our own hooks.
local function own(fn, ...)
    working = true
    local ok, err = pcall(fn, ...)
    working = nil
    if not ok then error(err, 0) end
end

local function plain(text)
    if issecretvalue and issecretvalue(text) or type(text) ~= "string" then return end
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("%s+", ""):lower()
    if text ~= "" then return text end
end

-- Addons can list themselves in the menu through their TOC or the library.
local function listed(frame, name, button)
    local metadata = C_AddOns and C_AddOns.GetAddOnMetadata
    local owner = button.dataObject.tocname or name
    local names = { [plain(name) or ""] = true, [plain(owner) or ""] = true,
        [plain(read(metadata, owner, "Title")) or ""] = true }
    names[""] = nil
    local mine = records[name] and records[name].entry
    for _, entry in ipairs(frame.registeredAddons) do
        if entry ~= mine and names[plain(entry.text) or ""] then return true end
    end
    return false
end

-- The callbacks run in Blizzard's menu. An error in another addon's code
-- belongs to that addon, so leave it to WoW's own handler.
local function describe(name, data)
    return {
        text = name, icon = data.icon,
        func = function(_, input, owner) data.OnClick(owner, input.buttonName) end,
        funcOnEnter = function(owner)
            if data.OnTooltipShow then
                GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
                data.OnTooltipShow(GameTooltip)
                GameTooltip:Show()
            elseif data.OnEnter then
                data.OnEnter(owner)
            end
        end,
        funcOnLeave = function(owner)
            GameTooltip:Hide()
            if data.OnLeave then data.OnLeave(owner) end
        end,
    }
end

-- Blizzard has no call to remove an entry. LibDBIcon removes its own the same way.
local function unlist(record)
    local entry, frame = record.entry, menu()
    record.entry = nil
    if not entry or not frame then return end
    for i, current in ipairs(frame.registeredAddons) do
        if current == entry then
            table.remove(frame.registeredAddons, i)
            own(frame.UpdateDisplay, frame)
            return
        end
    end
end

local function restore(name)
    local record = records[name]
    records[name] = nil
    unlist(record)
    local button = record.button
    if lib:GetMinimapButton(name) ~= button or not onMap(button) then return end
    if record.hover then
        if button.showOnMouseover then
            lib:ShowOnEnter(name, false)
            if record.alpha and record.alpha ~= 1 then button:SetAlpha(record.alpha) end
        end
    elseif not hiddenByOwner(button) then
        own(lib.Show, lib, name)
    end
end

local later = M.guard(B, "After", function()
    pending = nil
    if B.mode then B.sync() end
end)
local function schedule()
    if pending or working or not B.mode then return end
    pending = true
    C_Timer.After(0, later)
end

local function connect()
    local found = library()
    if not found then return end
    if found ~= lib then
        lib = found
        if type(lib.RegisterCallback) == "function" then
            lib.RegisterCallback(B, "LibDBIcon_IconCreated", M.guard(B, "LibDBIcon_IconCreated", schedule))
        end
    end
    -- A newer copy of the library replaces its methods, including our hook.
    if B.mode == "menu" and type(lib.Hide) == "function" and lib.Hide ~= hooked.hide then
        hooksecurefunc(lib, "Hide", M.guard(B, "Hide", function(_, name)
            -- The addon withdrew its own button, so its entry goes too.
            if working or B.mode ~= "menu" or not records[name] then return end
            unlist(records[name])
            records[name] = nil
            M.refreshHover()
        end))
        hooked.hide = lib.Hide
    end
    return true
end

local function collect(frame, name, button)
    local record, data = records[name], button.dataObject
    if not hooked[button] then
        hooked[button] = true
        button:HookScript("OnShow", schedule)
    end
    if not record then
        -- Leave alone buttons the player already hid and those without a click.
        if hiddenByOwner(button) or not button:IsShown() or type(data) ~= "table" or type(data.OnClick) ~= "function" then return end
        record = { button = button }
        records[name] = record
    end
    if listed(frame, name, button) then
        unlist(record)
    elseif not record.entry then
        record.entry = describe(name, data)
        own(frame.RegisterAddon, frame, record.entry)
    end
    if button:IsShown() then own(lib.Hide, lib, name) end
end

function B.sync()
    if not connect() then return end
    local frame = B.mode == "menu" and menu()
    if B.mode == "menu" then
        if not frame then return end
        -- Blizzard's menu button is not protected, but wait for combat to
        -- end before rebuilding its list. The buttons stay on the map until then.
        if InCombatLockdown() then
            M.listen(B, { "PLAYER_REGEN_ENABLED" }, schedule)
            return
        end
        if not hooked[frame] then
            hooked[frame] = true
            hooksecurefunc(frame, "UpdateDisplay", schedule)
        end
    end
    for _, name in ipairs(lib:GetButtonList()) do
        local button = lib:GetMinimapButton(name)
        local record = records[name]
        if record and (record.button ~= button or not onMap(button) or (frame and hiddenByOwner(button))) then
            unlist(record)
            records[name], record = nil, nil
        end
        if onMap(button) then
            if frame then
                collect(frame, name, button)
            elseif not record and not button.showOnMouseover and type(lib.ShowOnEnter) == "function" then
                records[name] = { button = button, hover = true, alpha = read(button.GetAlpha, button) }
                lib:ShowOnEnter(name, true)
            end
        end
    end
    M.refreshHover()
end

function B.apply(mode)
    if mode ~= "hover" and mode ~= "menu" then return B.stop() end
    if B.mode ~= mode then
        B.stop()
        B.mode = mode
        M.listen(B, { "ADDON_LOADED", "PLAYER_ENTERING_WORLD" }, function(_, event)
            if event == "PLAYER_REGEN_ENABLED" then B.events:UnregisterEvent(event) end
            schedule()
        end)
    end
    B.sync()
end

function B.stop()
    B.mode = nil
    if B.events then B.events:UnregisterAllEvents() end
    if not lib then return end
    if type(lib.UnregisterCallback) == "function" then lib.UnregisterCallback(B, "LibDBIcon_IconCreated") end
    local names = {}
    for name in pairs(records) do names[#names+1] = name end
    -- Restore every button before reporting a problem with one of them.
    local problem
    for _, name in ipairs(names) do
        local ok, err = pcall(restore, name)
        if not ok then problem = problem or err end
    end
    lib = nil
    M.refreshHover()
    if problem then error(problem, 0) end
end
