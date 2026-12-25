-- Only Blizzard may open a bag. EkoBags pairs the containers that are already
-- visible, with the same checks in combat.
return function(newClient, eq)
    for _, combat in ipairs({ false, true }) do
        local s = newClient()
        local g, ring = s.env, s.keyring()
        local host = g.ContainerFrameCombinedBags
        s.keysEnabled, s.showKeys = true, true
        g.Constants.InventoryConstants.NumReagentBagSlots = 1
        if not g.ContainerFrame6 then s.reagentBag() end
        local pouch = g.ContainerFrame6
        local slots, reagents, keys = s.addBag(0, 3), s.addBag(5, 2), s.addBag(-1, 4)
        s.contents[5][1], s.contents[-1][2] = { itemID = 301 }, { itemID = 200 }
        local core, bags = s.load(false, "EkoMerchants")
        s.fire("PLAYER_LOGIN")
        local anchored = 0
        g.hooksecurefunc("UpdateContainerFrameAnchors", function() anchored = anchored+1 end)
        core.Edit(bags, "account", "sort", false)
        core.Edit(bags, "account", "slotSize", 150)
        local view = bags.View.panel
        local function check(withReagents, withKeys)
            eq(view:IsVisible(), true)
            eq(slots[1].point[2], host)
            eq(slots[1]:GetScale(), 1.5)
            eq(view.count.text, bags.L.free:format(withReagents and 4 or 3, withReagents and 5 or 3))
            for _, extra in ipairs({ { pouch, reagents[1], withReagents }, { ring, keys[2], withKeys } }) do
                eq(extra[1]:IsShown(), extra[3])
                eq(extra[2]:IsVisible(), extra[3])
                if extra[3] then
                    eq(extra[2].point[2], host)
                    eq(extra[2]:GetScale(), 1.5)
                    eq(extra[1].Bg:IsShown(), false)
                end
            end
            local label = view.labels[1]
            eq(label ~= nil and label:IsVisible(), withKeys)
            if withKeys then eq(label.label.text, bags.L.keyring) end
        end
        -- The finished native pass and the queued pass must agree.
        local function settle(withReagents, withKeys)
            check(withReagents, withKeys)
            s.tick()
            check(withReagents, withKeys)
        end
        local function native(frame, button)
            eq(host:IsShown(), false)
            eq(frame:IsShown(), true)
            eq(frame.Bg:IsVisible(), true)
            eq(frame.CloseButton:IsVisible(), true)
            eq(frame:IsMouseEnabled(), true)
            eq(button:IsVisible(), true)
            eq(button:GetScale(), 1)
            eq(button.point[1], "BOTTOMRIGHT")
        end
        if combat then
            s.combat = true
            s.fire("PLAYER_REGEN_DISABLED")
        end

        -- A backpack click opens the main bags and nothing else.
        g.ToggleBackpack()
        settle(false, false)
        s.fire("BAG_UPDATE_DELAYED")
        s.tick()
        check(false, false)
        eq(s.opens[5], nil)
        eq(s.opens[-1], nil)

        -- The keyring joins and leaves the open window without closing it.
        local height = host:GetHeight()
        g.ToggleBag(-1)
        anchored = 0
        settle(false, true)
        eq(host:GetHeight() > height, true)
        -- Blizzard measured the keyring before it joined. Position it again,
        -- but leave that global pass for after combat.
        eq(anchored > 0, not combat)
        g.ToggleBag(-1)
        settle(false, false)
        eq(host:GetHeight(), height)

        -- With only the main bags open, Blizzard reopens everything.
        g.ToggleAllBags()
        settle(true, false)
        g.ToggleBag(-1)
        settle(true, true)
        g.ToggleBag(5)
        settle(false, true)
        eq(s.opens[5], 1)
        g.OpenBag(5)
        settle(true, true)
        g.ToggleAllBags()
        for _, frame in ipairs({ host, pouch, ring }) do eq(frame:IsShown(), false) end
        s.tick()
        eq(host:IsShown(), false)

        -- An empty keyring still pairs, and an own window remains usable.
        g.ToggleBag(-1)
        native(ring, keys[2])
        s.tick()
        s.tick()
        native(ring, keys[2])
        g.ToggleBackpack()
        settle(false, true)
        local key = s.contents[-1][2]
        s.contents[-1][2] = nil
        s.fire("BAG_UPDATE_DELAYED")
        s.tick()
        eq(view.labels[1]:IsVisible(), false)
        eq(ring:IsShown(), true)
        eq(host:IsShown(), true)
        s.contents[-1][2] = key
        s.fire("BAG_UPDATE_DELAYED")
        s.tick()
        check(false, true)

        -- The close button takes the paired bags with it, even in combat.
        view.close.handlers.OnClick(view.close)
        eq(host:IsShown(), false)
        eq(ring:IsShown(), false)
        s.tick()

        -- A backpack toggle hides the paired slots at once. Combat only delays
        -- closing their containers, and the keyring stays usable meanwhile.
        g.OpenAllBags()
        g.ToggleBag(-1)
        settle(true, true)
        g.ToggleBackpack()
        eq(reagents[1]:IsVisible(), false)
        eq(keys[2]:IsVisible(), false)
        s.tick()
        eq(ring:IsShown(), combat)
        eq(pouch:IsShown(), combat)
        if combat then g.ToggleBag(-1) end
        g.ToggleBag(-1)
        native(ring, keys[2])
        eq(reagents[1]:IsVisible(), false)
        if combat then
            s.combat = false
            s.fire("PLAYER_REGEN_ENABLED")
        end
        s.tick()
        native(ring, keys[2])
        eq(pouch:IsShown(), false)
        eq(pouch.Bg:IsShown(), true)
        g.CloseAllBags()
        s.tick()
        eq(table.concat(s.addonCalls, ","), "")
        eq(s.sorts, 0)
        eq(#s.errors, 0)
    end
end
