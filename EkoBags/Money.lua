local _, B = ...
local E = EkoSystem
local W, L = E.Widgets, B.L
local M = {}
B.Money = M
local owner

local function validName(value)
    return not (issecretvalue and issecretvalue(value)) and type(value) == "string" and value ~= ""
end

local function validAmount(value)
    return not (issecretvalue and issecretvalue(value)) and type(value) == "number"
        and value >= 0 and value % 1 == 0
end

local function current()
    if not GetMoney or not E.context then return end
    if E.db.bagMoney ~= nil and type(E.db.bagMoney) ~= "table" then return end
    local id, name = E.context.keys.character, E.context.labels.character
    if not validName(id) or not validName(name) then return end
    local copper = GetMoney()
    if not validAmount(copper) then return end
    local realm, class = GetRealmName and GetRealmName(), E.context.keys.class
    local player = { name = name, copper = copper }
    if validName(realm) then player.realm = realm end
    if validName(class) then player.class = class end
    return id, player
end

local function hide(button)
    if owner and (not button or button == owner) then
        W.HideTooltip(owner)
        owner = nil
    end
end

local function byBalance(a, b)
    if a.copper ~= b.copper then return a.copper > b.copper end
    if a.name ~= b.name then return a.name < b.name end
    return (validName(a.realm) and a.realm or "") < (validName(b.realm) and b.realm or "")
end

local function show(button, id, player)
    if not id then hide() return end
    local rows, total = {}, player.copper
    for guid, entry in pairs(E.db.bagMoney or {}) do
        if guid ~= id and type(entry) == "table" and validName(entry.name) and validAmount(entry.copper) then
            rows[#rows+1] = entry
            total = total + entry.copper
        end
    end
    table.sort(rows, byBalance)
    table.insert(rows, 1, player)
    if W.ShowMoneyTooltip(button, L.totalGold, total, rows) then owner = button end
end

-- Only login, context and money events record balances. Hovering is read-only.
function M.update()
    local id, player = current()
    if id then
        E.db.bagMoney = E.db.bagMoney or {}
        E.db.bagMoney[id] = player
    end
    if owner then
        if GameTooltip and GameTooltip:IsShown() and GameTooltip:IsOwned(owner) then
            show(owner, id, player)
        else
            owner = nil
        end
    end
end

function M.attach(frame, cover)
    if not frame then return end
    local function enter(button)
        if B.active and cover:IsVisible() then show(button, current()) end
    end
    -- Keep native money pickup, and cover characters with less than one gold.
    for _, key in ipairs({ "GoldButton", "SilverButton", "CopperButton" }) do
        local button = frame[key]
        if button and button.HookScript then
            local forbidden = button.IsForbidden and button:IsForbidden()
            if not (issecretvalue and issecretvalue(forbidden)) and not forbidden then
                button:HookScript("OnEnter", enter)
                button:HookScript("OnLeave", hide)
                button:HookScript("OnHide", hide)
            end
        end
    end
    cover:HookScript("OnHide", function() hide() end)
end
