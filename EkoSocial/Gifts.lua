local _, S = ...
local L = S.L
local gifts = {
    key = "gifts", label = L.gifts, help = L.giftsHint,
    events = { "TRADE_SHOW", "TRADE_ACCEPT_UPDATE", "TRADE_CLOSED", "TRADE_REQUEST_CANCEL",
        "TRADE_PLAYER_ITEM_CHANGED", "TRADE_TARGET_ITEM_CHANGED", "TRADE_MONEY_CHANGED",
        "TRADE_CURRENCY_CHANGED", "PLAYER_TRADE_CURRENCY", "PLAYER_TRADE_MONEY", "UI_INFO_MESSAGE" },
}
S.gifts = gifts
local partner, accepted, closed

function gifts.available()
    return GetPlayerTradeMoney and GetTargetTradeMoney and GetTradePlayerItemInfo and GetTradeTargetItemInfo
        and S.text(ERR_TRADE_COMPLETE)
end

function gifts.reset()
    if closed then closed:Cancel() end
    partner, accepted, closed = nil, nil, nil
end

-- The slot getters have no generated declarations. A failed or restricted read
-- must never look like an empty offer. Slot seven is for services on both clients.
local function occupied(getter, slot)
    local ok, name, texture = pcall(getter, slot)
    if not ok or issecretvalue(name) or issecretvalue(texture) then return end
    if name == nil and texture == nil then return false end
    if type(name) == "string" and name ~= "" then return true end
end

local function oneWay()
    if S.read(UnitGUID, "NPC") ~= partner.guid or S.read(GetPlayerTradeMoney) ~= 0
        or occupied(GetTradeTargetItemInfo, 7) ~= false then return false end
    local money = S.read(GetTargetTradeMoney)
    if type(money) ~= "number" or money < 0 then return false end
    local received = money > 0
    for slot = 1, 7 do
        if occupied(GetTradePlayerItemInfo, slot) ~= false then return false end
        if slot ~= 7 then
            local item = occupied(GetTradeTargetItemInfo, slot)
            if item == nil then return false end
            received = received or item
        end
    end
    return received
end

function gifts.handle(event, a, b)
    if event == "TRADE_SHOW" then
        gifts.reset()
        partner = S.person(S.read(UnitGUID, "NPC"), "NPC")
    elseif not partner then return
    elseif event == "UI_INFO_MESSAGE" then
        if not issecretvalue(b) and b == ERR_TRADE_COMPLETE then
            if accepted then S.offer(gifts, partner, L.gifts, L.gift) end
            gifts.reset()
        end
    elseif event == "TRADE_CLOSED" then
        -- The completion message can arrive just after the trade frame hides.
        if not accepted then gifts.reset()
        elseif not closed then closed = C_Timer.NewTimer(2, gifts.reset) end
    elseif event == "TRADE_REQUEST_CANCEL" or event == "TRADE_CURRENCY_CHANGED"
        or event == "PLAYER_TRADE_CURRENCY" then
        gifts.reset()
    elseif event == "TRADE_ACCEPT_UPDATE" and not closed then
        -- When we accept first the second player's flag may never turn 1.
        accepted = not issecretvalue(a) and a == 1 and oneWay()
    else
        accepted = false
    end
end
