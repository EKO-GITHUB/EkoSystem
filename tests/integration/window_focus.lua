local checkPanelEdge = dofile("tests/core/panel_edge.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local g = s.env
    local host, stack = g.ContainerFrameCombinedBags, g.ContainerFrameContainer
    local backpack = s.addBag(0, 3)
    if forever then s.keyring() end
    local special = s.addBag(forever and -1 or 5, 2)
    s.keysEnabled, s.showKeys = true, true
    s.contents[forever and -1 or 5][1] = { itemID = 57 }
    local E, B, M = s.load()
    s.fire("PLAYER_LOGIN")
    E.Edit(M, "account", "junk", true)
    host:Show()
    g.OpenBag(forever and -1 or 5)
    s.tick()
    local cover = B.View.panel
    local function listening()
        for _, frame in ipairs(s.frames) do
            if frame.events.GLOBAL_MOUSE_DOWN then return true end
        end
        return false
    end
    eq(listening(), false)
    E.Toggle()
    local options = g.EkoSystemOptions
    eq(listening(), true)
    eq(options:GetFrameStrata(), "DIALOG")
    local sorts = s.sorts
    for _, target in ipairs({ host, cover.header, g.BagItemSearchBox, backpack[1], special[1], host.MoneyFrame.GoldButton }) do
        eq(target:IsVisible(), true)
        s.mouseDown(target, "RightButton")
        eq(options:GetFrameStrata(), "LOW")
        eq(options.face:GetFrameStrata(), "LOW")
        eq(host:GetFrameStrata(), "MEDIUM")
        eq(stack:GetFrameStrata(), "MEDIUM")
        eq(stack:GetFrameLevel() > host:GetFrameLevel(), true)
        s.mouseDown(options.search)
        eq(options:GetFrameStrata(), "DIALOG")
    end
    s.mouseDown(s.forbidden)
    eq(options:GetFrameStrata(), "DIALOG")
    g.issecretvalue = function(value) return value == host end
    s.mouseDown(backpack[1])
    eq(options:GetFrameStrata(), "DIALOG")
    g.issecretvalue = nil
    s.combat, options.protected = true, true
    s.mouseDown(cover.header)
    eq(options:GetFrameStrata(), "DIALOG")
    s.combat, options.protected = false, false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(options:GetFrameStrata(), "LOW")
    s.mouseDown(options)
    eq(options:GetFrameStrata(), "DIALOG")
    s.mouseDown(cover.settings)
    eq(options:GetFrameStrata(), "LOW")
    cover.settings.handlers.OnClick(cover.settings)
    eq(options:GetFrameStrata(), "DIALOG")
    eq(options.tabs.EkoBags.selected, true)
    g.SlashCmdList.EKOMERCHANTS()
    local review = g.EkoMerchantsReview
    checkPanelEdge(options, eq)
    checkPanelEdge(cover, eq)
    checkPanelEdge(review, eq)
    eq(review:GetFrameLevel() > options.fontMenu:GetFrameLevel(), true)
    s.mouseDown(options.tabs.EkoBags)
    eq(options:GetFrameLevel() > review.sell:GetFrameLevel(), true)
    s.mouseDown(review.kept)
    eq(review:GetFrameLevel() > options.fontMenu:GetFrameLevel(), true)
    s.mouseDown(special[1])
    eq(options:GetFrameStrata(), "LOW")
    eq(review:GetFrameStrata(), "LOW")
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(options:GetFrameStrata(), "LOW")
    s.mouseDown(g.Minimap)
    eq(review:GetFrameStrata(), "LOW")
    s.mouseDown(options)
    eq(options:GetFrameStrata(), "DIALOG")
    eq(review:GetFrameStrata(), "LOW")
    host:Hide()
    eq(review:GetFrameStrata(), "DIALOG")
    eq(options:GetFrameLevel() > review:GetFrameLevel(), true)
    review:Hide()
    eq(listening(), false)
    eq(s.sorts, sorts)
    eq(#s.sold, 0)
    host:Show()
    s.tick()
    eq(options:GetFrameStrata(), "LOW")
    B:Disable()
    eq(options:GetFrameStrata(), "DIALOG")
    eq(listening(), false)
    eq(#s.errors, 0)

    local solo = newClient()
    local core, _, merchant = solo.load(false, "EkoBags")
    solo.fire("PLAYER_LOGIN")
    core.Edit(merchant, "account", "junk", true)
    core.Toggle()
    solo.env.SlashCmdList.EKOMERCHANTS()
    local first, second = solo.env.EkoSystemOptions, solo.env.EkoMerchantsReview
    local top = second:GetFrameLevel()
    for i = 1, 25 do
        solo.mouseDown(first.mapToggle)
        eq(first:GetFrameLevel(), top)
        solo.mouseDown(second)
        eq(second:GetFrameLevel(), top)
    end
    local missing = newClient()
    missing.env.GetMouseFoci = nil
    local base = missing.load(false, "EkoMerchants")
    missing.fire("PLAYER_LOGIN")
    base.Toggle()
    missing.env.ContainerFrameCombinedBags:Show()
    missing.tick()
    eq(missing.env.EkoSystemOptions:GetFrameStrata(), "DIALOG")
    eq(#missing.errors, 0)
end
