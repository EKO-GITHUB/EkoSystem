local install = dofile("tests/bags/fixtures/character_bank.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local g, state = s.env, install(s, forever)
    local types = g.Enum.PlayerInteractionType
    local first, second = state.addTab(4), state.addTab(6)
    first[4], second[1] = state.item(1, 7), state.item(2)
    local E, B = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    local saved = B.BankHistory.saved
    -- Neither a visible frame nor a stray event is authority to read a bank.
    state.interaction = types.Banker
    g.BankFrame:SetTab(0)
    g.BankFrame:Show()
    s.fire("BAG_UPDATE", 6)
    s.fire("PLAYERBANKSLOTS_CHANGED", 1)
    s.fire("BAG_UPDATE_DELAYED")
    state.interaction = nil
    s.fire("BANKFRAME_OPENED")
    s.tick()
    eq(state.reads, 0)
    state.close()
    for _, interaction in ipairs({ types.AccountBanker, types.GuildBanker }) do
        state.open(0, interaction)
        s.fire("BAG_UPDATE", 6)
        s.tick()
        state.close()
    end
    state.open(2)
    s.tick()
    eq(state.reads, 0)
    eq(E.db.bankHistory, nil)
    g.BankFrame:SetTab(0)
    eq(#saved().items, 2)
    eq(saved().capacity, 10)
    eq(saved().items[1].position, 4)
    eq(saved().items[2].position, 5)
    if forever then
        eq(saved().sections, nil)
    else
        eq(saved().sections[1].last, 4)
        eq(saved().sections[2].last, 10)
        eq(saved().sections[1].ID, nil)
    end
    eq(saved().items[1].id, 1)
    eq(saved().items[2].id, 2)
    eq(saved().items[1].count, 7)
    eq(saved().items[1].bag, nil)
    eq(saved().items[1].slot, nil)
    eq(saved().items[1].hyperlink, nil)
    eq(saved().items[1].link, "item:1")
    local before = saved()
    first[4].stackCount = 5
    eq(before.items[1].count, 7)
    g.BankFrame:SetTab(2)
    s.fire("BAG_UPDATE_DELAYED")
    eq(saved(), before)
    state.close()

    -- The open event can arrive before the panel. Character-only bankers
    -- follow the same capture path. The carried bag view can stay closed.
    state.interaction = types.CharacterBanker
    s.fire("BANKFRAME_OPENED")
    eq(saved(), before)
    g.BankFrame.bankType = 0
    g.BankFrame:Show()
    s.tick()
    eq(saved().items[1].count, 5)
    eq(g.ContainerFrameCombinedBags:IsShown(), false)
    local reads = state.reads
    s.fire("BAG_UPDATE", 0)
    s.fire("BAG_UPDATE", 15)
    s.fire("ITEM_LOCK_CHANGED", 16, 1)
    s.fire("BANK_TABS_CHANGED", 2)
    eq(state.reads, reads)
    local third = state.addTab(8)
    third[2] = state.item(20, 10)
    s.fire("BANK_TABS_CHANGED", 0)
    eq(#saved().items, 3)
    eq(saved().tabs, 3)
    eq(saved().capacity, 18)
    eq(saved().items[3].position, 12)
    first[4] = nil
    s.fire("PLAYERBANKSLOTS_CHANGED", 4)
    eq(#saved().items, 2)
    eq(saved().items[1].id, 2)
    second[1].isLocked = true
    second[1].stackCount = 17
    s.fire("BAG_UPDATE", 7)
    eq(saved().items[1].count, 1)
    second[1].isLocked = false
    s.fire("ITEM_LOCK_CHANGED", 7, 1)
    eq(saved().items[1].count, 17)
    s.cursor = "item"
    second[1] = nil
    s.fire("BAG_UPDATE", 7)
    eq(#saved().items, 2)
    s.cursor = nil
    s.fire("CURSOR_CHANGED")
    eq(#saved().items, 1)
    -- No timer, delayed event or close-time read is needed for the final withdrawal.
    g.BankFrame:SetTab(0)
    third[2] = nil
    s.fire("BAG_UPDATE", 8)
    state.close()
    before = saved()
    eq(#before.items, 0)
    reads = state.reads
    first[1] = state.item(101)
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(saved(), before)
    eq(state.reads, reads)

    -- Closing and immediately reopening invalidates pending work from the first visit.
    state.open()
    state.close()
    state.open()
    eq(saved().items[1].id, 101)
    reads = state.reads
    s.tick()
    eq(state.reads-reads, 3)
    state.close()
    before = saved()
    first[1] = nil
    state.open()
    eq(saved(), before)
    first[1] = state.item(102)
    s.tick()
    eq(saved().items[1].id, 102)
    state.close()
    eq(state.foreign, 0)
    eq(s.sorts, 0)
    eq(#s.sold, 0)
    eq(#s.errors, 0)

    -- A new client can browse the saved character without any live bank API.
    local reload = newClient()
    local r = reload.env
    r.EkoUIDB = E.db
    local core, module = reload.load(false, "EkoMerchants")
    reload.fire("PLAYER_LOGIN")
    r.ContainerFrameCombinedBags:Show()
    reload.tick()
    local button = module.View.panel.bank
    button.handlers.OnClick(button)
    local f = r.EkoBagsBankBrowser
    eq(f.slots[1].item.name, "Item 102")
    eq(f.slots[1].icon.texture, 10102)
    r.SlashCmdList.EKOSYSTEM("reset all")
    eq(core.db.bankHistory, nil)
    eq(f.empty.text, module.L.bankFirst)
    eq(f.slots[1].item, nil)
    core.Undo()
    eq(f.slots[1].item.name, "Item 102")
    r.UnitGUID = function() return "Player-2" end
    reload.fire("PLAYER_ENTERING_WORLD")
    reload.tick()
    eq(f.empty.text, module.L.bankFirst)
    eq(f.slots[1].icon.texture, nil)
    eq(module.BankHistory.saved(), nil)
    eq(core.db.bankHistory["Player-1"].items[1].id, 102)
    eq(#reload.errors, 0)

    local other = newClient()
    local alt = install(other, forever)
    other.env.EkoUIDB = E.db
    other.env.UnitGUID = r.UnitGUID
    alt.addTab(2)[1] = alt.item(555)
    local account, addon = other.load(false, "EkoMerchants")
    other.fire("PLAYER_LOGIN")
    alt.open()
    eq(addon.BankHistory.saved().items[1].id, 555)
    eq(account.db.bankHistory["Player-1"].items[1].id, 102)
    eq(account.db.bankHistory["Player-2"].items[1].id, 555)
    other.env.SlashCmdList.EKOSYSTEM("reset all")
    other.tick()
    eq(account.db.bankHistory, nil)
    account.Undo()
    eq(addon.BankHistory.saved().items[1].id, 555)
    eq(#other.errors, 0)
end
