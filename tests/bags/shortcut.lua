-- One press of the bag key opens every carried bag and one press closes them.
-- The key only clicks WoW's own buttons. The runner checks that no addon code
-- opened a bag.
return function(newClient, eq)
    local click = "CLICK EkoBagsShortcut"
    local function setup(options)
        options = options or {}
        local s = newClient()
        local g, ring = s.env, s.keyring()
        s.keysEnabled, s.showKeys = true, not options.hiddenKeys
        g.Constants.InventoryConstants.NumReagentBagSlots = 1
        if not g.ContainerFrame6 then s.reagentBag() end
        s.addBag(0, 3)
        if not options.noReagents then s.addBag(5, 2) end
        s.addBag(-1, 4)
        s.contents[-1][2] = { itemID = 200 }
        s.bagBar()
        s.bindings.B, s.bindings["SHIFT-B"] = "TOGGLEBACKPACK", "OPENALLBAGS"
        s.bindings.F12, s.bindings.M = "OPENALLBAGS", "TOGGLEWORLDMAP"
        if options.prepare then options.prepare(s, g) end
        local core, bags = s.load(false, "EkoMerchants")
        if options.combat then s.combat = true end
        s.fire("PLAYER_LOGIN")
        if not options.combat then core.Edit(bags, "account", "sort", false) end
        local host, pouch = g.ContainerFrameCombinedBags, g.ContainerFrame6
        local function open(main, reagents, keys)
            -- A backpack toggle hides paired slots at once and their empty
            -- containers one frame later.
            if not main then s.tick() end
            for _ = 1, 2 do
                eq(host:IsShown(), main)
                eq(pouch:IsShown(), reagents)
                eq(ring:IsShown(), keys)
                s.tick()
            end
            eq(bags.View.panel:IsVisible(), main)
        end
        local function done()
            eq(s.bindingWrites, 0)
            eq(s.dropped, 0)
            eq(#s.errors, 0)
        end
        return s, g, core, bags, open, done
    end

    -- Every plain key opens and closes everything, whatever it was assigned to.
    local s, g, core, bags, open, done = setup()
    eq(s.overrides.B, click)
    eq(g.EkoBagsShortcut.width, nil)
    eq(g.EkoBagsShortcut.point, nil)
    eq(s.overrides.F12, click)
    eq(s.overrides["SHIFT-B"], nil)
    eq(s.overrides.M, nil)
    for _, key in ipairs({ "B", "F12", "B" }) do
        s.press(key)
        open(true, true, true)
        s.press(key)
        open(false, false, false)
    end
    s.press("SHIFT-B")
    open(true, true, false)
    s.press("B")
    open(false, false, false)

    -- A window that is already open stays open and joins the rest.
    g.ToggleBag(-1)
    open(false, false, true)
    s.press("B")
    open(true, true, true)
    g.ToggleBag(5)
    open(true, false, true)
    s.press("B")
    open(false, false, false)

    -- WoW can also use the plain key while an unassigned modifier is held.
    s.press("B", "SHIFT")
    open(true, true, true)
    s.press("B")
    s.press("B", "CTRL")
    open(false, false, false)

    -- Never drop a held item into a bag.
    s.cursor = "item"
    s.press("B")
    open(false, false, false)
    s.fire("CURSOR_CHANGED")
    eq(s.overrides.B, "OPENALLBAGS")
    eq(s.overrides.F12, nil)
    local changes = s.bindingChanges
    s.fire("CURSOR_CHANGED")
    eq(s.bindingChanges, changes)
    s.press("B")
    open(true, true, false)
    s.press("B")
    open(false, false, false)
    s.cursor = nil
    s.fire("CURSOR_CHANGED")
    eq(s.overrides.B, click)

    -- Combat keeps WoW's command, which works with the bags open or closed.
    s.press("B")
    s.fire("PLAYER_REGEN_DISABLED")
    s.combat = true
    eq(s.overrides.B, "OPENALLBAGS")
    s.press("B")
    eq(g.ContainerFrameCombinedBags:IsShown(), false)
    s.press("B")
    eq(g.ContainerFrameCombinedBags:IsShown(), true)
    eq(g.ContainerFrame6:IsShown(), true)
    s.cursor = "item"
    s.fire("CURSOR_CHANGED")
    s.cursor = nil
    s.fire("UPDATE_BINDINGS")
    s.press("B")
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    s.tick()
    eq(s.overrides.B, click)
    open(false, false, false)

    -- Follow new assignments and give up old ones, even one we override.
    s.rebind("B", nil)
    eq(s.overrides.B, nil)
    s.rebind("B", "TOGGLEWORLDMAP")
    eq(s.overrides.B, nil)
    s.rebind("I", "TOGGLEBACKPACK")
    s.rebind("CTRL-I", "TOGGLEBACKPACK")
    eq(s.overrides.I, click)
    eq(s.overrides["CTRL-I"], "OPENALLBAGS")
    s.press("CTRL-I")
    open(true, true, false)
    s.press("I")
    open(false, false, false)
    -- A client that leaves overridden keys out must not cause a release.
    local get = g.GetBindingKey
    g.GetBindingKey = function() end
    changes = s.bindingChanges
    s.fire("UPDATE_BINDINGS")
    eq(s.bindingChanges, changes)
    eq(s.overrides.I, click)
    g.GetBindingKey = get

    -- The gamepad interface has its own bag controls.
    g.InputUtil = { IsGamepadUIEnabled = function() return s.gamepad end }
    s.gamepad = true
    s.fire("INPUT_DEVICE_INTERFACE_TRANSITION")
    eq(next(s.overrides), nil)
    s.gamepad = false
    s.fire("INPUT_DEVICE_INTERFACE_TRANSITION")
    eq(s.overrides.I, click)

    -- Disabling during combat waits, then returns every key.
    s.fire("PLAYER_REGEN_DISABLED")
    s.combat = true
    bags.Shortcut.disable()
    eq(s.overrides.I, "OPENALLBAGS")
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(next(s.overrides), nil)
    s.rebind("O", "OPENALLBAGS")
    eq(next(s.overrides), nil)
    bags.Shortcut.enable()
    eq(s.overrides.O, click)
    bags:Disable()
    eq(next(s.overrides), nil)
    core.Refresh()
    eq(s.overrides.O, click)
    eq(s.bindings.I, "TOGGLEBACKPACK")
    done()

    -- Skip a bag that is missing or hidden.
    s, g, core, bags, open, done = setup({ noReagents = true })
    s.press("B")
    open(true, false, true)
    s.press("B")
    open(false, false, false)
    done()
    s, g, core, bags, open, done = setup({ hiddenKeys = true })
    s.press("B")
    open(true, true, false)
    s.press("B")
    open(false, false, false)
    done()

    -- A login during combat takes over the keys afterwards.
    s, g, core, bags, open, done = setup({ combat = true })
    eq(next(s.overrides), nil)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(s.overrides.B, click)
    s.press("B")
    open(true, true, true)
    done()

    -- Without the calls, or with hidden values, WoW keeps its own keys.
    s, g, core, bags, open, done = setup({ prepare = function(_, env) env.GetBindingAction = nil end })
    eq(next(s.overrides), nil)
    s.press("B")
    open(true, false, false)
    done()
    s, g, core, bags, open, done = setup({ prepare = function(_, env)
        env.issecretvalue = function(value) return value == "B" end
    end })
    eq(s.overrides.B, nil)
    eq(s.overrides.F12, click)
    done()

    -- A failure returns the keys and leaves the inventory window running.
    s, g, core, bags = setup()
    g.IsModifierKeyDown = function() error("failed") end
    s.press("B")
    eq(g.ContainerFrameCombinedBags:IsShown(), true)
    eq(next(s.overrides), nil)
    eq(bags.failed, nil)
    eq(bags.active, true)
    core.Refresh()
    eq(next(s.overrides), nil)
    eq(s.bindingWrites, 0)
end
