local install = dofile("tests/minimaps/client.lua")

return function(newClient, eq, forever)
    local function start(prepare)
        local s = newClient()
        local x = install(s, forever)
        if prepare then prepare(s, x) end
        local E, M = x.load()
        return s, x, E, M
    end
    local function click(entry, key) entry.func(nil, { buttonName = key }, {}) end

    local s, x, E, M = start(function(_, map)
        map.library()
        map.button("Atlas")
        map.button("Hidden", nil, { hide = true })
    end)
    local g, lib = s.env, x.lib
    local menu, atlas, hidden = g.AddonCompartmentFrame, lib.objects.Atlas, lib.objects.Hidden
    eq(atlas:IsShown(), true)
    eq(x.entries(), "")
    eq(next(lib.listeners), nil)

    -- Hover uses the library's own fade and returns each button's own state.
    local fading = x.button("Fading")
    fading.showOnMouseover, fading.alpha = true, 0
    atlas.alpha = 0.6
    E.Edit(M, "account", "buttons", "hover")
    eq(atlas.showOnMouseover, true)
    eq(atlas:GetAlpha(), 0)
    eq(atlas:IsShown(), true)
    local late = x.button("Late")
    s.tick()
    eq(late.showOnMouseover, true)
    E.Edit(M, "account", "buttons", "show")
    eq(atlas.showOnMouseover, false)
    eq(atlas:GetAlpha(), 0.6)
    eq(late.showOnMouseover, false)
    eq(late:GetAlpha(), 1)
    eq(fading.showOnMouseover, true)
    eq(fading:GetAlpha(), 0)
    eq(next(lib.listeners), nil)
    atlas.alpha = 1

    -- An addon can change its mind while hover is on.
    E.Edit(M, "account", "buttons", "hover")
    lib:ShowOnEnter("Late", false)
    late:SetAlpha(0.5)
    E.Edit(M, "account", "buttons", "show")
    eq(late:GetAlpha(), 0.5)

    -- The menu gets one entry per visible button.
    E.Edit(M, "account", "buttons", "menu")
    eq(x.entries(), "Atlas,Fading,Late")
    eq(atlas:IsShown(), false)
    eq(atlas:GetParent(), g.Minimap)
    eq(hidden:IsShown(), false)
    local entry = menu.registeredAddons[1]
    for _, item in ipairs(menu.registeredAddons) do if item.text == "Atlas" then entry = item end end
    eq(entry.icon, "AtlasIcon")
    click(entry, "LeftButton")
    click(entry, "RightButton")
    eq(table.concat(x.clicks, " "), "Atlas:LeftButton Atlas:RightButton")
    E.Refresh()
    s.tick()
    s.tick()
    eq(#menu.registeredAddons, 3)

    -- Tooltips reach the addon in either form.
    local data = { icon = 1, OnClick = function() end, OnEnter = function(owner) data_owner = owner end,
        OnLeave = function() data_left = true end }
    x.button("Broker", data)
    x.button("Tip", { icon = 2, OnClick = function() end, OnTooltipShow = function(tip) tip:SetText("Tip text") end })
    x.button("Label", { icon = 3 }):Show()
    s.tick()
    eq(x.entries(), "Atlas,Broker,Fading,Late,Tip")
    eq(lib.objects.Label:IsShown(), true) -- Nothing to click, so it stays a display.
    local owner = {}
    for _, item in ipairs(menu.registeredAddons) do
        if item.text == "Broker" then
            item.funcOnEnter(owner)
            eq(data_owner, owner)
            item.funcOnLeave(owner)
            eq(data_left, true)
        elseif item.text == "Tip" then
            item.funcOnEnter(owner)
            eq(g.GameTooltip.text, "Tip text")
            eq(g.GameTooltip:IsShown(), true)
            item.funcOnLeave(owner)
            eq(g.GameTooltip:IsShown(), false)
        end
    end
    data_owner, data_left = nil, nil

    -- The owner can withdraw a button and bring it back.
    x.saved.Late.hide = true
    lib:Hide("Late")
    eq(x.entries(), "Atlas,Broker,Fading,Tip")
    x.saved.Late.hide = nil
    lib:Show("Late")
    s.tick()
    eq(late:IsShown(), false)
    eq(x.entries(), "Atlas,Broker,Fading,Late,Tip")
    -- A player can also switch on a button that was off all along.
    x.saved.Hidden.hide = nil
    lib:Show("Hidden")
    s.tick()
    eq(hidden:IsShown(), false)
    eq(x.entries(), "Atlas,Broker,Fading,Hidden,Late,Tip")

    -- Never list an addon twice, whoever adds the other entry.
    atlas.compartmentData = { text = "Atlas" }
    menu:RegisterAddon(atlas.compartmentData)
    s.tick()
    eq(x.entries(), "Atlas,Broker,Fading,Hidden,Late,Tip")
    eq(menu.registeredAddons[#menu.registeredAddons], atlas.compartmentData)
    menu:RegisterAddon({ text = "|cff00ff00Tip|r" })
    s.tick()
    eq(#menu.registeredAddons, 6)
    eq(lib.objects.Tip:IsShown(), false)

    -- Combat waits with the list and leaves the button on the map.
    s.combat = true
    local fight = x.button("Fight")
    s.tick()
    eq(fight:IsShown(), true)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    s.tick()
    eq(fight:IsShown(), false)
    eq(x.entries():find("Fight", 1, true) ~= nil, true)

    -- A collector that takes a button owns it from then on.
    fight.parent = g.UIParent
    s.fire("ADDON_LOADED", "Collector")
    s.tick()
    eq(x.entries():find("Fight", 1, true), nil)
    eq(fight:IsShown(), false)

    -- Newer copies of the library replace its methods.
    function lib:Hide(name) self.objects[name]:Hide() end
    s.fire("ADDON_LOADED", "Newer")
    s.tick()
    lib:Hide("Broker")
    eq(x.entries():find("Broker", 1, true), nil)

    E.Edit(M, "account", "buttons", "show")
    eq(x.entries(), "Atlas,|cff00ff00Tip|r")
    for _, name in ipairs({ "Atlas", "Late", "Hidden", "Tip" }) do eq(lib.objects[name]:IsShown(), true) end
    eq(fight:IsShown(), false)
    eq(atlas:GetAlpha(), 1)
    atlas:Show()
    lib:Hide("Late")
    s.tick()
    eq(x.entries(), "Atlas,|cff00ff00Tip|r")
    eq(#E.Diagnostics.List(), 0)

    -- The library can arrive after the option is applied.
    s, x, E, M = start()
    E.Edit(M, "account", "buttons", "menu")
    eq(M:Hint(), M.L.guidance)
    x.library()
    x.button("Loaded")
    s.fire("ADDON_LOADED", "Loaded")
    s.tick()
    eq(x.entries(), "Loaded")
    -- Blizzard adds entries from TOC files as the world loads.
    s.env.C_AddOns.GetAddOnMetadata = function(name, key) return key == "Title" and name .. " Title" end
    x.lib.objects.Loaded.dataObject.tocname = "LoadedAddon"
    table.insert(s.env.AddonCompartmentFrame.registeredAddons, { text = "|cffffffffLoadedAddon Title|r" })
    s.fire("PLAYER_ENTERING_WORLD")
    s.tick()
    eq(#s.env.AddonCompartmentFrame.registeredAddons, 1)
    eq(x.lib.objects.Loaded:IsShown(), false)
    s.env.SlashCmdList.EKOSYSTEM("reset all")
    s.tick()
    eq(x.lib.objects.Loaded:IsShown(), true)
    E.Undo()
    eq(x.lib.objects.Loaded:IsShown(), false)

    -- Without Blizzard's menu the buttons stay on the map.
    s, x, E, M = start(function(client, map)
        client.env.AddonCompartmentFrame.RegisterAddon = nil
        map.library()
        map.button("Atlas")
    end)
    E.Edit(M, "account", "buttons", "menu")
    eq(x.lib.objects.Atlas:IsShown(), true)
    eq(M:Hint(), M.L.addons .. "   /   " .. E.L.unavailable)

    -- One faulty button does not strand the others.
    s, x, E, M = start(function(_, map)
        map.library()
        for _, name in ipairs({ "One", "Two", "Three" }) do map.button(name) end
    end)
    E.Edit(M, "account", "buttons", "menu")
    x.lib.objects.Two.Show = function() error("simulated") end
    E.Edit(M, "account", "buttons", "show")
    eq(x.lib.objects.One:IsShown(), true)
    eq(x.lib.objects.Three:IsShown(), true)
    eq(x.entries(), "")
    eq(#E.Diagnostics.List() > 0, true)
end
