local install = dofile("tests/bags/fixtures/character_bank.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local g, state = s.env, install(s, forever)
    local api, c = g.C_Bank, g.C_Container
    local a, b = state.addTab(2), state.addTab(4)
    a[1], b[2] = state.item(3, 5), state.item(4, 17)
    local E, B = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    state.open()
    s.tick()
    local saved = B.BankHistory.saved
    local good = saved()
    eq(#good.items, 2)
    -- Bad ordinals and page boundaries must never hide or duplicate stacks
    -- in a plausible-looking grid. Browsing cannot repair the saved data.
    local function corrupt(owner, key, value)
        local original = owner[key]
        owner[key] = value
        eq(saved(), nil)
        eq(E.db.bankHistory["Player-1"], good)
        owner[key] = original
        eq(saved(), good)
    end
    corrupt(good, "capacity", 1000000)
    if forever then
        -- A stale carried balance must never invalidate saved bank items.
        good.copper = -1
        eq(saved(), good)
        eq(good.copper, -1)
        good.copper = nil
    else
        corrupt(good, "copper", -1)
    end
    corrupt(good.items[2], "position", nil)
    corrupt(good.items[2], "position", good.items[1].position)
    corrupt(good.items[2], "position", good.capacity+1)
    if not forever then
        corrupt(good.sections[1], "last", 0)
        corrupt(good.sections[2], "last", good.capacity-1)
        corrupt(good.sections[1], "name", {})
    end
    local opaque = setmetatable({}, {
        __index = function() error("restricted field") end,
        __tostring = function() error("restricted string") end,
    })
    g.issecretvalue = function(value) return value == opaque end
    local function invalid(owner, key, value)
        local original = owner[key]
        owner[key] = value
        s.fire("BAG_UPDATE_DELAYED")
        owner[key] = original
        eq(saved(), good)
    end
    local function restricted() return opaque end
    local function failure() error("unavailable") end
    local function denied() return false end
    local reads = state.reads
    invalid(state, "interaction", g.Enum.PlayerInteractionType.AccountBanker)
    invalid(g.BankFrame, "bankType", 2)
    invalid(g.BankFrame, "forbidden", true)
    invalid(g.BankFrame, "shown", false)
    invalid(g.BankFrame, "GetActiveBankType", restricted)
    invalid(g.BankFrame, "IsForbidden", restricted)
    invalid(g.BankFrame, "IsVisible", restricted)
    invalid(g.C_PlayerInteractionManager, "IsInteractingWithNpcOfType", restricted)
    invalid(api, "CanUseBank", denied)
    invalid(api, "CanViewBank", denied)
    invalid(api, "CanUseBank", restricted)
    invalid(api, "CanViewBank", restricted)
    invalid(api, "FetchBankLockedReason", restricted)
    invalid(state, "lock", 2)
    invalid(s, "combat", true)
    invalid(s, "cursor", opaque)
    invalid(g, "UnitGUID", restricted)
    invalid(g, "UnitGUID", failure)
    invalid(g, "UnitGUID", function() return "Player-2" end)
    invalid(api, "FetchPurchasedBankTabData", nil)
    invalid(api, "FetchPurchasedBankTabData", failure)
    invalid(api, "FetchPurchasedBankTabData", restricted)
    invalid(api, "FetchNumPurchasedBankTabs", restricted)
    invalid(api, "ShouldUsePlayerBagsInBank", restricted)
    invalid(api, "ShouldUsePlayerBagsInBank", failure)
    invalid(state, "count", 0)
    invalid(state, "count", 3)
    invalid(state, "tabs", { state.tabs[1] })
    invalid(state, "tabs", {})
    invalid(state.tabs, 2, nil)
    invalid(state.tabs, 1, opaque)
    invalid(state.tabs[1], "bankType", 2)
    invalid(state.tabs[1], "bankType", opaque)
    invalid(state.tabs[1], "ID", opaque)
    invalid(state.tabs[1], "ID", 0)
    invalid(state.tabs[1], "ID", 15)
    eq(state.reads, reads)
    invalid(state.tabs[2], "ID", 6)
    invalid(state.tabs[2], "ID", 15)
    invalid(s.sizes, 6, 0)
    invalid(s.sizes, 7, 0)
    invalid(s.sizes, 7, 1.5)
    invalid(s.sizes, 7, opaque)
    invalid(s.sizes, 7, 1000000)
    invalid(c, "GetContainerNumFreeSlots", function() return 0 end)
    invalid(c, "GetContainerNumFreeSlots", restricted)
    invalid(c, "GetContainerItemInfo", function() end)
    invalid(c, "GetContainerItemInfo", restricted)
    invalid(c, "GetContainerItemInfo", failure)
    invalid(c, "GetContainerItemID", function() end)
    invalid(c, "GetContainerItemID", function() return 3 end)
    invalid(c, "GetContainerItemID", restricted)
    invalid(g, "GetServerTime", restricted)
    for _, key in ipairs({ "itemID", "itemName", "iconFileID", "stackCount", "isLocked" }) do
        invalid(b[2], key, nil)
        invalid(b[2], key, opaque)
    end
    invalid(b[2], "itemName", "")
    invalid(b[2], "stackCount", 0)
    invalid(b[2], "stackCount", 2.5)
    invalid(b[2], "quality", opaque)
    invalid(b[2], "iconFileID", 0)
    invalid(b[2], "isLocked", true)
    invalid(b[2], "itemID", -1)
    eq(state.foreign, 0)

    -- A link only feeds the tooltip. Without a readable one, keep the stack.
    local link = b[2].hyperlink
    for _, value in ipairs({ opaque, "", 7, false }) do
        b[2].hyperlink = value
        s.fire("BAG_UPDATE", 7)
        eq(saved() ~= good, true)
        eq(#saved().items, 2)
        eq(saved().items[2].id, 4)
        eq(saved().items[2].link, nil)
        good = saved()
    end
    b[2].hyperlink = nil
    s.fire("BAG_UPDATE", 7)
    eq(saved().items[2].link, nil)
    b[2].hyperlink = link
    s.fire("BAG_UPDATE", 7)
    eq(saved().items[2].link, link)
    good = saved()
    good.items[2].link = {}
    eq(saved(), good)
    good.items[2].link = link

    -- One bad tab invalidates the whole observation, including a reported
    -- reduction of purchased tabs. A later successful load can replace it.
    state.count, state.tabs[2] = 1, nil
    a[1] = state.item(22)
    s.fire("BANK_TABS_CHANGED", 0)
    eq(saved(), good)
    state.count, state.tabs[2] = 2, { ID = 7, bankType = 0 }
    b[2].itemName = nil
    s.fire("BAG_UPDATE", 6)
    eq(saved(), good)
    b[2].itemName = "Loaded"
    s.fire("ITEM_DATA_LOAD_RESULT", 4, false)
    s.fire("ITEM_DATA_LOAD_RESULT", 3, true)
    eq(saved(), good)
    s.fire("ITEM_DATA_LOAD_RESULT", 4, true)
    eq(saved().items[1].id, 22)
    eq(saved().items[2].name, "Loaded")
    good = saved()

    -- Only a known missing bag on a player-bag bank can have zero slots.
    state.addTab(0)
    state.bags[3] = true
    s.fire("BAG_CONTAINER_UPDATE")
    eq(saved(), good)
    state.bags[3] = opaque
    s.fire("BAG_CONTAINER_UPDATE")
    eq(saved(), good)
    state.bags[3] = false
    s.fire("BAG_CONTAINER_UPDATE")
    eq(saved().tabs, forever and 3 or 2)
    eq(saved().capacity, 6)
    s.sizes[8], state.bags[3] = 3, true
    s.fire("BAG_CONTAINER_UPDATE")
    eq(saved().tabs, 3)
    eq(saved().capacity, 9)
    good = saved()

    -- Loss of access during a read or a close inside the read retires it.
    local item = c.GetContainerItemInfo
    c.GetContainerItemInfo = function(...)
        state.denied = true
        return item(...)
    end
    s.fire("BAG_UPDATE", 7)
    eq(saved(), good)
    state.denied = nil
    c.GetContainerItemInfo = function(...)
        s.fire("BANKFRAME_CLOSED")
        return item(...)
    end
    s.fire("BAG_UPDATE", 7)
    eq(saved(), good)
    c.GetContainerItemInfo = item
    state.close()
    state.open()
    good = saved()
    s.fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", state.interaction)
    s.fire("BAG_UPDATE", 7)
    s.tick()
    eq(saved(), good)
    state.close()
    state.open()
    good = saved()
    s.fire("ADDON_ACTION_BLOCKED", "EkoBags", "GetContainerItemInfo()")
    a[1] = state.item(777)
    s.fire("BAG_UPDATE", 6)
    s.tick()
    eq(saved(), good)
    state.close()
    state.open()
    B:Disable()
    good = saved()
    reads = state.reads
    s.fire("BANKFRAME_OPENED")
    s.fire("BAG_UPDATE", 7)
    g.BankFrame:SetTab(0)
    s.tick()
    eq(saved(), good)
    eq(state.reads, reads)
    eq(B.active, false)
    eq(#s.errors, 0)
end
