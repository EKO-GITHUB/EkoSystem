return function(newClient, eq)
    local s = newClient()
    local g, ring = s.env, s.keyring()
    local host = g.ContainerFrameCombinedBags
    g.Constants.InventoryConstants.NumReagentBagSlots = 1
    if not g.ContainerFrame6 then s.reagentBag() end
    s.keysEnabled, s.showKeys = true, true

    local function slots(id, count)
        local buttons = s.addBag(id, count)
        for _, button in ipairs(buttons) do
            button.BagIndicator = button:CreateTexture()
            button.BagIndicator:Hide()
        end
        s.contents[id][1] = { itemID = 200 }
        return buttons
    end
    local pack, reagents, keys = slots(0, 2), slots(5, 3), slots(-1, 4)
    local tooltip
    local function barButton(name)
        local slot = g.CreateFrame("ItemButton", name, g.UIParent)
        slot:SetScript("OnEnter", function() tooltip = slot end)
        slot:SetScript("OnLeave", function() tooltip = nil end)
        return slot
    end
    local reagent = barButton("CharacterReagentBag0Slot")
    local key = barButton("KeyRingButton")
    local function hover(slot)
        local previous = s.mouseFocus
        s.mouseFocus = slot
        if previous then previous.handlers.OnLeave(previous) end
        if slot then slot.handlers.OnEnter(slot) end
        eq(tooltip, slot)
    end
    local function check(group)
        for _, list in ipairs({ pack, reagents, keys }) do
            for _, button in ipairs(list) do
                eq(button.BagIndicator:IsShown(), group == list and button:IsVisible())
            end
        end
    end
    local E, B = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    E.Edit(B, "account", "sort", false)
    hover(reagent)
    check(nil)
    g.OpenAllBags()
    g.ToggleBag(-1)
    s.tick()
    check(reagents) -- Opening the bag under the pointer also highlights empty slots.
    for _, mode in ipairs({ "all", "regular", "separate" }) do
        E.Edit(B, "account", "mode", mode)
        s.tick()
        hover(key)
        check(keys)
        hover(reagent)
        check(reagents)
        hover(nil)
        check(nil)
    end
    hover(key)
    E.Edit(B, "account", "empty", "summary")
    s.tick()
    check(keys)
    s.cursor = "item"
    s.fire("CURSOR_CHANGED")
    s.tick()
    check(keys)
    key:Hide()
    check(nil)
    key:Show()
    hover(key)
    local released = table.remove(ring.buttons)
    s.fire("BAG_CONTAINER_UPDATE")
    s.tick()
    eq(released.BagIndicator:IsShown(), false)
    table.insert(ring.buttons, released)
    -- If the pool reuses the container before the next layout, the former
    -- assignment must never light up another bag.
    local getBag = ring.GetBagID
    ring.GetBagID = function() return 3 end
    hover(key)
    check(nil)
    ring.GetBagID = getBag
    s.contents[-1][1] = nil
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    check(nil)
    s.contents[-1][1] = { itemID = 200 }
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    check(keys)
    hover(reagent)
    g.CloseBag(5)
    check(nil)
    g.OpenBag(5)
    s.tick()
    check(reagents)
    host:Hide()
    check(nil)
    hover(nil)
    host:Show()
    s.tick()
    check(nil)

    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    keys[1].protected = true
    hover(key)
    eq(keys[1].BagIndicator:IsShown(), false)
    hover(nil)
    keys[1].protected = false
    hover(key)
    check(keys)
    hover(nil)
    check(nil)
    g.issecretvalue = function(value) return value == keys[1].BagIndicator end
    hover(key)
    eq(keys[1].BagIndicator:IsShown(), false)
    eq(keys[2].BagIndicator:IsShown(), true)
    g.issecretvalue = nil
    hover(nil)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    s.tick()
    reagents[2].BagIndicator.forbidden = true
    reagents[3].BagIndicator = nil
    hover(reagent)
    eq(reagents[1].BagIndicator:IsShown(), true)
    eq(reagents[2].BagIndicator:IsShown(), false)
    hover(nil)
    pack[1].BagIndicator:Show()
    keys[1].BagIndicator:Show()
    hover(key)
    B:Disable()
    eq(pack[1].BagIndicator:IsShown(), true)
    eq(keys[1].BagIndicator:IsShown(), true)
    eq(keys[2].BagIndicator:IsShown(), false)
    hover(reagent)
    eq(reagents[1].BagIndicator:IsShown(), false)
    eq(#s.errors, 0)
    eq(s.sorts, 0)
end
