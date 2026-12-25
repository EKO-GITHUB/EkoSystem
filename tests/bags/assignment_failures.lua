return function(newClient, eq)
    local s = newClient()
    local g = s.env
    s.bagFilters()
    s.addBag(1, 2)
    local setter = g.C_Container.SetBagSlotFlag
    g.C_Container.SetBagSlotFlag = nil
    local E, B = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    E.Edit(B, "account", "mode", "separate")
    g.ContainerFrameCombinedBags:Show()
    s.tick()
    local label = B.View.panel.labels[1]
    eq(label:IsVisible(), true)
    eq(label.assign, nil)
    g.C_Container.SetBagSlotFlag = setter
    local function refresh()
        s.fire("BAG_SLOT_FLAGS_UPDATED", 1)
        s.tick()
    end
    local restricted = {}
    g.issecretvalue = function(value) return value == restricted end
    s.bagFlags[1] = { [2] = restricted }
    refresh()
    eq(label.assign, nil)
    s.bagFlags[1] = {}
    refresh()
    local button = label.assign
    button.handlers.OnClick(button)
    local panel = g.EkoBagsAssignments
    local toggle = panel.rows[1].toggle
    local function click() toggle.handlers.OnClick(toggle) end
    s.bagGUIDs[1] = restricted
    click()
    eq(panel:IsShown(), false)
    s.bagGUIDs[1] = nil
    button.handlers.OnClick(button)
    s.specialty[1] = true
    click()
    eq(panel:IsShown(), false)
    s.specialty[1] = false
    s.cursor = "item"
    button.handlers.OnClick(button)
    eq(panel:IsShown(), false)
    s.cursor = nil
    button.handlers.OnClick(button)
    -- An external edit between drawing and clicking must win.
    s.bagFlags[1][2] = true
    click()
    eq(toggle.value, true)
    eq(#s.assignments, 0)
    -- A setter returning normally does not mean the requested state was accepted.
    s.onAssign = function() end
    click()
    eq(#s.assignments, 1)
    eq(toggle.value, true)
    eq(panel.note.text, B.L.assignFailed)
    eq(s.lastFilter, nil)
    s.bagFlags[1][2] = false
    refresh()
    eq(toggle.value, false)
    eq(panel.note.text, B.L.assignNote)
    s.onAssign = function()
        s.fire("ADDON_ACTION_BLOCKED", "EkoBags", "C_Container.SetBagSlotFlag()")
    end
    click()
    refresh()
    eq(panel:IsShown(), false)
    eq(button:IsEnabled(), false)
    button.handlers.OnClick(button)
    click()
    eq(#s.assignments, 2)
    eq(s.lastFilter, nil)
    eq(B.active, true)
    eq(B.Inventory.sortBlocked, nil)
    eq(#s.errors, 0)
end
