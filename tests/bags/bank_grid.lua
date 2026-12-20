local install = dofile("tests/bags/fixtures/character_bank.lua")

local function click(button)
    button.handlers.OnClick(button)
end

local function legacy(newClient, eq, forever)
    local s = newClient()
    local E, B = s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    local old = { time = 123456, tabs = 3, items = {} }
    if forever then old.copper = 45678 end
    for i = 1, 200 do
        old.items[i] = { id = i, icon = 1000+i, name = "Item "..i, count = 2 }
    end
    E.db.bankHistory = { ["Player-1"] = old }
    E.Edit(B, "account", "empty", "summary")
    s.env.ContainerFrameCombinedBags:Show()
    s.tick()
    click(B.View.panel.bank)
    local f = s.env.EkoBagsBankBrowser
    eq(f.slots[1].item.name, "Item 1")
    eq(f.summary:IsShown(), false)
    if forever then
        eq(f.money, nil)
        eq(old.copper, 45678)
    else
        eq(f.money.text, "")
    end
    f.search:SetText("Item 200")
    eq(f.index, #f.pages)
    eq(f.slots[f.pages[f.index].size].item.name, "Item 200")
    eq(old.items[1].position, nil)
    eq(old.capacity, nil)
    eq(E.db.bankHistory["Player-1"], old)
    eq(#s.errors, 0)
end

return function(newClient, eq, forever)
    legacy(newClient, eq, forever)
    local s = newClient()
    local g, state = s.env, install(s, forever)
    local size = forever and 88 or 98
    local first = state.addTab(forever and 60 or size)
    local last = state.addTab(forever and 40 or size)
    first[1], first[3] = state.item(1), state.item(3, 10)
    if forever then last[28] = state.item(4) end
    last[forever and 29 or 1] = state.item(5)
    last[forever and 40 or size] = state.item(6, 250, "Final stack")
    s.addBag(0, 3)
    s.money = 777
    local E, B, M = s.load()
    s.fire("PLAYER_LOGIN")
    E.Edit(B, "account", "sort", false)
    state.open()
    s.tick()
    state.close()
    g.UIParent:SetSize(800, 432)
    g.ContainerFrameCombinedBags:Show()
    s.tick()
    s.money = 888
    s.fire("PLAYER_MONEY")
    local saved = B.BankHistory.saved()
    eq(E.db.bagMoney["Player-1"].copper, 888)
    if forever then
        eq(saved.copper, nil)
    else
        eq(saved.copper, 777)
    end
    eq(saved.capacity, forever and 100 or 196)
    local button = B.View.panel.bank
    click(button)
    local f = g.EkoBagsBankBrowser
    local function change(name, value)
        E.Edit(B, "account", name, value)
        s.tick()
    end
    local function bounds()
        eq(f:GetHeight()*f:GetScale() <= g.UIParent:GetHeight()-31, true)
        eq(f:GetWidth()*f:GetScale() <= g.UIParent:GetWidth()-31, true)
        for i = 1, size do
            local tile = f.slots[i]
            local scale = tile:GetScale()
            local _, parent, _, x, y = tile:GetPoint()
            eq(tile:IsVisible(), true)
            eq(parent, f)
            eq(scale >= 0.8 and scale <= 1.5, true)
            eq(tile.count:GetScale(), 1/scale)
            eq(x*scale >= 22 and (x+37)*scale <= f:GetWidth()-22, true)
            local top = not forever and f:GetWidth() < 680 and 116 or 88
            eq(-y*scale >= top and (37-y)*scale <= f:GetHeight()-f.notice:GetHeight()-48, true)
        end
    end
    if forever then
        eq(f.money, nil)
    else
        eq(f.money.text, "777")
    end
    eq(f.divider:IsVisible(), true)
    eq(f.notice.point[3], 42)
    eq(f.slots[2].item, nil)
    eq(f.slots[3].item.id, 3)
    eq(f.slots[size].item and f.slots[size].item.id, forever and 4 or nil)
    eq(f.page.text, "1 / 2")
    eq(f.prev:IsEnabled(), false)
    change("bankSlotSize", 150)
    for _, columns in ipairs({ 6, 20, "auto" }) do
        change("bankColumns", columns)
        bounds()
    end
    change("bankSlotSize", 80)
    change("bankReverse", true)
    bounds()
    eq(f.slots[size].item.id, 1)
    change("bankEmpty", "summary")
    eq(f.summary.number.text, "+"..(size - (forever and 3 or 2)))
    eq(f.slots[1].item.id, forever and 4 or 3)
    eq(f.slots[1]:GetScale(), 0.8)
    eq(f.summary:GetWidth(), 37*0.8)
    eq(f.slots[size]:IsShown(), false)
    eq(f.slots[size].item, nil)
    change("bankEmpty", "none")
    eq(f.summary:IsShown(), false)
    eq(f.slots[forever and 4 or 3]:IsShown(), false)
    change("bankEmpty", "slots")
    change("bankReverse", false)
    bounds()
    click(button)

    -- From here on even a successful read of a live slot would be a bug.
    local calls = 0
    local function forbidden()
        calls = calls+1
        error("accessed live inventory")
    end
    for _, key in ipairs({ "GetContainerNumSlots", "GetContainerNumFreeSlots", "GetContainerItemInfo",
        "GetContainerItemID", "PickupContainerItem", "UseContainerItem", "SortBags" }) do
        g.C_Container[key] = forbidden
    end
    for key in pairs(g.C_Bank) do g.C_Bank[key] = forbidden end
    g.C_Item.GetItemInfo, g.GetMoney = forbidden, forbidden
    click(button)
    eq(f.index, 1)
    f.search:SetText("final")
    eq(f.index, 2)
    eq(f.slots[1].item.id, 5)
    eq(f.slots[1].searchOverlay:IsShown(), true)
    local endTile = f.slots[forever and 12 or size]
    eq(endTile.searchOverlay:IsShown(), false)
    eq(endTile.count.text, "250")
    endTile.handlers.OnEnter(endTile)
    eq(g.GameTooltip.text, "Final stack")
    s.bindings.J = "EKOMERCHANT_TOGGLE_JUNK"
    s.mouseFocus = endTile
    s.key("J")
    eq(M.Rules.get(6), nil)
    eq(#s.sold, 0)
    s.cursor = "item"
    click(f.prev)
    bounds()
    eq(f.slots[1].item.id, 1)
    eq(f.slots[1].searchOverlay:IsShown(), true)
    eq(g.GameTooltip:IsShown(), false)
    click(f.next)
    eq(f.slots[1].item.id, 5)
    eq(s.cursor, "item")
    click(button)
    eq(calls, 0)
    eq(s.sorts, 0)
    eq(#s.errors, 0)
end
