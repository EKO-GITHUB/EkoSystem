local install = dofile("tests/bags/fixtures/character_bank.lua")

-- Saved stacks show the game's own tooltip, never a copy built from the save.
return function(newClient, eq, forever)
    local s = newClient()
    local g = s.env
    local state = install(s, forever)
    local tip = g.GameTooltip
    local pet = g.CreateFrame("Frame")
    pet:Hide()
    g.BattlePetTooltip = pet
    g.BattlePetToolTip_ShowLink = function(link)
        eq(tip.owner ~= nil, true)
        eq(tip.anchor, "ANCHOR_RIGHT")
        pet.link = link
        pet:Show()
        return true
    end
    local sword = "|cffa335ee|Hitem:19019:1900::::::20:::::|h[Item 1]|h|r"
    local cage = "|cff0070dd|Hbattlepet:868:1:3:158:10:12:0|h[Item 2]|h|r"
    local first, second = state.addTab(4), state.addTab(4)
    first[1], first[2], first[3] = state.item(1), state.item(2), state.item(3, 8)
    first[1].hyperlink, first[2].hyperlink = sword, cage
    second[1] = state.item(4)
    s.addBag(0, 3)
    local E, B = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    E.Edit(B, "account", "sort", false)
    state.open()
    s.tick()
    state.close()
    g.ContainerFrameCombinedBags:Show()
    s.tick()
    local button = B.View.panel.bank
    button.handlers.OnClick(button)
    local f = g.EkoBagsBankBrowser
    local item, caged, stack, empty = f.slots[1], f.slots[2], f.slots[3], f.slots[4]
    local items = B.BankHistory.saved().items
    local function enter(slot) slot.handlers.OnEnter(slot) end
    local function leave(slot)
        slot.handlers.OnLeave(slot)
        eq(tip:IsShown(), false)
        eq(pet:IsShown(), false)
        eq(slot.events.MODIFIER_STATE_CHANGED, nil)
    end
    local function named(slot)
        eq(tip.link, nil)
        eq(tip.itemID, nil)
        eq(tip.text, slot.item.name)
        eq(tip.hint, B.L.bankQuantity:format(slot.item.count))
        eq(tip:IsOwned(slot), true)
    end

    -- The full link carries the enchant. Nothing is added to the tooltip.
    enter(item)
    eq(tip:IsShown(), true)
    eq(tip:IsOwned(item), true)
    eq(tip.link, sword)
    eq(tip.text, nil)
    eq(tip.hint, nil)
    -- Refill it when the compare key changes, only while it is ours.
    tip.link = nil
    s.fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
    eq(tip.link, sword)
    tip:SetOwner(button)
    tip:SetText("Other")
    s.fire("MODIFIER_STATE_CHANGED", "LSHIFT", 0)
    eq(tip.text, "Other")
    eq(tip:IsOwned(button), true)
    item.handlers.OnLeave(item)
    eq(tip.text, "Other")
    eq(tip:IsShown(), true)
    tip:Hide()
    enter(empty)
    eq(tip:IsShown(), false)
    eq(empty.events.MODIFIER_STATE_CHANGED, nil)
    leave(empty)

    -- A caged pet has a separate native tooltip.
    enter(caged)
    eq(pet:IsShown(), true)
    eq(pet.link, cage)
    eq(tip:IsShown(), false)
    pet.link = nil
    s.fire("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
    eq(pet.link, nil)
    leave(caged)
    -- Leave a pet tooltip opened elsewhere alone.
    pet:Show()
    enter(stack)
    stack.handlers.OnLeave(stack)
    eq(pet:IsShown(), true)
    pet:Hide()
    local showPet = g.BattlePetToolTip_ShowLink
    for _, broken in ipairs({ function() return false end, function() error("pet") end, false }) do
        g.BattlePetToolTip_ShowLink = broken
        enter(caged)
        eq(tip.itemID, 2)
        eq(tip.link, nil)
        leave(caged)
    end
    g.BattlePetToolTip_ShowLink = showPet

    -- Older saves and unusable links describe the base item.
    for _, link in ipairs({ false, "", 7, {} }) do
        items[3].link = link
        enter(stack)
        eq(tip.link, nil)
        eq(tip.itemID, 3)
        eq(tip.text, nil)
        leave(stack)
    end
    items[3].link = nil
    enter(stack)
    eq(tip.itemID, 3)
    leave(stack)

    -- With no native description, keep the saved name and quantity.
    local byLink, byID = tip.SetHyperlink, tip.SetItemByID
    local function silent(self) self:Hide() end
    local function failure() error("unavailable") end
    items[3].link = "item:3"
    tip.SetHyperlink = failure
    enter(stack)
    eq(tip.itemID, 3)
    leave(stack)
    for _, broken in ipairs({ silent, failure, false }) do
        tip.SetHyperlink, tip.SetItemByID = broken, broken
        enter(stack)
        named(stack)
        leave(stack)
    end
    tip.SetHyperlink, tip.SetItemByID = byLink, byID

    -- A redraw under the pointer follows the new item or clears the tooltip.
    enter(item)
    item:SetItem(items[2])
    eq(tip:IsShown(), false)
    eq(pet:IsShown(), true)
    item:SetItem(items[3])
    eq(pet:IsShown(), false)
    eq(tip.link, "item:3")
    item:SetItem(items[2])
    item:SetItem(nil)
    eq(pet:IsShown(), false)
    eq(tip:IsShown(), false)
    B.BankBrowser.refresh()
    if not forever then
        enter(item)
        f.next.handlers.OnClick(f.next)
        eq(tip.link, "item:4")
        f.prev.handlers.OnClick(f.prev)
        eq(tip.link, sword)
        leave(item)
        enter(caged)
        f.next.handlers.OnClick(f.next)
        eq(caged.item, nil)
        eq(pet:IsShown(), false)
        f.prev.handlers.OnClick(f.prev)
    end

    -- Closing the window or entering combat dismisses either tooltip.
    for _, slot in ipairs({ item, caged }) do
        enter(slot)
        f.close.handlers.OnClick(f.close)
        eq(tip:IsShown(), false)
        eq(pet:IsShown(), false)
        eq(slot.events.MODIFIER_STATE_CHANGED, nil)
        button.handlers.OnClick(button)
        enter(slot)
        s.combat = true
        s.fire("PLAYER_REGEN_DISABLED")
        eq(f:IsVisible(), false)
        eq(tip:IsShown(), false)
        eq(pet:IsShown(), false)
        s.combat = false
        s.fire("PLAYER_REGEN_ENABLED")
        button.handlers.OnClick(button)
    end
    eq(item.handlers.OnClick, nil)
    eq(state.foreign, 0)
    eq(s.sorts, 0)
    eq(#s.errors, 0)
end
