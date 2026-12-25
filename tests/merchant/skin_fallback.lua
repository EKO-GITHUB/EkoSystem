local nativeMerchant = dofile("tests/merchant/fixtures/native_window.lua")

return function(newClient, eq)
    local s = newClient()
    local g = s.env
    local host = nativeMerchant(g, eq)
    local E, _, M = s.load(false, "EkoBags")
    s.fire("PLAYER_LOGIN")
    g.MerchantFrame = nil
    s.fire("MERCHANT_SHOW")
    eq(M:Hint(), M.L.styleUnavailable)
    g.MerchantFrame = host
    host:Show()
    host.forbidden = true
    host.IsShown = function() error("forbidden merchant") end
    E.Refresh()
    s.fire("MERCHANT_SHOW")
    eq(host.Bg:GetAlpha(), 1)
    host.IsShown = nil
    host.forbidden = false
    local last = g.MerchantItem12
    last.restricted = true
    s.fire("MERCHANT_SHOW")
    eq(host.Bg:GetAlpha(), 1)
    last.restricted = false
    last.SlotTexture.protected = true
    s.fire("MERCHANT_SHOW")
    eq(host.Bg:GetAlpha(), 1)
    last.SlotTexture.protected = false
    g.issecretvalue = function(value) return value == "secret" end
    last.SlotTexture.GetAlpha = function() return "secret" end
    s.fire("MERCHANT_SHOW")
    eq(host.NineSlice:GetAlpha(), 0.7)
    last.SlotTexture.GetAlpha = nil
    last.SlotTexture.SetAlpha = function() error("blocked") end
    s.fire("MERCHANT_SHOW")
    eq(host.NineSlice:GetAlpha(), 0.7)
    eq(g.MerchantFrameTab1.Left:GetAlpha(), 1)
    last.SlotTexture.SetAlpha = nil
    s.combat = true
    s.fire("MERCHANT_SHOW")
    eq(host.NineSlice:GetAlpha(), 0.7)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(host.NineSlice:GetAlpha(), 0)
    last.SlotTexture.forbidden = true
    host:Hide()
    s.fire("MERCHANT_CLOSED")
    eq(M:Hint(), M.guidance)
    eq(last.SlotTexture:GetAlpha(), 0.5)
    eq(host.NineSlice:GetAlpha(), 0.7)
    last.SlotTexture.forbidden = false
    E.Refresh()
    eq(last.SlotTexture:GetAlpha(), 1)
    s.item(1, 10, 1, 10)
    s.merchant = true
    host:Show()
    s.fire("MERCHANT_SHOW")
    eq(host.NineSlice:GetAlpha(), 0)
    eq(M.Merchant.active, false)
    eq(#s.sold, 0)
    E.Edit(M, "account", "junk", true)
    eq(M.Merchant.active, true)
    host.Bg:SetAlpha(0.2) -- Another addon has taken over this region.
    s.fire("ADDON_ACTION_BLOCKED", "EkoMerchants", "Texture:SetAlpha()")
    eq(host.Bg:GetAlpha(), 0.2)
    eq(host.NineSlice:GetAlpha(), 0.7)
    eq(next(M.Skin.events), nil)
    eq(M:Hint(), M.L.styleUnavailable)
    E.Refresh()
    M:Disable()
    E.Refresh()
    s.fire("MERCHANT_SHOW")
    eq(host.NineSlice:GetAlpha(), 0.7)
    eq(M.Merchant.active, true)
    eq(#s.errors, 0)
    eq(#s.sold, 0)
end
