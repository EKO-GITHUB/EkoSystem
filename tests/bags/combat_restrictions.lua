return function(newClient, eq)
    local function prepare()
        local s = newClient()
        local g, ring = s.env, s.keyring()
        s.keysEnabled, s.showKeys = true, true
        s.addBag(0, 3)
        local keys = s.addBag(-1, 4)
        s.contents[-1][2] = { itemID = 200 }
        local _, bags = s.load(false, "EkoMerchants")
        s.fire("PLAYER_LOGIN")
        s.combat = true
        s.fire("PLAYER_REGEN_DISABLED")
        return s, g, ring, keys, g.ContainerFrameCombinedBags, bags.View.panel
    end
    local function recover(s, host, keys)
        s.combat = false
        s.fire("PLAYER_REGEN_ENABLED")
        s.tick()
        eq(keys[2]:IsVisible(), true)
        eq(keys[2].point[2], host)
        eq(s.sorts, 0)
        eq(#s.errors, 0)
    end
    -- A keyring that is already open must be safe before the bags can join it.
    for _, reason in ipairs({ "stack", "protected", "restricted", "forbidden", "secret", "slot", "slotID" }) do
        local s, g, ring, keys, host, view = prepare()
        g.ToggleBag(-1)
        s.tick()
        eq(host:IsShown(), false)
        eq(ring.Bg:IsVisible(), true)
        local shown, bagID = ring.IsShown, keys[1].GetBagID
        local value = {}
        if reason == "stack" then g.ContainerFrameContainer.protected = true
        elseif reason == "slot" then keys[1].protected = true
        elseif reason == "slotID" then
            g.issecretvalue = function(v) return v == value end
            keys[1].GetBagID = function() return value end
        elseif reason == "secret" then
            g.issecretvalue = function(v) return v == value end
            ring.IsShown = function() return value end
        else
            ring[reason] = true
            if reason == "forbidden" then ring.IsShown = function() error("read a forbidden frame") end end
        end
        g.ContainerFrame_GenerateFrame(host)
        s.tick()
        s.fire("BAG_UPDATE_DELAYED")
        s.tick()
        eq(view:IsVisible(), false)
        eq(host.Bg:IsShown(), true)
        eq(ring.Bg:IsShown(), true)
        eq(keys[2].point[1], "BOTTOMRIGHT")
        g.issecretvalue, ring.IsShown, keys[1].GetBagID = nil, shown, bagID
        g.ContainerFrameContainer.protected, keys[1].protected = false, false
        ring.protected, ring.forbidden, ring.restricted = false, false, false
        recover(s, host, keys)
        eq(view:IsVisible(), true)
        eq(ring.Bg:IsShown(), false)
    end

    -- Check again when Blizzard opens the keyring beside a styled window.
    for _, reason in ipairs({ "newButton", "changedHost" }) do
        local s, g, ring, keys, host, view = prepare()
        g.ToggleBackpack()
        s.tick()
        eq(view:IsVisible(), true)
        if reason == "newButton" then keys[2].protected = true else host.restricted = true end
        g.ToggleBag(-1)
        s.tick()
        s.fire("BAG_UPDATE_DELAYED")
        s.tick()
        eq(ring.Bg:IsVisible(), true)
        eq(ring:IsMouseEnabled(), true)
        eq(keys[2].point[1], "BOTTOMRIGHT")
        eq(view:IsVisible(), true)
        keys[2].protected, host.restricted = false, false
        recover(s, host, keys)
    end

    local s, g, ring, keys, host, view = prepare()
    s.showKeys = false
    host:Show()
    g.ToggleBag(-1) -- Blizzard ignores the click while the keyring is hidden.
    s.tick()
    eq(ring:IsShown(), false)
    s.showKeys, s.keysEnabled = true, false
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(ring:IsShown(), false)
    s.keysEnabled, s.contents[-1][2] = true, nil
    g.ToggleBag(-1)
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(ring:IsShown(), true)
    eq(#view.labels, 0)
    eq(keys[1]:IsVisible(), false)
    s.contents[-1][2] = { itemID = 200 }
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(keys[2]:IsVisible(), true)
    eq(keys[2].point[2], host)
    eq(s.sorts, 0)
    eq(#s.errors, 0)
end
