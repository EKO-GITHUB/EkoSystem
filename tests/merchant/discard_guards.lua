local setup = dofile("tests/merchant/fixtures/discard.lua")

return function(newClient, eq)
    local s, g, E, M, host = setup(newClient)
    local button = M.Discard.button
    local panel = s.preview()
    local target = s.contents[1][1]
    local secret = {}
    g.issecretvalue = function(value) return value == secret end

    local function expectNoRequest()
        s.confirm()
        eq(#s.requests, 0)
        eq(#s.sold, 0)
        eq(s.clears, 0)
        eq(#s.errors, 0)
    end
    local function reject(object, key, value)
        local old = object[key]
        s.preview()
        eq(panel:IsVisible(), true)
        object[key] = value
        expectNoRequest()
        object[key] = old
        s.fire("BAG_UPDATE_DELAYED")
    end

    -- The same ID, link, name, value and slot can hold a different instance.
    local replacement = {}
    for key, value in pairs(target) do replacement[key] = value end
    replacement.guid = "Item-replacement"
    reject(s.contents[1], 1, replacement)
    reject(s.contents[1], 1, nil)
    reject(s.contents[2], 1, nil) -- Excluded bag now has space.
    reject(s.families, 1, 4)
    reject(s.families, 3, 0) -- Unfilled specialty bag became regular.
    reject(s.sizes, 0, 0)
    reject(s.sizes, 4, secret)
    reject(s.excluded, 1, true)
    reject(s.excluded, 2, false)
    reject(s.excluded, 0, secret)
    reject(s.prices, target.hyperlink, 9)
    reject(s.prices, target.hyperlink, 7)
    reject(s.prices, target.hyperlink, 0)
    reject(s.prices, target.hyperlink, nil)
    reject(s.prices, target.hyperlink, secret)
    reject(s.prices, "item:102", 1) -- Different cheapest selection.
    reject(s.prices, "item:102", nil) -- Cannot establish the minimum.
    reject(s.prices, "item:102", secret)
    reject(s.classes, target.hyperlink, g.Enum.ItemClass.Questitem)
    reject(s.quality, target.hyperlink, 1)
    reject(s, "invalid", true)
    reject(target, "stackCount", 2)
    reject(target, "itemID", 999)
    reject(target, "itemName", "Different name")
    reject(target, "hyperlink", "item:105")
    reject(target, "quality", 1)
    reject(target, "guid", nil)
    reject(target, "guid", "")
    for _, key in ipairs({ "quality", "itemName", "hyperlink", "itemID", "stackCount", "guid",
        "isLocked", "hasLoot", "hasNoValue", "quest", "purchase", "store", "refund" }) do
        reject(target, key, secret)
    end
    for _, key in ipairs({ "isLocked", "hasLoot", "hasNoValue", "quest", "store", "refund" }) do
        reject(target, key, true)
    end
    reject(target, "purchase", { money = 0, currencyCount = 0, itemCount = 0, refundSeconds = 120 })
    reject(g, "EkoBagsDB", { version = 2 })
    reject(g, "EkoBagsDB", { keep = { [target.itemID] = "Keep" } })
    reject(g, "EkoBagsDB", { version = 1 })
    reject(s, "combat", true)
    reject(s, "combat", secret)
    reject(s, "cursor", "spell")
    reject(s, "cursor", secret)
    reject(s, "merchant", true)
    reject(s, "merchant", secret)
    reject(s, "popup", true)
    reject(M.Merchant, "selling", true)
    reject(M, "failed", true)
    reject(host, "forbidden", true)
    reject(host, "restricted", true)
    reject(panel.confirm, "enabled", false)
    reject(panel.itemName, "text", "Wrong item")
    reject(panel.itemName, "truncated", true)
    reject(panel.warning, "shown", false)
    reject(panel.price, "text", "Wrong price")
    reject(panel.price, "truncated", true)
    reject(g, "StackSplitFrame", g.UIParent)
    reject(g, "InRepairMode", function() return true end)
    reject(g, "SpellIsTargeting", function() return true end)
    reject(g, "IsMouseButtonDown", function() return false end)
    reject(g, "IsMouseButtonDown", function() return true end)
    reject(g, "IsMouseButtonDown", function() error("restricted") end)
    reject(g.C_Cursor, "GetCursorItem", function() return {} end)
    reject(g.C_Cursor, "GetCursorItem", function() return secret end)
    reject(g.C_Container, "GetContainerNumFreeSlots", function() return 0 end)
    reject(g.C_Container, "GetContainerNumFreeSlots", function() return 0, secret end)
    reject(g.C_Container, "GetContainerNumFreeSlots", function() return secret, 0 end)
    reject(g.C_Container, "GetContainerItemID", function() return 99 end)
    reject(g.C_Container, "GetContainerItemQuestInfo", function() return { isActive = true, isQuestItem = false } end)
    reject(g.C_Container, "GetContainerItemQuestInfo", function() return { questID = 5, isQuestItem = false, isActive = false } end)
    reject(g.C_Container, "GetContainerItemQuestInfo", function() return secret end)
    reject(g.C_Container, "GetContainerItemInfo", function() error("unavailable") end)
    reject(g.C_Item, "GetItemGUID", nil)
    reject(g.C_Item, "GetItemInfo", nil)
    reject(g.C_Item, "DeleteItem", nil)
    reject(g.C_Item, "CanBeRefunded", nil)

    -- A changed quantity always needs a new review, even at the same total.
    target.stackCount, s.prices[target.hyperlink] = 2, 3
    reject(target, "stackCount", 1)
    reject(target, "guid", "different")
    reject(panel.itemName, "text", target.itemName)
    reject(panel.warning, "text", M.L.discardWarning)
    reject(panel.confirm.label, "text", M.L.discardConfirm)
    reject(panel.confirm.label, "truncated", true)
    s.preview()
    target.stackCount, s.prices[target.hyperlink] = 3, 2
    expectNoRequest()
    target.stackCount, s.prices[target.hyperlink] = 1, 8
    reject(s.prices, "item:101", nil) -- Missing stack price prevents comparing all slots.

    -- Movement even with the same GUID requires a new preview.
    s.preview()
    s.contents[1][1], s.contents[1][2] = s.contents[1][2], target
    expectNoRequest()
    s.contents[1][1], s.contents[1][2] = target, s.contents[1][1]
    -- A later read changes the previously scanned count without a bag event.
    s.preview()
    local read = g.C_Container.GetContainerItemID
    g.C_Container.GetContainerItemID = function(bag, slot)
        if bag == 2 then target.stackCount = 3 end
        return read(bag, slot)
    end
    expectNoRequest()
    g.C_Container.GetContainerItemID, target.stackCount = read, 1

    -- A fresh press on the visible button is required, even if a dialog is
    -- cancelled and reused between mouse down and mouse up.
    s.preview()
    local confirm = panel.confirm
    confirm.handlers.OnClick(confirm, "LeftButton")
    s.down = true
    s.mouseDown(confirm)
    confirm.handlers.OnClick(confirm, "RightButton")
    s.mouseDown(confirm)
    confirm.handlers.OnLeave(confirm)
    confirm.handlers.OnClick(confirm, "LeftButton")
    s.mouseDown(confirm)
    panel.close.handlers.OnClick(panel.close)
    s.preview()
    confirm.handlers.OnClick(confirm, "LeftButton")
    eq(#s.requests, 0)
    for _, frame in ipairs({ g.TradeFrame, g.BankFrame, g.MerchantFrame }) do
        s.preview()
        frame:Show()
        expectNoRequest()
        frame:Hide()
    end
    for _, event in ipairs({ "PLAYER_REGEN_DISABLED", "BAG_CLOSED", "BAG_UPDATE", "BAG_UPDATE_DELAYED",
        "BAG_SLOT_FLAGS_UPDATED", "ITEM_LOCK_CHANGED", "CURSOR_CHANGED", "DELETE_ITEM_CONFIRM",
        "MERCHANT_SHOW", "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "PLAYER_LEAVING_WORLD" }) do
        s.preview()
        s.fire(event)
        eq(panel:IsVisible(), false)
        expectNoRequest()
        s.fire("PLAYER_REGEN_ENABLED")
    end
    s.preview()
    host:Hide()
    host:Show()
    expectNoRequest()
    s.preview()
    E.Edit(M, "account", "learn", true)
    E.Undo()
    expectNoRequest()
    s.preview()
    M.Rules.set(target.itemID, target.itemName, "keep")
    E.Undo()
    expectNoRequest()
    s.preview()
    g.SlashCmdList.EKOSYSTEM("reset all")
    E.Undo()
    expectNoRequest()
    s.preview()
    M:Disable()
    expectNoRequest()
    eq(button:IsVisible(), false)
    eq(next(M.Discard.events), nil)
    eq(next(M.BagDrops.events), nil)

    -- Known protections skip the item. Unknown prices stop the whole offer.
    s, g, E, M = setup(newClient)
    s.slots[1].store = true
    s.slots[2].quality, s.quality["item:102"] = 2, 2
    M.Rules.set(102, "Gray 102", "sell")
    s.contents[1][1].hasLoot = true
    s.contents[1][2].refund = true
    s.preview()
    eq(g.EkoMerchantsDiscard, nil)
    eq(s.messages[1]:find(M.L.discardNone, 1, true) ~= nil, true)
    s.contents[1][2].refund = false
    s.prices["item:104"] = nil
    panel = s.preview()
    eq(panel.itemName.text, "Gray 105")
    panel:Hide()
    s.contents[1][1].hasLoot = false
    s.preview()
    eq(panel:IsVisible(), false)
    eq(#s.requests, 0)

    -- Blocked, forbidden and thrown requests stop only this action until reload.
    for _, event in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "error", "secret" }) do
        s, g, E, M = setup(newClient)
        g.issecretvalue = function(value) return value == secret end
        E.Edit(M, "account", "quick", true)
        s.onRequest = function()
            if event == "error" then error("restricted") end
            if event == "secret" then return s.fire("ADDON_ACTION_BLOCKED", secret, secret) end
            s.fire(event, M.name, "C_Item.DeleteItem()")
        end
        s.fire("ADDON_ACTION_BLOCKED", "AnotherAddon", "C_Item.DeleteItem()")
        s.preview()
        s.confirm()
        E.Refresh()
        s.fire("BAG_UPDATE_DELAYED")
        s.tick()
        eq(#s.requests, 1)
        eq(M.Discard.button:IsVisible(), false)
        eq(s.dropTarget("keep"):IsVisible(), true)
        eq(not not M.Inventory.saleAvailable(), true)
        eq(#s.sold, 0)
        eq(#s.errors, 0)
    end
    s, g, E, M = setup(newClient, "combined", function(_, env)
        env.C_Item.DeleteItem = nil
    end)
    eq(M.Discard.button, nil)
    E.Edit(M, "account", "quick", true)
    eq(s.dropTarget("keep"):IsVisible(), true)

    -- Keep all three existing hit areas when the warning must use another edge.
    s, g, E, M, host = setup(newClient)
    g.UIParent:SetSize(1280, 720)
    E.Edit(M, "account", "quick", true)
    button = M.Discard.button
    local pair, reset = s.dropTarget("sell"):GetParent(), s.dropTarget("reset")
    host:SetSize(1240, 380)
    host:SetPoint("TOPLEFT", g.UIParent, "TOPLEFT", 20, 0)
    eq(button:IsVisible(), true)
    eq(button.point[5], host:GetBottom()-4)
    eq(reset.point[4], pair.point[4]+40)
    eq(button.point[4], reset.point[4]+40)
    host:SetSize(1240, 710)
    eq(button:IsVisible(), false)
    host:SetSize(430, 200)
    host:SetPoint("TOPLEFT", g.UIParent, "TOPLEFT", 0, -20)
    eq(button.point[4], host:GetRight()+4)
    eq(button:IsVisible(), true)
    -- Blocking rule drops leaves the click-only action available.
    s.fire("ADDON_ACTION_BLOCKED", M.name, "ClearCursor()")
    eq(pair:IsVisible(), false)
    eq(button:IsVisible(), true)
    s.preview()
    s.confirm()
    eq(#s.requests, 1)
    eq(#s.sold, 0)
    eq(#s.errors, 0)
end
