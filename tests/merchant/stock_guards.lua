local stock = dofile("tests/merchant/fixtures/stock.lua")

return function(newClient, eq)
    local s = newClient()
    local g = s.env
    local host, controls = stock(s, eq)
    local E, _, M = s.load(false, "EkoBags")
    s.fire("PLAYER_LOGIN")
    s.loading = 28
    s.open()
    eq(g.MerchantItem1:IsVisible(), true)
    eq(g.MerchantNextPageButton:IsVisible(), true)
    s.loading = nil
    s.fire("ITEM_DATA_LOAD_RESULT")
    local f = M.Shop.view
    local function standard()
        eq(f:IsVisible(), false)
        eq(g.MerchantItem1:IsVisible(), true)
        eq(g.MerchantItem10:IsVisible(), true)
        eq(g.MerchantNextPageButton:IsVisible(), true)
        eq(g.MerchantPrevPageButton:IsVisible(), true)
        eq(g.MerchantPageText:IsVisible(), true)
    end
    eq(f:IsVisible(), true)
    f.search:SetFocus()
    f.search:SetText("blade 22")
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    standard()
    eq(s.typing, nil)
    eq(f.search:GetText(), "")
    g.MerchantFrame_UpdateMerchantInfo()
    standard()
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(f:IsVisible(), true)
    s.gamepad = true
    s.fire("INPUT_DEVICE_INTERFACE_TRANSITION")
    eq(f:IsVisible(), false)
    eq(g.MerchantItem1:IsVisible(), true)
    eq(g.MerchantNextPageButton:IsVisible(), false)
    s.gamepad = false
    g.MerchantPrevPageButton:Show()
    g.MerchantNextPageButton:Show()
    s.fire("INPUT_DEVICE_INTERFACE_TRANSITION")
    eq(f:IsVisible(), true)
    host:SetSize(400, 450)
    standard()
    host:SetSize(336, 444)
    eq(f:IsVisible(), true)
    local button = g.MerchantItem3.ItemButton
    button.forbidden = true
    s.fire("MERCHANT_UPDATE")
    standard()
    button.forbidden = nil
    local original = g.GetMerchantItemLink
    g.GetMerchantItemLink = nil
    s.fire("MERCHANT_UPDATE")
    standard()
    g.GetMerchantItemLink = original
    g.issecretvalue = function(value) return value == "secret" end
    for _, key in ipairs({ "id", "name", "texture", "stackCount", "price", "isUsable",
        "numAvailable", "currencyID", "isQuestStartItem", "link", "hasExtendedCost" }) do
        local old = s.stock[25][key]
        s.stock[25][key] = "secret"
        s.fire("MERCHANT_UPDATE")
        standard()
        s.stock[25][key] = old
    end
    s.stock[5].hasExtendedCost = true
    s.stock[5].costs = { {201, 2, nil, "secret"} }
    g.MerchantFrame_UpdateMerchantInfo()
    standard()
    s.stock[5].hasExtendedCost = false
    g.MerchantFrame_UpdateMerchantInfo()
    eq(f:IsVisible(), true)
    -- If a row becomes protected, restore the remaining native rows now.
    g.MerchantItem2.protected = true
    s.fire("MERCHANT_UPDATE")
    eq(f:IsVisible(), false)
    eq(g.MerchantItem1:IsShown(), true)
    eq(g.MerchantItem2:IsShown(), false)
    g.MerchantItem2.protected = false
    s.fire("MERCHANT_UPDATE")
    eq(f:IsVisible(), true)
    s.modified = "split"
    s.use(f.cells[1])
    eq(g.StackSplitFrame:IsShown(), true)
    M:Disable()
    standard()
    eq(g.StackSplitFrame:IsShown(), false)
    eq(next(M.Shop.events), nil)
    g.MerchantFrame_UpdateMerchantInfo()
    standard()
    controls()
    E.Refresh()
    eq(f:IsVisible(), true)
    g.MerchantItem5:Show()
    g.MerchantItem5.Hide = function() error("blocked") end
    E.Refresh()
    standard()
    g.MerchantItem5.Hide = nil
    g.MerchantFrame_UpdateMerchantInfo()
    eq(f:IsVisible(), true)
    s.fire("ADDON_ACTION_BLOCKED", "OtherAddon", "BuyMerchantItem()")
    eq(f:IsVisible(), true)
    g.MerchantItemButton_OnClick = function()
        s.fire("ADDON_ACTION_FORBIDDEN", "EkoMerchants", "BuyMerchantItem()")
    end
    s.modified = nil
    s.use(f.cells[3])
    standard()
    eq(next(M.Shop.events), nil)
    E.Refresh()
    standard()
    eq(#s.actionsTaken, 1)
    eq(#s.sold, 0)
    eq(#s.errors, 0)
end
