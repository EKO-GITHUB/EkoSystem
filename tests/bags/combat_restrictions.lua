return function(newClient, eq)
    local function prepare()
        local s = newClient()
        local g, ring = s.env, s.keyring()
        s.keysEnabled, s.showKeys = true, true
        s.addBag(0, 3)
        local keys = s.addBag(-1, 4)
        s.contents[-1][2] = { itemID = 200 }
        local _, bags = s.load(false, "EkoMerchant")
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
    for _, reason in ipairs({ "stack", "protected", "restricted", "forbidden", "pooled", "full", "secret", "unknown" }) do
        local s, g, ring, keys, host = prepare()
        local enum = g.ContainerFrameUtil_EnumerateContainerFrames
        local shown, bagID, children = ring.IsShown, ring.GetBagID, ring.buttons
        if reason == "stack" then g.ContainerFrameContainer.protected = true
        elseif reason == "pooled" then
            -- A hidden container still has its previous ID and released children.
            ring.GetBagID = function() return 1 end
            ring.buttons, keys[1].protected = {}, true
            g.GetKeyRingSize = function() return 4 end
        elseif reason == "full" then
            ring.GetBagID = function() return 1 end
            ring:Show()
            if g.ContainerFrame6 then g.ContainerFrame6:Show() end
        elseif reason == "secret" then
            local value = {}
            g.issecretvalue = function(v) return v == value end
            ring.IsShown = function() return value end
        elseif reason == "unknown" then g.ContainerFrameUtil_EnumerateContainerFrames = nil
        else
            ring[reason] = true
            if reason == "forbidden" then ring.IsShown = function() error("read a forbidden frame") end end
        end
        g.ContainerFrame_GenerateFrame(host)
        s.tick()
        eq(s.opens[-1], nil)
        if reason == "full" then
            eq(ring:IsShown(), true)
            ring:Hide()
            if g.ContainerFrame6 then g.ContainerFrame6:Hide() end
        end
        g.ContainerFrameUtil_EnumerateContainerFrames, g.issecretvalue = enum, nil
        ring.IsShown, ring.GetBagID, ring.buttons = shown, bagID, children
        g.ContainerFrameContainer.protected, keys[1].protected = false, false
        ring.protected, ring.forbidden, ring.restricted = false, false, false
        recover(s, host, keys)
    end

    -- A successful call alone cannot establish that the generated slots are safe.
    for _, reason in ipairs({ "error", "noop", "missing", "newButton", "changedHost" }) do
        local s, g, ring, keys, host, view = prepare()
        local open, attempts = g.OpenBag, 0
        g.OpenBag = function(id)
            attempts = attempts + 1
            if reason == "error" then error("native open unavailable") end
            if reason == "noop" then return end
            open(id)
            if reason == "newButton" then keys[2].protected = true else host.restricted = true end
        end
        if reason == "missing" then g.OpenBag = nil end
        host:Show()
        s.tick()
        s.fire("BAG_UPDATE_DELAYED")
        s.tick()
        eq(attempts, reason == "missing" and 0 or 1)
        eq(ring.Bg:IsShown(), true)
        if ring:IsShown() then
            eq(keys[2].point[1], "BOTTOMRIGHT")
            eq(view:IsVisible(), false)
        else
            eq(view:IsVisible(), true)
        end
        g.OpenBag, keys[2].protected, host.restricted = open, false, false
        recover(s, host, keys)
    end

    for _, event in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
        local s, g, ring, keys, host = prepare()
        local open = g.OpenBag
        g.OpenBag = function() s.fire(event, "EkoBags", "Frame:Show()") end
        host:Show()
        s.tick()
        g.OpenBag = open
        s.combat = false
        s.fire("PLAYER_REGEN_ENABLED")
        s.tick()
        eq(s.opens[-1], nil)
        open(-1) -- A client-initiated open still supplies usable buttons.
        s.tick()
        eq(keys[2].point[2], host)
        eq(s.sorts, 0)
        eq(#s.errors, 0)
    end

    local s, g, ring, keys, host, view = prepare()
    s.showKeys = false
    host:Show()
    s.tick()
    eq(s.opens[-1], nil)
    s.showKeys, s.keysEnabled = true, false
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(s.opens[-1], nil)
    s.keysEnabled, s.contents[-1][2] = true, nil
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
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
