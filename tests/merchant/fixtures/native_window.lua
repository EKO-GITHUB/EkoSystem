-- The two Mainline MerchantFrame templates reuse the same twelve native rows.
return function(g, eq)
    local host = g.MerchantFrame
    local function frame(name, parent) return g.CreateFrame("Frame", name, parent or host) end
    local function art(name, parent) return g.CreateFrame("Texture", name, parent or host) end
    local function inset(name)
        local f = frame(name)
        f.Bg, f.NineSlice = art(nil, f), frame(nil, f)
        return f
    end
    host:SetSize(336, 444)
    host:SetPoint("TOPLEFT", 10, -20)
    host.NineSlice, host.Bg, host.TopTileStreaks = frame(), art(), art()
    host.NineSlice:SetAlpha(0.7)
    host.TitleContainer, host.Inset, host.FilterDropdown = frame(), inset(), frame()
    host.FilterDropdown.Background = art(nil, host.FilterDropdown)
    art("MerchantFrameBottomLeftBorder")
    art("BuybackBG"):Hide()
    for _, name in ipairs({ "MerchantMoney", "MerchantExtraCurrency" }) do
        inset(name.."Inset")
        frame(name.."Bg")
    end
    for i = 1, 2 do
        local tab = frame("MerchantFrameTab"..i)
        tab.Left, tab.Middle, tab.Right = art(nil, tab), art(nil, tab), art(nil, tab)
        tab.MiddleActive = art(nil, tab)
        tab.MiddleActive:SetShown(i == 1)
    end
    for i = 1, 12 do
        local name = "MerchantItem"..i
        local row = frame(name)
        row.SlotTexture = art(name.."SlotTexture", row)
        art(name.."NameFrame", row)
        row.Name = g.CreateFrame("FontString", name.."Name", row)
        row.ItemButton = frame(name.."ItemButton", row)
        frame(name.."MoneyFrame", row)
        frame(name.."AltCurrencyFrame", row)
        row:SetShown(i <= 10)
    end
    local last = frame("MerchantBuyBackItem")
    last.SlotTexture = art(nil, last)
    last.ItemButton = frame("MerchantBuyBackItemItemButton", last)
    local controls = { host, host.FilterDropdown, g.MerchantFrameTab1, g.MerchantFrameTab2,
        g.MerchantItem1.ItemButton, last.ItemButton, g.MerchantItem1AltCurrencyFrame, g.MerchantItem1MoneyFrame }
    for _, name in ipairs({ "MerchantFrameCloseButton", "MerchantRepairAllButton", "MerchantRepairItemButton",
        "MerchantGuildBankRepairButton", "MerchantSellAllJunkButton", "MerchantMoneyFrame", "MerchantToken1",
        "MerchantPrevPageButton", "MerchantNextPageButton", "MerchantPageTurnIndicatorLeft" }) do
        controls[#controls+1] = g.CreateFrame("Button", name, host)
    end
    local function nativeHandler() end
    for _, control in ipairs(controls) do
        control:EnableMouse(true)
        for _, key in ipairs({ "OnClick", "OnEnter", "OnKeyDown", "OnMouseWheel", "OnDragStart" }) do
            control:SetScript(key, nativeHandler)
        end
    end
    return host, function()
        for _, control in ipairs(controls) do
            eq(control:IsMouseEnabled(), true)
            eq(control:GetAlpha(), 1)
            eq(control:IsEnabled(), true)
            for _, key in ipairs({ "OnClick", "OnEnter", "OnKeyDown", "OnMouseWheel", "OnDragStart" }) do
                eq(control.handlers[key], nativeHandler)
            end
        end
    end
end
