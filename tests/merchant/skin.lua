local nativeMerchant = dofile("tests/merchant/fixtures/native_window.lua")

return function(newClient, eq)
    local s = newClient()
    local g = s.env
    local host, checkControls = nativeMerchant(g, eq)
    local anchor = host.point
    g.C_Container = nil -- Styling must not require either sale workflow.
    local E, _, M = s.load(false, "EkoBags")
    s.fire("PLAYER_LOGIN")
    eq(M.settings.skin, nil)
    eq(M.settings.junk, false)
    eq(M.settings.quick, false)
    eq(host.NineSlice:GetAlpha(), 0.7)
    local start = #s.frames
    host:Show()
    s.fire("MERCHANT_SHOW")
    eq(M.Merchant.active, false)
    eq(next(M.Merchant.events), nil)
    eq(g.EkoBagsDB, nil)
    eq(host.NineSlice:GetAlpha(), 0)
    eq(host.Inset.Bg:GetAlpha(), 0)
    eq(host.FilterDropdown.Background:GetAlpha(), 0)
    eq(g.MerchantMoneyBg:GetAlpha(), 0)
    eq(g.MerchantExtraCurrencyInset.NineSlice:GetAlpha(), 0)
    eq(g.MerchantFrameTab1.Middle:GetAlpha(), 0)
    eq(g.MerchantBuyBackItem.SlotTexture:GetAlpha(), 0.5)
    eq(g.MerchantItem1NameFrame:GetAlpha(), 0.5)
    local count, fills = #s.frames, {}
    for i = start+1, count do
        local t = s.frames[i]
        eq(t.kind, "Texture")
        eq(t.layer, "BACKGROUND")
        eq(t.sublevel < 0, true)
        eq(t:IsMouseEnabled(), nil)
        fills[t.parent] = t
    end
    for parent, color in pairs({ [host] = E.Widgets.ink, [host.Inset] = E.Widgets.panel,
        [host.TitleContainer] = E.Widgets.accent, [g.MerchantItem1] = E.Widgets.surface }) do
        for i = 1, 4 do eq(fills[parent].color[i], color[i]) end
    end
    checkControls()
    eq(fills[g.MerchantItem12]:IsVisible(), false)
    -- Simulate native buyback, filter, currency, sizing and availability updates.
    g.MerchantItem12:Show()
    g.MerchantItem1NameFrame:SetVertexColor(1, 0, 0)
    g.MerchantFrameTab1.MiddleActive:Hide()
    g.MerchantFrameTab2.MiddleActive:Show()
    g.MerchantFrameBottomLeftBorder:Hide()
    g.BuybackBG:Show()
    g.MerchantExtraCurrencyInset:Hide()
    host.FilterDropdown:Hide()
    host:SetSize(410, 500)
    E.Refresh()
    s.fire("MERCHANT_SHOW")
    eq(#s.frames, count)
    eq(host.point, anchor)
    eq(host:GetWidth(), 410)
    eq(g.MerchantFrameTab2.MiddleActive:IsVisible(), true)
    eq(fills[g.MerchantItem12]:IsVisible(), true)
    eq(fills[g.MerchantExtraCurrencyInset]:IsVisible(), false)
    eq(fills[host.FilterDropdown]:IsVisible(), false)
    M:Disable()
    eq(host.NineSlice:GetAlpha(), 0.7)
    eq(g.MerchantItem1NameFrame:GetAlpha(), 1)
    eq(g.MerchantItem1NameFrame.vertex[2], 0)
    eq(g.MerchantFrameBottomLeftBorder:IsShown(), false)
    eq(g.BuybackBG:IsShown(), true)
    eq(next(M.Skin.events), nil)
    for i = start+1, count do eq(s.frames[i]:IsShown(), false) end
    s.fire("MERCHANT_SHOW")
    eq(host.NineSlice:GetAlpha(), 0.7)
    E.Refresh() -- Reapply the module while the merchant is still open.
    eq(host.NineSlice:GetAlpha(), 0)
    eq(#s.frames, count)
    host:Hide()
    s.fire("MERCHANT_CLOSED")
    eq(host.Bg:GetAlpha(), 1)
    eq(host.NineSlice:GetAlpha(), 0.7)
    for _, texture in pairs(fills) do eq(texture:IsShown(), false) end
    s.fire("MERCHANT_SHOW") -- delivered before the native Show
    host:Show()
    eq(host.NineSlice:GetAlpha(), 0)
    eq(#s.frames, count)
    s.combat = true
    M:Disable()
    eq(host.NineSlice:GetAlpha(), 0)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(host.NineSlice:GetAlpha(), 0.7)
    eq(next(M.Skin.events), nil)
    checkControls()
    eq(#s.errors, 0)
    eq(#s.sold, 0)
end
