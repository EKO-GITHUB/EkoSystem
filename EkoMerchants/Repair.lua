local addon, B = ...
local E, I = EkoSystem, B.Inventory
local repair = CreateFrame("Frame")
B.Repair = repair
local receipt = CreateFrame("Frame")
local visit, requesting, pending, hooked

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

local function copper(amount)
    return not secret(amount) and type(amount) == "number" and amount > 0
        and amount < math.huge and amount == math.floor(amount)
end

local function drop()
    pending = nil
    receipt:UnregisterAllEvents()
end

local function stop()
    drop()
    repair.active = false
    repair.blocked = true
    repair:UnregisterAllEvents()
end

-- Sales can change the balance during the same visit. Only a quote that has
-- fallen to zero proves that the charge for the earlier quote went through.
local function confirm()
    local cost = GetRepairAllCost()
    if secret(cost) or cost ~= 0 or not I.merchantInteracting() then return end
    -- The player may be mending single items after a request that did nothing.
    local manual = InRepairMode and InRepairMode()
    local paid = pending.cost
    drop()
    if secret(manual) or manual then return end
    E.Widgets.Message(addon, B.L.repaired:format(GetMoneyString(paid, true)))
end

local function check(event)
    if not E.Diagnostics.Call(addon, "repair", event, confirm) then drop() end
end

receipt:SetScript("OnEvent", function(_, event)
    if not pending then return end
    -- A reply can arrive inside the request, before it is known to be allowed.
    if requesting then pending.replied = true else check(event) end
end)

-- Expect a reply to this request alone. A later Repair All is the player's own.
local function expect(cost)
    if not GetMoneyString then return end
    if not hooked and hooksecurefunc then
        hooked = pcall(hooksecurefunc, "RepairAllItems", function()
            if not requesting then drop() end
        end)
    end
    pending = { cost = cost }
    -- Durability covers worn gear. Repaired items in bags only update the bags.
    for _, event in ipairs({ "UPDATE_INVENTORY_DURABILITY", "PLAYER_MONEY", "BAG_UPDATE_DELAYED" }) do
        E.Listen(receipt, event)
    end
end

local function open(current)
    if not (CanMerchantRepair and GetRepairAllCost and GetMoney and RepairAllItems) then return end
    if not I.merchantReady(true) then return end
    local available = CanMerchantRepair()
    if secret(available) or available ~= true then return end
    local cost, possible = GetRepairAllCost()
    if secret(possible) or possible ~= true or not copper(cost) then return end
    local money = GetMoney()
    if not copper(money) or money < cost or not I.merchantReady(true) then return end
    if current ~= visit or repair.blocked or not B.settings or B.settings.repair ~= true then return end
    -- Match Blizzard's personal Repair All button. The guild button passes true.
    expect(cost)
    requesting = true
    local ok = E.Diagnostics.Call(addon, "repair", "RepairAllItems", RepairAllItems)
    requesting = nil
    if not ok then return stop() end
    if pending and pending.replied then check("RepairAllItems") end
end

repair:SetScript("OnEvent", function(_, event, source, action)
    if event == "MERCHANT_CLOSED" then
        visit = nil
        drop()
    elseif event == "MERCHANT_SHOW" then
        -- Consume the opening before any read or request can fire another event.
        if visit then return end
        visit = {}
        if not requesting and B.settings and B.settings.repair == true and not B.failed then
            E.Diagnostics.Call(addon, "repair", event, open, visit)
        end
    elseif secret(source) or secret(action) then
        if requesting then stop() end
    elseif source == addon and type(action) == "string" and action:find("RepairAllItems", 1, true) then
        stop()
    end
end)

function repair.apply(enabled)
    if enabled == repair.active or repair.blocked then return end
    local reactivating = repair.active ~= nil
    repair.active = enabled
    visit = nil
    drop()
    repair:UnregisterAllEvents()
    if not enabled then return end
    -- Skip a shop already open. On reactivation the player can be interacting
    -- even before MerchantFrame appears, including during Reset or Undo.
    local ok, shown = pcall(I.merchantShown)
    if ok and shown or reactivating and I.merchantInteracting() then visit = {} end
    for _, event in ipairs({ "MERCHANT_SHOW", "MERCHANT_CLOSED", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
        if not E.Listen(repair, event) then return stop() end
    end
end
