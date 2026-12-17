-- Run from the repository root with Lua 5.1.
local newClient = dofile("tests/client.lua")
local checks, runs = 0, 0
local function eq(got, expected)
    checks = checks+1
    assert(got == expected, "expected " .. tostring(expected) .. ", got " .. tostring(got))
end

local function exercise(forever, locale)
    local s = newClient(forever, locale)
    local g = s.env
    local E, B, M = s.load()
    eq(s.loaded.EkoSystem, true)
    eq(s.loaded.EkoUI, nil)
    eq(s.loaded.EkoBags, true)
    eq(g.EkoSystem, E)
    eq(E == B, false)
    eq(E.modules[1], B)
    eq(B.name, "EkoBags")
    eq(E.L.title, "EkoSystem")
    eq(E.L == B.L, false)
    local P, I = E.Profiles, B.Inventory
    s.fire("PLAYER_LOGIN")
    eq(#s.errors, 0)
    eq(E.context.client, forever and "Forever" or "Retail")
    eq(E.context.role, "HEALER")
    eq(s.combined, true)
    eq(B.active, true)
    eq(B.options[1].key, "mode")
    eq(B.L.combined, nil)
    eq(s.sorts, 0)
    eq(M.Merchant.active, false)
    eq(g.EkoBagsDB, nil)
    g.SlashCmdList.EKOSYSTEM("status")
    eq(#s.messages, 3)
    for i, name in ipairs({ "EkoSystem", "EkoBags", "EkoMerchant" }) do
        local plain = s.messages[i]:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub(" +", " ")
        eq(plain, name .. " " .. g.C_AddOns.GetAddOnMetadata(name, "Version"))
    end
    g.SlashCmdList.EKOSYSTEM("  Help  ")
    eq(g.EkoSystemOptions, nil)
    eq(#s.messages, 10)
    local help = table.concat(s.messages, "\n", 4)
    for _, token in ipairs({ "/eko", "/ekoui", "/eko help", "/eko status", "/eko font reset",
        "/ekomerchant", "/ekobags", E.L.helpSettings, E.L.helpCommands, E.L.helpStatus,
        "/eko bags reset", E.L.helpFont, B.L.helpReset, M.L.helpReview,
        "/eko reset all", E.L.helpResetAll:format(E.L.undo) }) do
        eq(help:find(token, 1, true) ~= nil, true)
    end
    eq(P.new({ version = 42 }), nil)

    local db, ctx = P.new(), E.context
    for i, layer in ipairs(P.order) do
        local value = i % 2 == 0
        local undo = P.set(db, ctx, "sample", layer, "enabled", value)
        assert(undo)
        local result, source = P.resolve(db, ctx, "sample", "enabled", true)
        eq(result, value)
        eq(source, layer)
    end
    for i = #P.order, 1, -1 do
        local _, source = P.resolve(db, ctx, "sample", "enabled", true)
        eq(source, P.order[i])
        P.set(db, ctx, "sample", P.order[i], "enabled", nil)
    end

    local map = E.mapButton
    eq(map:IsVisible(), true)
    eq(map:GetWidth(), 24)
    eq(map.icon:GetHeight(), 22)
    eq(map.clicks[1], "LeftButtonUp")
    eq(map.clicks[2], "RightButtonUp")
    eq(map.icon.texture, E.Widgets.logo)
    eq(map.handlers.OnUpdate, nil)
    eq(map.rim:GetWidth(), 24)
    map.handlers.OnEnter(map)
    eq(map.rim:GetWidth(), 28)
    eq(map.rim:GetHeight(), 28)
    eq(map:GetWidth(), 24)
    eq(map.icon:GetWidth(), 22)
    eq(g.GameTooltip.text, E.L.title)
    eq(g.GameTooltip.hint, E.L.mapHint)
    map.handlers.OnLeave(map)
    eq(map.rim:GetWidth(), 24)
    eq(g.GameTooltip:IsShown(), false)
    map.handlers.OnEnter(map)
    map.handlers.OnDragStart(map)
    map.handlers.OnEnter(map)
    eq(map.rim:GetWidth(), 24)
    eq(g.GameTooltip:IsShown(), false)
    map.handlers.OnUpdate(map)
    map.handlers.OnDragStop(map)
    eq(map.handlers.OnUpdate, nil)
    eq(map.point[4], 100)
    eq(map.point[5], 0)
    map.handlers.OnClick(map, "RightButton")
    local window = g.EkoSystemOptions
    eq(window:IsShown(), true)
    map.handlers.OnClick(map, "LeftButton")
    eq(window:IsShown(), false)
    map.handlers.OnClick(map, "LeftButton")
    map.handlers.OnClick(map, "RightButton")
    eq(window:IsShown(), false)
    map.handlers.OnClick(map, "LeftButton")
    eq(window.icon.texture, E.Widgets.logo)
    eq(window.tabs.EkoBags.icon.texture, E.Widgets.sheet)
    eq(window.tabs.EkoMerchant.icon.texture, E.Widgets.sheet)
    eq(window.tabs.EkoBags.icon.coords[1] ~= window.tabs.EkoMerchant.icon.coords[1], true)
    eq(window.statusLabels[3].text, E.L.planned)
    eq(window.undo.label:GetWidth() >= 130, true)
    eq(window.scopes[2].point[2]+window.scopes[2]:GetWidth() < window.undo.point[2], true)
    eq(window.scopeLabel.point[2]+window.scopeLabel:GetWidth() < window.scopes[1].point[2], true)
    eq(window.search.icon.texture, E.Widgets.sheet)
    for _, tab in pairs(window.tabs) do
        eq(tab.icon.texture, E.Widgets.sheet)
        eq(-tab.point[3]+tab:GetHeight() <= window:GetHeight()-16, true)
    end
    eq(window.tabs.EkoPlates.icon.gray, true)
    eq(window.tabs.EkoPlates:IsEnabled(), false)
    eq(window.mapIcon.texture, E.Widgets.sheet)
    eq(window.updateIcon:IsVisible(), false)
    eq(window.updateToggle.value, true)
    eq(window.updateHint.text, E.L.updateHint)
    window.search:SetText(E.L.updates)
    eq(window.results[1].result.key, "updates")
    window.search.handlers.OnEnterPressed(window.search)
    eq(window.updateFocus:IsVisible(), true)
    eq(s.prefix, "EkoSystemVer1")
    eq(window.general:IsVisible(), true)
    eq(window.mapToggle.label.shadow, 0)
    eq(window.mapToggle.label.fontSize, 15)
    eq(window.fontReset:IsVisible(), false)
    eq(#window.fonts, 4)
    eq(window.fontMenu:IsVisible(), false)
    window.face.handlers.OnClick(window.face)
    eq(window.fontMenu:IsVisible(), true)
    eq(window.fontScroll:IsVisible(), false)
    window.fontMenu.handlers.OnMouseWheel(window.fontMenu, -1)
    eq(window.fontChoices[1].item.name, E.L.default)
    local candidate
    for _, button in ipairs(window.fontChoices) do
        if button.item and button.item.path == "AddOns/Aurora.ttf" then candidate = button end
        if button.item and button.item.path == "broken.ttf" then eq(button:IsEnabled(), false) end
    end
    eq(candidate.label.fontPath, "AddOns/Aurora.ttf")
    candidate.handlers.OnClick(candidate)
    eq(window.face.label.fontPath, candidate.item.path)
    eq(window.fontReset:IsVisible(), true)
    eq(window.fontMenu:IsVisible(), false)
    eq(window.dismissFonts:IsVisible(), false)
    eq(g.EkoUIDB.typeface, nil)
    eq(window.sample.text:find(E.L.sample, 1, true), 1)
    window.fontCancel.handlers.OnClick(window.fontCancel)
    eq(window.fontReset:IsVisible(), false)
    local originalFonts = window.fonts
    window.fonts = {}
    for i = 1, 21 do window.fonts[i] = { path = "font" .. i, name = "face" .. i } end
    window.face.handlers.OnClick(window.face)
    local scroll, choices = window.fontScroll, window.fontChoices
    eq(scroll:IsVisible(), true)
    eq(scroll.direction, "VERTICAL")
    eq(scroll.step, 1)
    eq(scroll.obey, true)
    eq(scroll.max, #window.fonts-#choices)
    eq(window.fontPager, nil)
    eq(-window.fontMenu.point[3]+window.fontMenu:GetHeight() <= window:GetHeight(), true)
    choices[1].handlers.OnEnter(choices[1])
    eq(g.GameTooltip.text, "face1")
    window.fontMenu.handlers.OnMouseWheel(window.fontMenu, -1)
    eq(choices[1].label.fontPath, "font2")
    eq(g.GameTooltip.text, "face2")
    eq(g.GameTooltip.hint, "font2")
    eq(window.draft, nil)
    choices[1].handlers.OnLeave(choices[1])
    window.fontMenu.handlers.OnMouseWheel(window.fontMenu, 1)
    window.fontMenu.handlers.OnMouseWheel(window.fontMenu, 1)
    eq(scroll:GetValue(), 0)
    scroll:SetValue(6)
    eq(choices[1].item.path, "font7")
    scroll:SetValue(999)
    window.fontMenu.handlers.OnMouseWheel(window.fontMenu, -1)
    local last = choices[#choices]
    eq(last.item.path, "font21")
    eq(choices[1].item.path, "font" .. (22-#choices))
    last.handlers.OnClick(last)
    eq(window.sample.fontPath, "font21")
    eq(g.EkoUIDB.typeface, nil)
    window.face.handlers.OnClick(window.face)
    eq(last.selected, true)
    eq(last.item.path, "font21")
    window.dismissFonts.handlers.OnMouseDown(window.dismissFonts)
    eq(window.fontMenu:IsVisible(), false)
    eq(scroll:IsVisible(), false)
    window.fontCancel.handlers.OnClick(window.fontCancel)
    window.face.handlers.OnClick(window.face)
    eq(scroll:GetValue(), 0)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(scroll:IsVisible(), false)
    eq(window.dismissFonts:IsVisible(), false)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    window.fonts = originalFonts
    window.face.handlers.OnClick(window.face)
    eq(scroll:IsVisible(), false)
    eq(choices[5].item, nil)
    window.search:SetText("aurORA")
    eq(window.fontMenu:IsShown(), false)
    eq(window.dismissFonts:IsShown(), false)
    window.search.handlers.OnEnterPressed(window.search)
    eq(window.sample.fontPath, "AddOns/Aurora.ttf")
    eq(window.mapToggle.label.fontPath, "mock")
    window.fontLarger.handlers.OnClick(window.fontLarger)
    eq(window.sample.fontSize, 16)
    window.fontApply.handlers.OnClick(window.fontApply)
    eq(window.mapToggle.label.fontSize, 16)
    eq(window.search.fontPath, "AddOns/Aurora.ttf")
    eq(g.EkoUIDB.typeface, "AddOns/Aurora.ttf")
    eq(window.fontReset:IsVisible(), true)
    E.Undo()
    eq(window.fontReset:IsVisible(), false)
    eq(window.mapToggle.label.fontSize, 15)
    eq(window.mapToggle.label.fontPath, "mock")
    window.search:SetText("broken.ttf")
    window.search.handlers.OnEnterPressed(window.search)
    eq(window.fontApply:IsEnabled(), false)
    window.fontCancel.handlers.OnClick(window.fontCancel)
    eq(window.draft, nil)
    window.fontSmaller.handlers.OnClick(window.fontSmaller)
    window.fontApply.handlers.OnClick(window.fontApply)
    eq(window.mapToggle.label.fontSize, 14)
    eq(window.fontReset:IsVisible(), true)
    window.fontLarger.handlers.OnClick(window.fontLarger)
    eq(window.fontReset:IsVisible(), false)
    window.fontApply.handlers.OnClick(window.fontApply)
    eq(window.fontReset:IsVisible(), false)
    E.Undo()
    eq(window.fontReset:IsVisible(), true)
    g.SlashCmdList.EKOSYSTEM("font reset")
    eq(window.fontReset:IsVisible(), false)
    eq(g.EkoUIDB.fontSize, nil)
    eq(window.mapToggle.label.fontSize, 15)
    map.handlers.OnEnter(map)
    window.mapToggle.handlers.OnClick(window.mapToggle)
    eq(map.rim:GetWidth(), 24)
    eq(g.GameTooltip:IsShown(), false)
    eq(map:IsShown(), false)
    g.SlashCmdList.EKOSYSTEM()
    g.SlashCmdList.EKOSYSTEM()
    window.mapToggle.handlers.OnClick(window.mapToggle)
    eq(map:IsShown(), true)
    window.search:SetText("EkoChat")
    eq(window.results[1].icon.gray, true)
    eq(window.results[1]:IsEnabled(), false)
    window.search:SetText(B.L.reverse)
    eq(window.results[1].icon.gray, false)
    eq(window.results[1].icon.coords[1], window.tabs.EkoBags.icon.coords[1])
    eq(window.results[1]:IsEnabled(), true)
    eq(window.matches:IsVisible(), true)
    eq(window.results[1].result.key, "reverse")
    window.results[1].handlers.OnClick(window.results[1])
    eq(window.content:IsVisible(), true)
    eq(window.roles:IsVisible(), false)
    eq(window.rows.EkoBags[5].focus:IsVisible(), true)
    window.search:SetText("EkoBags " .. B.L.columns .. " 20")
    eq(window.results[1].result.key, "columns")
    window.search:SetText("EkoBags " .. B.L.columns .. " " .. E.L.auto)
    eq(window.results[1].result.key, "columns")
    window.search:SetText("EkoBags " .. B.L.slotSize .. " 125%")
    eq(window.results[1].result.key, "slotSize")
    window.search:SetText("EkoMerchant " .. M.L.limit)
    eq(window.results[1].result.key, "limit")
    window.search:SetText("EkoMerchant " .. M.L.skin)
    eq(window.results[1].result.key, "skin")
    window.search:SetText("a_nonexistent_string[")
    eq(window.resultTitle.text, E.L.noResults)
    window.search.handlers.OnEscapePressed(window.search)
    window.search:SetText("EkoBags " .. B.L.organization)
    eq(window.results[1].result.module, B)
    window.search:SetText(B.L.upgradeOffer)
    eq(window.results[1].result.key, "hideUpgrade")
    window.search:SetText(B.L.assign)
    eq(window.results[1].result.key, "mode")
    window.search:SetText("")
    local rows = window.rows.EkoBags
    local byBag = rows[1].controls[3]
    byBag.handlers.OnEnter(byBag)
    eq(window.hint.text, B.L.assignHint)
    byBag.handlers.OnLeave(byBag)
    local bottom = 110
    for i, setting in ipairs(rows) do
        if setting.section then
            eq(-setting.section.point[3] >= bottom, true)
            bottom = -setting.section.point[3]+setting.section:GetHeight()
        end
        eq(-setting.point[3] >= bottom, true)
        bottom = -setting.point[3]+setting:GetHeight()
    end
    eq(bottom <= 634, true)
    eq(rows[4].section.label.text, B.L.organization)
    rows[4].handlers.OnEnter(rows[4])
    eq(window.hint.text, B.L.orderHint)
    eq(g.GameTooltip:IsShown(), false)
    rows[4].handlers.OnLeave(rows[4])
    s.click(M.name)
    eq(rows[1].section:IsVisible(), false)
    eq(window.rows.EkoMerchant[1].section.label.text, M.L.trash)
    eq(window.rows.EkoMerchant[2].section, nil)
    local appearance = window.rows.EkoMerchant[#M.options]
    eq(appearance.section.label.text, M.L.appearance)
    appearance.handlers.OnEnter(appearance)
    eq(window.hint.text, M.L.skinHint)
    appearance.handlers.OnLeave(appearance)
    s.click(B.name)
    local row = window.rows.EkoBags[6]
    eq(row.path:IsShown(), false)
    eq(row.reset:IsShown(), false)
    E.Edit(B, "account", "sort", true)
    eq(row.path:IsShown(), false)
    eq(row.mark:IsShown(), false)
    eq(row.title:GetHeight(), row:GetHeight())
    eq(row.reset:IsVisible(), false)
    eq(row.reset:IsEnabled(), false)
    E.Edit(B, "account", "mode", "regular")
    eq(rows[1].reset:IsVisible(), true)
    rows[1].controls[1].handlers.OnClick(rows[1].controls[1])
    eq(rows[1].reset:IsVisible(), false)
    E.Edit(B, "account", "slotSize", 100)
    eq(rows[3].reset:IsVisible(), false)
    E.Edit(B, "account", "order", B.View.defaultOrder)
    eq(rows[4].reset:IsVisible(), false)
    s.click(E.L.character)
    eq(row.value, true)
    eq(row.path:IsVisible(), false)
    eq(row.reset:IsVisible(), false)
    row.toggle.handlers.OnEnter(row.toggle)
    local prior = window.hint.text
    row.toggle.handlers.OnClick(row.toggle)
    eq(window.hint.text ~= prior, true)
    row.toggle.handlers.OnLeave(row.toggle)
    eq(row.value, false)
    eq(row.mark:IsShown(), true)
    eq(row.path:IsVisible(), true)
    eq(row.path.from.text, E.L.account)
    eq(row.path.to.text, E.L.character)
    eq(row.path.chevron.texture, E.Widgets.sheet)
    eq(row.path.chevron:IsVisible(), true)
    s.click(E.L.account)
    eq(row.value, true)
    eq(row.path.from.text, E.L.account)
    eq(row.path.to.text:find(E.L.character, 1, true) ~= nil, true)
    eq(row.path.to.text:find(E.L.no, 1, true) ~= nil, true)
    eq(B.settings.sort, false)
    eq(row.reset:IsVisible(), false)
    row.toggle.handlers.OnClick(row.toggle)
    eq(row.reset:IsVisible(), true)
    s.click(E.L.character)
    eq(row.reset:IsVisible(), false)
    eq(row.path:IsVisible(), true)
    eq(P.get(E.db, ctx, B.name, "character", "sort"), false)
    E.Undo()
    eq(row.reset:IsVisible(), true)
    row.reset.handlers.OnClick(row.reset)
    eq(row.value, true)
    eq(row.reset:IsVisible(), false)
    E.Undo()
    eq(row.value, false)
    eq(row.reset:IsVisible(), true)
    row.reset.handlers.OnClick(row.reset)
    s.click(E.L.account)
    eq(row.reset:IsVisible(), false)
    eq(row.mark:IsVisible(), false)
    local toggle = row.toggle
    toggle.handlers.OnClick(toggle)
    eq(B.settings.sort, false)
    eq(s.sorts, 0)
    s.click(E.L.undo)
    eq(B.settings.sort, true)
    E.Edit(B, "character", "count", false)
    for _, key in ipairs({ "role", "class", "spec", "slot", "build" }) do
        eq(P.set(E.db, ctx, B.name, key, "count", true), nil)
    end
    E.Bind(B, "DAMAGER")
    eq(B.settings.role, nil)
    eq(B.settings.count, false)
    s.build = "BBB"
    s.fire("PLAYER_TALENT_UPDATE")
    s.tick()
    eq(E.context.keys.slot, ctx.keys.slot)
    eq(B.settings.count, false)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(window.mapToggle:IsEnabled(), false)
    map.handlers.OnDragStart(map)
    eq(map.handlers.OnUpdate, nil)
    E.Edit(M, "account", "junk", true)
    eq(M.Merchant.active, false)
    s.group, s.saved = 2, 18
    s.fire("ACTIVE_TALENT_GROUP_CHANGED")
    s.tick()
    eq(B.settings.count, false)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(B.settings.count, false)
    E.Edit(B, "character", "count", nil)
    eq(B.settings.count, true)
    E.Undo()
    eq(B.settings.count, false)
    g.SlashCmdList.EKOSYSTEM()

    local bag = g.ContainerFrameCombinedBags
    bag:Show()
    s.tick()
    local manual = B.View.panel.sort
    eq(manual:IsVisible(), false)
    eq(g.BagItemAutoSortButton:IsMouseEnabled(), false)
    manual.handlers.OnClick(manual)
    eq(s.sorts, 1)
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(s.sorts, 1)
    bag:Hide()
    bag:Show()
    bag:Hide()
    s.tick()
    eq(s.sorts, 1)
    for _, frame in ipairs({ g.TradeFrame, g.MerchantFrame, g.BankFrame }) do
        bag:Show()
        frame:Show()
        s.tick()
        eq(I.sort(), false)
        frame:Hide()
        bag:Hide()
    end
    s.cursor = "item"
    eq(I.sort(), false)
    s.cursor = nil
    s.combat = true
    bag:Show()
    s.combat = false
    s.tick()
    eq(s.sorts, 1)
    bag:Hide()
    E.Edit(B, "account", "sort", false)
    bag:Show()
    s.tick()
    eq(s.sorts, 1)
    eq(manual:IsVisible(), true)
    eq(manual.glyph.texture, E.Widgets.sheet)
    eq(-manual.point[3] > -B.View.panel.footerRule.point[3], true)
    manual.handlers.OnEnter(manual)
    eq(g.GameTooltip.text, B.L.sortNow)
    manual.handlers.OnLeave(manual)
    s.cursor = "item"
    manual.handlers.OnClick(manual)
    eq(s.sorts, 1)
    s.cursor = nil
    manual.handlers.OnClick(manual)
    eq(s.sorts, 2)
    E.Edit(B, "character", "sort", true)
    manual.handlers.OnClick(manual) -- old button while the redraw is queued
    s.tick()
    eq(manual:IsVisible(), false)
    eq(s.sorts, 2)
    E.Edit(B, "character", "sort", nil)
    s.tick()
    eq(manual:IsVisible(), true)
    s.loaded.Bagnon, s.loaded.Scrap = true, true
    assert(B:Hint():find("Bagnon") and M:Hint():find("Scrap"))
    bag:Hide()
    I = M.Inventory
    E.Edit(M, "account", "junk", true)
    eq(M.Merchant.active, true)
    s.item(1, 101, 2, 100)
    s.item(2, 102, 3, 10)
    s.item(3, 103, 1, 200).quality = 1
    s.item(4, 104, 1, 100).isLocked = true
    s.item(5, 105, 1, 100).quest = true
    s.item(6, 106, 1, 100).hasNoValue = true
    s.item(7, 107, 1, 100).hasLoot = true
    s.item(8, 108, 1, nil)
    s.item(9, 109, 1, 0)
    local rows, total, pending = I.scan({})
    eq(#rows, 2)
    eq(total, 230)
    eq(pending, true)
    eq(I.offer(rows, {}), false)
    s.excluded[0] = true
    eq(#I.scan({}), 0)
    s.excluded[0] = false
    g.MerchantFrame:Show()
    s.merchant = true
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 0)
    s.slots[2].stackCount = 4
    eq(I.offer(rows, {}), false)
    s.slots[2].stackCount = 3
    eq(I.offer(rows, { [102] = true }), false)
    eq(#s.sold, 0)
    eq(s.button(M.L.review).icon.texture, M.icon)
    s.click(M.L.review)
    local review = g.EkoMerchantReview
    eq(review.icon.texture, M.icon)
    eq(review.rows[1].icon.texture, 1101)
    review.rows[1].handlers.OnEnter(review.rows[1])
    eq(g.GameTooltip.text, "item:101")
    eq(g.GameTooltip.hint, "#101")
    s.click(M.L.keep)
    eq(g.GameTooltip:IsShown(), false)
    eq(review.rows[1].icon.texture, 1102)
    eq(g.EkoBagsDB.keep[101], "item:101")
    s.click(M.L.kept)
    eq(review.rows[1].icon.texture, 1101)
    g.C_Item.GetItemIconByID = nil
    s.click(M.L.kept)
    eq(review.rows[1].icon.texture, M.icon)
    s.click(M.L.sale)
    eq(review.rows[1].icon.texture, 1102)
    s.click(M.L.sell:format("30"))
    eq(g.EkoMerchantReview.sell:IsShown(), false)
    s.click(M.L.refresh)
    eq(#s.sold, 1)
    eq(s.sold[1], 102)
    s.fire("MERCHANT_CLOSED")
    eq(g.EkoMerchantReview:IsShown(), false)
    s.item(2, 202, 2, 10)
    s.item(3, 203, 2, 10)
    local nextPage = I.scan(g.EkoBagsDB.keep)
    s.afterSale = function() s.merchant = false end
    eq(I.offer(nextPage, g.EkoBagsDB.keep), false)
    eq(#s.sold, 2)
    eq(s.sold[2], 202)
    eq(s.slots[3].itemID, 203)
    s.merchant, s.afterSale = true, nil
    g.SlashCmdList.EKOMERCHANT()
    s.fire("BAG_UPDATE_DELAYED")
    eq(g.EkoMerchantReview.sell:IsShown(), false)
    s.click(M.L.refresh)
    eq(g.EkoMerchantReview.sell:IsShown(), true)
    s.fire("ADDON_ACTION_BLOCKED", "OtherAddon", "SortBags()")
    eq(B.Inventory.sortBlocked, nil)
    s.fire("ADDON_ACTION_BLOCKED", "EkoBags", "OtherFeature()")
    eq(I.saleBlocked, nil)
    s.fire("ADDON_ACTION_BLOCKED", "EkoBags", "C_Container.SortBags()")
    eq(B.Inventory.sortBlocked, true)
    eq(I.canSell(), true)
    local request = g.C_Container.UseContainerItem
    g.C_Container.UseContainerItem = nil
    eq(not I.canSell(), true)
    eq(M:Hint(), M.L.merchantUnavailable)
    g.C_Container.UseContainerItem = function()
        s.fire("ADDON_ACTION_FORBIDDEN", "EkoMerchant", "UseContainerItem()")
    end
    s.click(M.L.sell:format("20"))
    eq(I.saleBlocked, true)
    eq(#s.sold, 2)
    g.C_Container.UseContainerItem = request
    eq(I.offer(I.scan(g.EkoBagsDB.keep), g.EkoBagsDB.keep), false)
    eq(#s.sold, 2)
    E.Edit(M, "account", "junk", false)
    eq(M.Merchant.active, false)
    eq(next(M.Merchant.events), nil)
    eq(g.EkoBagsDB.keep[101], "item:101")
    B:Disable()
    eq(s.combined, false)
    eq(#s.errors, 0)

    local disabled = newClient(forever, locale)
    disabled.env.EkoUIDB, disabled.env.EkoBagsDB = g.EkoUIDB, g.EkoBagsDB
    local base = disabled.load(true)
    disabled.fire("PLAYER_LOGIN")
    eq(#base.modules, 0)
    disabled.env.SlashCmdList.EKOSYSTEM("status")
    eq(#disabled.messages, 1)
    eq(disabled.messages[1]:find("EkoBags"), nil)
    disabled.env.SlashCmdList.EKOSYSTEM("help")
    eq(#disabled.messages, 6)
    eq(table.concat(disabled.messages):find("/eko reset all", 1, true) ~= nil, true)
    eq(table.concat(disabled.messages):find("/ekomerchant", 1, true), nil)
    eq(table.concat(disabled.messages):find("/ekobags", 1, true), nil)
    eq(table.concat(disabled.messages):find("/eko bags reset", 1, true), nil)
    eq(disabled.env.SlashCmdList.EKOBAGS, nil)
    eq(base.mapButton.point[4], 100)
    base.mapButton.handlers.OnClick(base.mapButton)
    eq(disabled.env.EkoSystemOptions.empty:IsVisible(), true)
    local hidden = disabled.env.EkoSystemOptions.mapToggle
    hidden.handlers.OnClick(hidden)

    local reload = newClient(forever, locale)
    reload.env.EkoUIDB, reload.env.EkoBagsDB = disabled.env.EkoUIDB, disabled.env.EkoBagsDB
    local restored, loaded, vendor = reload.load()
    reload.fire("PLAYER_LOGIN")
    eq(restored.mapButton:IsShown(), false)
    eq(loaded.settings.sort, false)
    eq(loaded.active, true)
    eq(vendor.Merchant.active, false)
    eq(reload.env.EkoBagsDB.keep[101], "item:101")

    s.saved, s.group, s.build = nil, nil, nil
    local missing = P.capture()
    eq(P.set(db, missing, "sample", "slot", "option", true), nil)
    eq(P.set(db, missing, "sample", "build", "option", true), nil)
    eq(P.get(db, missing, "sample", "account", "option"), nil)
    runs = runs+1
end

-- Exercise actual button positioning, including hidden slots, locked extensions and the separate Retail host.
local function exerciseLayout(forever, locale)
    local s = newClient(forever, locale)
    local g = s.env
    local host = g.ContainerFrameCombinedBags
    local a, b = s.addBag(0, 3, 4), s.addBag(1, 2)
    s.bagNames[1], s.bagIcons[1] = "Red Mageweave Bag", 101
    local reagents
    if not forever then reagents = s.addBag(5, 2) end
    s.item(1, 100, 1, 20)
    s.contents[1][2] = { itemID = 200 }
    if reagents then s.contents[5][1] = { itemID = 300 } end
    g.EkoUIDB = { values = {
        account = { account = { EkoBags = { combined = false, sort = false, hideUpgrade = true } } },
        class = { PRIEST = { EkoBags = { combined = false, sort = true } } },
        slot = { ["Player-1/group/1"] = { EkoBags = { combined = false } } },
    } }
    local core, bags = s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    eq(#core.modules, 1)
    eq(bags.settings.combined, nil)
    eq(bags.active, true)
    eq(g.EkoUIDB.values.account.account.EkoBags.combined, false)
    eq(g.SlashCmdList.EKOMERCHANT, nil)
    core.Toggle()
    local window = g.EkoSystemOptions
    eq(window.tabs.EkoMerchant.icon.gray, true)
    eq(window.tabs.EkoBags.icon.gray, nil)
    eq(window.scale, 1.15)
    g.UIParent:SetSize(800, 600)
    s.fire("DISPLAY_SIZE_CHANGED")
    eq(window.scale*1032 <= 769, true)
    eq(window.scale*704 <= 569, true)
    s.click("EkoBags")
    local order = window.rows.EkoBags[4].controls
    order[2].handlers.OnClick(order[2])
    order[1].handlers.OnClick(order[1])
    eq(bags.settings.order:sub(1, 2), "10")
    s.click(bags.L.reverse)
    host:Show()
    s.tick()
    eq(s.sorts, 0)
    eq(host.Bg:IsShown(), false)
    eq(host.PortraitButton:IsShown(), false)
    eq(s.titleProxy:IsShown(), false)
    local title = bags.View.panel.title
    eq(title.text, "EkoBags - |cffffffffIris|r")
    eq(title.wordWrap, false)
    eq(title:GetWidth(), host:GetWidth()-144)
    eq(s.forbidden:IsShown(), true)
    eq(s.unrelated:IsShown(), true)
    eq(host.AddSlotsButton:IsShown(), false)
    local box = g.BagItemSearchBox
    eq(box:GetHeight(), 32)
    eq(box:GetWidth(), host:GetWidth()-52)
    eq(box.Left:IsShown(), false)
    eq(box.searchIcon:IsShown(), false)
    eq(box.Instructions.fontSize, 15)
    eq(box.clearButton:IsShown(), true)
    box:SetText("linen")
    eq(s.filter, "linen")
    eq(a[4]:IsShown(), false)
    eq(a[1].icon:IsShown(), true)
    eq(a[2].icon:IsShown(), false)
    eq(a[2].NormalTexture:IsShown(), false)
    eq(a[2].children[5]:IsShown(), true)
    for _, event in ipairs({ "INVENTORY_SEARCH_UPDATE", "BAG_UPDATE_COOLDOWN", "ITEM_DATA_LOAD_RESULT" }) do
        a[2].icon:Show()
        s.fire(event)
        s.tick()
        eq(a[2].icon:IsShown(), false)
    end
    eq(b[2].point[4], 18)
    eq(a[3].point[4], 102)
    eq(b[2]:GetID(), 2)
    eq(b[2]:GetBagID(), 1)
    local view = bags.View.panel
    eq(view:IsVisible(), true)
    if reagents then
        eq(reagents[1].point[5], a[1].point[5])
        eq(reagents[1].point[2], host)
        eq(g.ContainerFrame6.Bg:IsShown(), false)
    end
    s.click(bags.L.regular)
    s.tick()
    if reagents then
        eq(view.labels[1].label.text, bags.L.reagents)
        eq(reagents[1].point[5] < a[1].point[5], true)
    end
    s.click(bags.L.summary)
    s.tick()
    local tiles = view.summaries
    local tile = tiles[1]
    eq(tile.kind, "Frame")
    eq(tile:GetWidth(), 37)
    eq(tile:GetHeight(), 37)
    eq(tile.handlers.OnClick, nil)
    eq(tile.handlers.OnReceiveDrag, nil)
    eq(tile.point[4], 102)
    eq(tile.point[5], a[1].point[5])
    eq(tile.number.text, "+3")
    eq(tile.caption.text, bags.L.slotLabel)
    tile.handlers.OnEnter(tile)
    eq(g.GameTooltip.text, bags.L.openSlots:format(3))
    tile.handlers.OnLeave(tile)
    if reagents then
        eq(tiles[2].number.text, "+1")
        eq(tiles[2].point[5], reagents[1].point[5])
    end
    s.click(bags.L.all)
    s.tick()
    eq(tiles[1], tile)
    eq(tile.number.text, reagents and "+4" or "+3")
    if reagents then eq(tiles[2]:IsShown(), false) end
    s.click(bags.L.separate)
    s.tick()
    local first = view.labels[1]
    eq(first.label.text, "Red Mageweave Bag")
    eq(first.icon.texture, 101)
    eq(first.icon:IsVisible(), true)
    eq(first:GetWidth(), host:GetWidth()-32)
    eq(view.labels[2].icon.texture, "backpack")
    if reagents then eq(view.labels[3].icon.texture, 505) end
    s.bagNames[1], s.bagIcons[1] = "Silk Pack", 102
    s.fire("BAG_CONTAINER_UPDATE")
    s.tick()
    eq(first.label.text, "Silk Pack")
    eq(first.icon.texture, 102)
    s.bagIcons[1] = nil
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(first.icon:IsVisible(), false)
    eq(first.label.point[2], 0)
    s.bagIcons[1] = 102
    s.fire("ITEM_DATA_LOAD_RESULT")
    s.tick()
    eq(first.icon:IsVisible(), true)
    eq(first.icon.texture, 102)
    eq(tile.number.text, "+1")
    eq(tiles[2].number.text, "+2")
    eq(tile.point[5], b[2].point[5])
    eq(tiles[2].point[5], a[1].point[5])
    if reagents then eq(tiles[3].number.text, "+1") end
    core.Widgets.ApplyFont("test.ttf", 20)
    eq(tile.caption:GetUnboundedStringWidth() <= 35, true)
    eq(tile.number.fontPath, "test.ttf")
    core.Undo()
    s.click(bags.L.regular)
    s.tick()
    eq(tile.number.text, "+3")
    eq(view.labels[2]:IsVisible(), false)
    eq(view.labels[2].icon:IsVisible(), false)
    if reagents then eq(first.icon.texture, 505) else eq(first:IsVisible(), false) end
    eq(a[2]:IsShown(), false)
    eq(a[1]:IsShown(), true)
    eq(b[2]:IsShown(), true)
    eq(view.count:IsShown(), false)
    s.cursor = "item"
    s.fire("CURSOR_CHANGED")
    s.tick()
    eq(a[2]:IsShown(), true)
    for _, t in ipairs(tiles) do eq(t:IsShown(), false) end
    s.cursor = nil
    s.fire("CURSOR_CHANGED")
    s.tick()
    s.click(bags.L.nothing)
    s.tick()
    eq(a[2]:IsShown(), false)
    for _, t in ipairs(tiles) do eq(t:IsShown(), false) end
    s.item(2, 401, 1, 15)
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(a[2]:IsShown(), true)
    eq(a[2].icon:IsShown(), true)
    eq(a[2].children[5]:IsShown(), false)
    core.Edit(bags, "account", "empty", "slots")
    s.tick()
    eq(a[3].icon:IsShown(), false)
    core.Edit(bags, "account", "hideUpgrade", false)
    s.tick()
    eq(host.AddSlotsButton:IsShown(), true)
    eq(box:GetWidth(), host:GetWidth()-88)
    eq(a[4]:IsShown(), true)
    local gear = view.settings
    eq(gear:IsVisible(), true)
    eq(gear.glyph.texture, core.Widgets.sheet)
    eq(gear.point[2], view.close)
    gear.handlers.OnEnter(gear)
    eq(g.GameTooltip.text:find("EkoBags", 1, true) ~= nil, true)
    gear.handlers.OnLeave(gear)
    s.click(core.L.general)
    window.search:SetText(core.L.font)
    gear.handlers.OnClick(gear)
    eq(window.search:GetText(), "")
    eq(window.tabs.EkoBags.selected, true)
    core.Toggle()
    eq(window:IsVisible(), false)
    gear.handlers.OnClick(gear)
    eq(window.tabs.EkoBags.selected, true)
    eq(window:IsVisible(), true)
    local columns = window.rows.EkoBags[2]
    local slider = columns.slider
    eq(slider.kind, "Slider")
    eq(slider.direction, "HORIZONTAL")
    eq(slider.obey, true)
    eq(slider.step, 1)
    eq(slider.min, 5)
    eq(slider.max, 20)
    eq(slider.amount.text, core.L.auto)
    eq(columns.reset:IsShown(), false)
    slider:SetValue(12)
    slider:SetValue(6.1)
    eq(slider.amount.text, "6")
    eq(bags.settings.columns, "auto")
    slider.handlers.OnMouseUp(slider, "LeftButton")
    s.tick()
    eq(host:GetWidth(), 6*42+32)
    eq(title:GetWidth(), host:GetWidth()-144)
    eq(bags.settings.columns, 6)
    eq(columns.reset:IsShown(), true)
    eq(box:GetWidth(), host:GetWidth()-88)
    eq(a[1].point[5], b[2].point[5])
    eq(a[4].point[5], b[2].point[5])
    eq(a[5].point[5], b[2].point[5]-42)
    if reagents then eq(reagents[2].point[4], 18) end
    core.Undo()
    s.tick()
    eq(columns.reset:IsShown(), false)
    eq(slider.amount.text, core.L.auto)
    eq(host:GetWidth(), 10*42+32)
    slider.handlers.OnMouseWheel(slider, 1)
    s.tick()
    eq(bags.settings.columns, 6)
    s.click(core.L.character)
    eq(columns.path:IsVisible(), false)
    slider:SetValue(22)
    slider.handlers.OnMouseUp(slider, "LeftButton")
    s.tick()
    eq(columns.path:IsVisible(), true)
    eq(host:GetWidth(), 20*42+32)
    eq(bags.settings.columns, 20)
    slider:SetValue(5)
    slider.handlers.OnMouseUp(slider, "LeftButton")
    s.tick()
    eq(slider.amount.text, core.L.auto)
    eq(host:GetWidth(), 10*42+32)
    eq(columns.path:IsVisible(), true)
    eq(columns.reset:IsVisible(), true)
    columns.reset.handlers.OnClick(columns.reset)
    s.tick()
    eq(bags.settings.columns, 6)
    eq(columns.path:IsVisible(), false)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(slider:IsEnabled(), false)
    slider.handlers.OnMouseWheel(slider, 1)
    eq(bags.settings.columns, 6)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(slider:IsEnabled(), true)
    eq(host:IsShown(), true)
    eq(s.sorts, 0)
    bags:Disable()
    eq(s.combined, false)
    eq(host.Bg:IsShown(), true)
    eq(host.PortraitButton:IsShown(), true)
    eq(s.titleProxy:IsShown(), true)
    eq(s.unrelated:IsShown(), true)
    eq(box:GetWidth(), 330)
    eq(box:GetHeight(), 18)
    eq(box.point[4], 62)
    eq(box.Left:IsShown(), true)
    eq(box.searchIcon:IsShown(), true)
    eq(box.Instructions.fontSize, 12)
    eq(box:GetText(), "linen")
    eq(a[3]:IsShown(), true)
    eq(a[3].point[1], "BOTTOMRIGHT")
    eq(a[3].icon:IsShown(), true)
    eq(a[3].NormalTexture:IsShown(), true)
    eq(a[3].EmptyBagIcon:IsShown(), false)
    eq(a[3].children[5]:IsShown(), false)
    eq(g.BagItemAutoSortButton:GetAlpha(), 1)
    if reagents then eq(g.ContainerFrame6:IsMouseEnabled(), true) end
    window.close.handlers.OnClick(window.close)
    eq(window:IsVisible(), false)
    eq(#s.errors, 0)
end

local function exerciseAmmoBags(forever)
    local s = newClient(forever, "enUS")
    s.bagFilters()
    local g = s.env
    local host = g.ContainerFrameCombinedBags
    local pack, quiver, pouch, plain = s.addBag(0, 2), s.addBag(1, 2), s.addBag(2, 2), s.addBag(3, 1)
    if not forever then s.addBag(5, 2) end
    s.bagNames[1], s.bagNames[2], s.bagNames[3] = "Hide Quiver", "Ammo Pouch", "Satchel"
    s.bagIcons[1], s.bagIcons[2] = 1001, 1002
    s.contents[2][1] = { itemID = 200 }
    g.Enum.ItemClass.Quiver = 11
    local equipped = { [21] = 101, [22] = 102, [23] = 103 }
    g.C_Container.ContainerIDToInventoryID = function(id)
        assert(id >= 1 and id <= 4)
        return id + 20
    end
    g.GetInventoryItemID = function(unit, slot) assert(unit == "player") return equipped[slot] end
    g.C_Item.GetItemInfoInstant = function(id)
        if id == 101 then return id, nil, nil, nil, nil, 11, 2 end
        if id == 102 then return id, nil, nil, nil, nil, 11, 3 end
        return id, nil, nil, nil, nil, 1, 2
    end
    local core, bags = s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    core.Edit(bags, "account", "sort", false)
    core.Edit(bags, "account", "order", "52103")
    core.Edit(bags, "account", "mode", "regular")
    host:Show()
    s.tick()
    local view = bags.View.panel
    eq(pack[1].point[4], 18)
    eq(plain[1].point[5], pack[1].point[5])
    eq(view.labels[1].label.text, "Ammo Pouch")
    eq(view.labels[1].icon.texture, 1002)
    eq(view.labels[2].label.text, "Hide Quiver")
    eq(view.labels[2].icon.texture, 1001)
    if not forever then eq(view.labels[3].label.text, bags.L.reagents) end
    eq(pouch[1].point[5] < pack[1].point[5], true)
    eq(quiver[1].point[5] < pouch[1].point[5], true)
    eq(view.count.text, bags.L.free:format(forever and 6 or 8, forever and 7 or 9))
    core.Edit(bags, "account", "empty", "summary")
    s.tick()
    eq(view.summaries[1].number.text, "+3")
    eq(view.summaries[2].number.text, "+1")
    eq(view.summaries[3].number.text, "+2")
    eq(quiver[1]:IsShown(), false)
    s.cursor = "item"
    s.fire("CURSOR_CHANGED")
    s.tick()
    eq(quiver[1]:IsShown(), true)
    eq(quiver[1]:GetBagID(), 1)
    eq(quiver[1]:GetID(), 1)
    s.cursor = nil
    core.Edit(bags, "account", "empty", "slots")
    equipped[22] = 103
    s.fire("BAG_CONTAINER_UPDATE")
    s.tick()
    eq(pouch[1].point[5], pack[1].point[5])
    eq(view.labels[1].label.text, "Hide Quiver")
    g.issecretvalue = function(value) return value == 101 end
    s.fire("BAG_CONTAINER_UPDATE")
    s.tick()
    eq(quiver[1].point[5], pack[1].point[5])
    g.issecretvalue = nil
    equipped[22] = 102
    core.Edit(bags, "account", "mode", "all")
    s.tick()
    eq(quiver[1].point[5], pack[1].point[5])
    eq(view.labels[1]:IsVisible(), false)
    core.Edit(bags, "account", "mode", "separate")
    s.tick()
    eq(view.labels[1].label.text, forever and "Ammo Pouch" or bags.L.reagents)
    eq(view.labels[forever and 4 or 5].label.text, "Satchel")
    for _, label in ipairs(view.labels) do
        eq(label.assign ~= nil, label.label.text == "Satchel")
    end
    g.GetInventoryItemID = nil
    core.Edit(bags, "account", "mode", "regular")
    s.tick()
    eq(quiver[1].point[5], pack[1].point[5])
    eq(s.sorts, 0)
    eq(#s.errors, 0)
end

local function exerciseBagMoney(forever)
    local s = newClient(forever, "enUS")
    local g = s.env
    s.realm, s.money = "Moon", 45001
    g.UnitName = function() return "Iris", "Stone" end
    local core, bags = s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    local host, tip = g.ContainerFrameCombinedBags, g.GameTooltip
    local gold = host.MoneyFrame.GoldButton
    host:Show()
    s.tick()
    gold.handlers.OnEnter(gold)
    eq(tip:IsShown(), true)
    eq(s.coinEntered, gold)
    eq(tip.lines[1][1], bags.L.totalGold)
    eq(tip.lines[1][2], "45001")
    local name = forever and "Iris Stone" or "Iris"
    eq(bags.View.panel.title.text, "EkoBags - |cffffffff" .. name .. "|r")
    eq(tip.lines[2][1], "|cffffffff" .. name .. "|r – Moon")
    eq(core.db.bagMoney["Player-1"].class, "PRIEST")
    eq(tip.lines[2][2], "45001")
    eq(tip.hint, nil)
    gold.handlers.OnClick(gold)
    eq(s.coinClicked, gold)
    s.money = 0
    s.fire("PLAYER_MONEY")
    eq(tip.lines[1][2], "0")
    eq(tip.lines[2][2], "0")
    host:Hide()
    eq(tip:IsShown(), false)
    s.money = 80099
    s.fire("PLAYER_MONEY")
    eq(tip:IsShown(), false)
    eq(s.sorts, 1)

    -- Same name on another realm. Sum exact copper and keep offline snapshots.
    local alt = newClient(forever, "enUS")
    local a = alt.env
    a.EkoUIDB = core.db
    a.UnitGUID = function() return "Player-2" end
    a.UnitName = g.UnitName
    a.UnitClass = function() return "Mage", "MAGE" end
    alt.money = 1901
    local suite, mod = alt.load(false, "EkoMerchant")
    alt.fire("PLAYER_LOGIN")
    local panel = a.ContainerFrameCombinedBags
    tip = a.GameTooltip
    panel:Show()
    alt.tick()
    local silver, copper = panel.MoneyFrame.SilverButton, panel.MoneyFrame.CopperButton
    silver.handlers.OnEnter(silver)
    eq(#tip.lines, 3)
    eq(tip.hint, nil)
    eq(tip.lines[1][2], "82000")
    eq(tip.lines[2][1], "|cff3fc7eb" .. name .. "|r – Haven")
    eq(mod.View.panel.title.text, "EkoBags - |cff3fc7eb" .. name .. "|r")
    eq(tip.lines[2][2], "1901")
    eq(tip.lines[3][1], "|cffffffff" .. name .. "|r – Moon")
    eq(tip.lines[3][2], "80099")
    suite.db.bagMoney.legacy = { name = "Poppy – Vale", copper = 0 }
    silver.handlers.OnEnter(silver)
    eq(tip.lines[4][1], "Poppy – Vale")
    suite.db.bagMoney.legacy.class = "UNKNOWN"
    silver.handlers.OnEnter(silver)
    eq(tip.lines[4][1], "Poppy – Vale")
    suite.db.bagMoney.legacy = nil
    local colors = a.C_ClassColor
    a.C_ClassColor = nil
    silver.handlers.OnEnter(silver)
    eq(tip.lines[2][1], name .. " – Haven")
    eq(tip.lines[3][1], name .. " – Moon")
    a.C_ClassColor = colors
    silver.handlers.OnLeave(silver)
    eq(tip:IsShown(), false)
    copper.handlers.OnEnter(copper)
    eq(tip:IsOwned(copper), true)
    tip:SetOwner(a.Minimap)
    alt.money = 12
    alt.fire("PLAYER_MONEY")
    copper.handlers.OnLeave(copper)
    eq(tip:IsOwned(a.Minimap), true)
    eq(tip:IsShown(), true)
    tip:Hide()
    a.UnitName = function() return "Rose" end
    alt.fire("PLAYER_ENTERING_WORLD")
    alt.tick()
    copper.handlers.OnEnter(copper)
    eq(#tip.lines, 3)
    eq(tip.lines[2][1], "|cff3fc7ebRose|r – Haven")
    eq(mod.View.panel.title.text, "EkoBags - |cff3fc7ebRose|r")
    eq(tip.lines[1][2], "80111")
    a.issecretvalue = function(value) return value == 12345 end
    alt.money = 12345
    alt.fire("PLAYER_MONEY")
    eq(tip:IsShown(), false)
    eq(suite.db.bagMoney["Player-2"].copper, 12)
    a.issecretvalue = nil
    a.GetMoney = nil
    copper.handlers.OnEnter(copper)
    eq(tip:IsShown(), false)
    eq(mod.active, true)
    a.GetMoney = function() return alt.money end
    copper.handlers.OnEnter(copper)
    eq(tip.lines[1][2], "92444")
    mod:Disable()
    eq(tip:IsShown(), false)
    alt.money = 100
    alt.fire("PLAYER_MONEY")
    eq(suite.db.bagMoney["Player-2"].copper, 12)
    copper.handlers.OnEnter(copper)
    eq(tip:IsShown(), false)
    suite.Refresh()
    alt.tick()
    copper.handlers.OnEnter(copper)
    eq(tip.lines[1][2], "80199")
    eq(#s.errors + #alt.errors, 0)

    local absent = newClient(forever, "enUS")
    local parent = absent.load(false, "EkoBags")
    absent.fire("PLAYER_LOGIN")
    absent.fire("PLAYER_MONEY")
    eq(parent.db.bagMoney, nil)

    local restricted = newClient(forever, "enUS")
    restricted.env.issecretvalue = function(value) return value == "Player-1" end
    local account = restricted.load(false, "EkoMerchant")
    restricted.fire("PLAYER_LOGIN")
    eq(account.context.keys.character, nil)
    eq(account.db.bagMoney, nil)
    eq(#restricted.errors, 0)

    local anonymous = newClient(forever, "enUS")
    anonymous.env.UnitName = function() return nil end
    local _, fallback = anonymous.load(false, "EkoMerchant")
    anonymous.fire("PLAYER_LOGIN")
    eq(fallback.View.panel.title.text, "EkoBags")
end

local function exerciseSortOnOpen(forever)
    local s = newClient(forever, "enUS")
    local g = s.env
    local host = g.ContainerFrameCombinedBags
    s.addBag(0, 4)
    s.addBag(1, 2)
    if not forever then s.addBag(5, 2) end
    s.item(1, 101, 2, 10)
    s.item(2, 102, 1, 10)
    local core, bags = s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    local function open(expected)
        host:Show()
        s.tick()
        eq(s.sorts, expected)
    end
    local function close()
        host:Hide()
        s.tick()
    end
    s.cursor = "item"
    open(0)
    s.cursor = nil
    s.fire("CURSOR_CHANGED")
    s.tick()
    eq(s.sorts, 0)
    close()
    s.slots[2].isLocked = true
    open(0)
    close()
    s.slots[2].isLocked = false
    open(1)
    close()
    open(1)
    s.fire("BAG_UPDATE_DELAYED")
    s.fire("BAG_UPDATE_COOLDOWN")
    s.fire("PLAYER_MONEY")
    s.slots[1].isFiltered = true
    core.Edit(bags, "account", "columns", 8)
    core.Edit(bags, "account", "reverse", true)
    close()
    open(1)

    -- Check the physical slots again, including changes with the window shut.
    s.slots[1], s.slots[2] = s.slots[2], s.slots[1]
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(s.sorts, 1)
    close()
    open(2)
    close()
    s.slots[2].stackCount = 3
    g.MerchantFrame:Show()
    open(2)
    g.MerchantFrame:Hide()
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(s.sorts, 2)
    close()
    open(3)
    close()
    s.contents[1][1], s.slots[1] = s.slots[1], nil
    open(4)
    close()
    s.contents[1][1] = nil
    open(5)
    close()
    s.item(4, 103, 1, 10)
    open(6)
    close()
    s.sizes[1] = 3
    open(7)
    close()
    -- Never probe negative bag IDs without an enabled keyring.
    s.contents[-1], s.contents[-2] = { { itemID = 10 } }, { { itemID = 20 } }
    s.fire("BAG_UPDATE_DELAYED")
    open(7)
    close()
    if not forever then
        s.contents[5][1] = { itemID = 200, stackCount = 2 }
        open(8)
        close()
        open(8)
        close()
    end

    local before = s.sorts
    core.Edit(bags, "account", "sort", false)
    open(before)
    local button = bags.View.panel.sort
    button.handlers.OnClick(button)
    button.handlers.OnClick(button)
    eq(s.sorts, before+2)
    s.slots[4] = nil
    button.handlers.OnClick(button)
    close()
    core.Edit(bags, "account", "sort", true)
    open(before+3)
    close()
    eq(#s.errors, 0)

    -- The comparison is session state, even with the same saved profile and items.
    local reload = newClient(forever, "enUS")
    reload.env.EkoUIDB = core.db
    reload.sizes, reload.contents = s.sizes, s.contents
    reload.load(false, "EkoMerchant")
    reload.fire("PLAYER_LOGIN")
    reload.env.ContainerFrameCombinedBags:Show()
    reload.tick()
    eq(reload.sorts, 1)
    eq(#reload.errors, 0)
end

local function trackItemGUIDs(s)
    local g = s.env
    g.ItemLocation = { CreateEmpty = function()
        return {
            SetBagAndSlot = function(self, bag, slot) self.bag, self.slot = bag, slot end,
            IsValid = function(self) return g.C_Item.DoesItemExist(self) end,
        }
    end }
    g.C_Item.DoesItemExist = function(loc) return not s.invalid and s.contents[loc.bag][loc.slot] ~= nil end
    g.C_Item.GetItemGUID = function(loc)
        assert(g.C_Item.DoesItemExist(loc))
        return s.contents[loc.bag][loc.slot].guid
    end
end

local function keyringClient(forever)
    local s = newClient(forever, "enUS")
    trackItemGUIDs(s)
    local g, ring = s.env, s.keyring()
    s.keysEnabled, s.showKeys = true, true
    s.addBag(0, 3)
    s.addBag(-1, 4)
    local host = g.ContainerFrameCombinedBags
    local function reopen(expected)
        host:Hide()
        s.tick()
        host:Show()
        s.tick()
        eq(s.sorts, expected)
    end
    return s, ring, s.contents[-1], reopen
end

local function exerciseKeyringSort(forever)
    local s, ring, keys, reopen = keyringClient(forever)
    s.sizes[-1] = 0 -- Fall back to GetKeyRingSize when only it reports slots.
    keys[1] = { itemID = 101, stackCount = 1, guid = "First" }
    local E, B = s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    reopen(1)
    eq(ring:IsShown(), true)
    keys[1].itemID = 102
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(s.sorts, 1)
    reopen(2)
    reopen(2)
    s.env.ContainerFrameCombinedBags:Hide()
    s.tick()
    keys[1].stackCount = 2
    reopen(3)
    keys[4], keys[1] = keys[1], nil
    reopen(4)
    keys[4] = nil
    reopen(5)
    reopen(5)
    s.showKeys = false
    reopen(5)
    keys[2] = { itemID = 103, isLocked = true, guid = "Second" }
    reopen(5)
    keys[2].isLocked = false
    reopen(6)
    eq(ring:IsShown(), false)
    keys[2].guid = "Replacement"
    reopen(7)
    reopen(7)
    E.Edit(B, "account", "sort", false)
    keys[2] = nil
    reopen(7)
    E.Edit(B, "account", "sort", true)
    reopen(8)
    eq(#s.errors, 0)
end

local function exerciseKeyringMove(forever)
    local s, ring, keys, reopen = keyringClient(forever)
    keys[1] = { itemID = 101, stackCount = 1, guid = "Key" }
    s.item(1, 102, 2, 10).guid = "First"
    s.item(2, 102, 2, 10).guid = "Second"
    local sort = s.env.C_Container.SortBags
    s.env.C_Container.SortBags = function()
        sort()
        if s.sorts == 2 then keys[2], keys[4] = keys[4], nil end
    end
    s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    reopen(1)
    -- A drop can arrive before result tracking expires without a cursor event.
    keys[4], keys[1] = keys[1], nil
    s.fire("BAG_UPDATE", -1)
    s.fire("BAG_UPDATE_DELAYED")
    eq(s.sorts, 1)
    reopen(2)
    -- Accept the synchronous key move and a later ordinary stack merge.
    eq(keys[2].guid, "Key")
    s.slots[1].stackCount, s.slots[2] = 4, nil
    s.fire("BAG_UPDATE_DELAYED")
    reopen(2)
    -- Empty expansion and visibility alone are ignored. Both destinations
    -- below are beyond the four displayed buttons, after tracking expires.
    s.showKeys, s.sizes[-1] = false, 12
    reopen(2)
    eq(ring:IsShown(), false)
    keys[9], keys[2] = keys[2], nil
    reopen(3)
    s.tick()
    keys[12], keys[9] = keys[9], nil
    reopen(4)
    reopen(4)
    eq(#s.errors, 0)
end

local function exerciseKeyringReturn(forever)
    local s, ring, keys, reopen = keyringClient(forever)
    local g = s.env
    local key = { itemID = 101, stackCount = 1, hyperlink = "item:101" }
    keys[3] = key
    local E, B = s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    reopen(1)
    -- SortBags returned with the key still in slot 3. A later update shows
    -- slot 1, then the player puts it back in 3 before the next opening.
    for pass = 1, 2 do
        keys[1], keys[3] = key, nil
        if pass == 1 then
            s.fire("BAG_UPDATE", -1)
        else
            -- Only the delayed event sees the move, while an ordinary stack is locked.
            s.item(1, 102, 1, 10).isLocked = true
        end
        s.fire("BAG_UPDATE_DELAYED")
        s.slots[1] = nil
        s.tick()
        s.cursor = "item"
        s.fire("CURSOR_CHANGED")
        keys[3], keys[1] = key, nil
        s.cursor = nil
        s.fire("CURSOR_CHANGED")
        s.fire("BAG_UPDATE", -1)
        s.fire("BAG_UPDATE_DELAYED")
        s.tick()
        eq(s.sorts, pass)
        reopen(pass+1)
    end
    reopen(3)

    -- Two keyring updates can be coalesced into one delayed event. Even with
    -- bags closed and ordinary items locked, the intermediate move matters.
    g.ContainerFrameCombinedBags:Hide()
    s.tick()
    s.showKeys = false
    local ordinary = s.item(1, 102, 1, 10)
    ordinary.isLocked = true
    keys[1], keys[3] = key, nil
    s.fire("BAG_UPDATE", -1)
    keys[3], keys[1] = key, nil
    s.fire("BAG_UPDATE", -1)
    s.fire("BAG_UPDATE_DELAYED")
    reopen(3)
    s.slots[1] = nil
    g.MerchantFrame:Show()
    reopen(3)
    g.MerchantFrame:Hide()
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    reopen(3)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    s.tick()
    eq(s.sorts, 3)
    reopen(4)
    eq(ring:IsShown(), false)

    -- Delayed updates alone also work after a pickup cancels result tracking.
    s.cursor = "item"
    s.fire("CURSOR_CHANGED")
    s.cursor = nil
    keys[2], keys[3] = key, nil
    s.fire("BAG_UPDATE_DELAYED")
    keys[3], keys[2] = key, nil
    s.fire("BAG_UPDATE_DELAYED")
    reopen(5)
    -- If the key was locked on update, observe its position on unlock.
    key.isLocked = true
    keys[2], keys[3] = key, nil
    s.fire("BAG_UPDATE", -1)
    s.fire("BAG_UPDATE_DELAYED")
    key.isLocked = false
    s.fire("ITEM_LOCK_CHANGED", -1, 2)
    keys[3], keys[2] = key, nil
    s.fire("BAG_UPDATE", -1)
    reopen(6)
    reopen(6)

    -- A manual sort consumes the move too.
    keys[1], keys[3] = key, nil
    s.fire("BAG_UPDATE", -1)
    keys[3], keys[1] = key, nil
    E.Edit(B, "account", "sort", false)
    reopen(6)
    local button = B.View.panel.sort
    button.handlers.OnClick(button)
    eq(s.sorts, 7)
    E.Edit(B, "account", "sort", true)
    reopen(7)
    eq(#s.errors, 0)
end

local function exerciseKeyringBounds(forever)
    local s, ring, keys, reopen = keyringClient(forever)
    local g = s.env
    local key = { itemID = 101, guid = "Key" }
    keys[3], s.sizes[-1] = key, 1
    local getItem = g.C_Container.GetContainerItemInfo
    g.C_Container.GetContainerItemInfo = function(bag, slot)
        assert(bag >= 0 or (bag == -1 and slot >= 1 and slot <= 4))
        return getItem(bag, slot)
    end
    s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    reopen(1)
    keys[4], keys[3] = key, nil
    reopen(2)
    s.showKeys = false
    keys[3], keys[4] = key, nil
    reopen(3)
    eq(ring:IsShown(), false)
    -- Repeated events, changes to appearance and untrusted intermediate
    -- reads must leave the last confirmed layout intact.
    local hidden = {}
    g.issecretvalue = function(value) return value == hidden end
    key.isFiltered, key.iconFileID = true, 123
    s.fire("BAG_UPDATE", -1)
    s.fire("BAG_UPDATE_DELAYED")
    s.cursor, keys[3] = "item", nil
    s.fire("CURSOR_CHANGED")
    s.fire("BAG_UPDATE", -1)
    s.cursor, keys[3] = nil, key
    s.fire("CURSOR_CHANGED")
    s.fire("BAG_UPDATE_DELAYED")
    reopen(3)
    keys[4], keys[3] = key, nil
    s.fire("BAG_UPDATE", hidden)
    s.fire("BAG_UPDATE", -2)
    key.isLocked = true
    s.fire("BAG_UPDATE", -1)
    key.isLocked, key.guid = false, hidden
    s.fire("BAG_UPDATE_DELAYED")
    key.guid = "Key"
    local size = g.GetKeyRingSize
    g.GetKeyRingSize = function() return hidden end
    reopen(3)
    g.GetKeyRingSize = size
    keys[3], keys[4] = key, nil
    s.fire("ITEM_LOCK_CHANGED", -1, 3)
    reopen(3)
    eq(#s.errors, 0)
end

local function exerciseKeyringIdentity(forever)
    local s, ring, keys, reopen = keyringClient(forever)
    local g = s.env
    s.showKeys, g.GetKeyRingSize = false, nil
    local key = { itemID = 101, stackCount = 1, hyperlink = "item:101" }
    keys[1] = key
    s.invalid = true
    s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    reopen(1)
    eq(ring:IsShown(), false)
    s.tick()
    keys[2], keys[1] = key, nil
    reopen(2)
    -- A valid location can also lack a GUID. The same key stays unchanged.
    s.invalid = false
    reopen(2)
    keys[3], keys[2] = key, nil
    reopen(3)
    reopen(3)
    -- The exception never applies to ordinary items, even with a link.
    local item = s.item(1, 102, 1, 10)
    reopen(3)
    item.guid = "Ordinary"
    reopen(4)

    -- No fallback for locked or restricted data. Unlocking alone cannot sort.
    keys[4], keys[3] = key, nil
    key.isLocked = true
    reopen(4)
    key.isLocked = false
    key.itemID = nil
    reopen(4)
    key.itemID, key.stackCount = 101, 0
    reopen(4)
    key.stackCount = 1
    local hidden = {}
    g.issecretvalue = function(value) return value == hidden end
    local exists = g.C_Item.DoesItemExist
    g.C_Item.DoesItemExist = function(loc) return loc.bag == -1 and hidden or exists(loc) end
    reopen(4)
    g.C_Item.DoesItemExist = exists
    for _, field in ipairs({ "itemID", "stackCount", "isLocked", "guid", "hyperlink" }) do
        local value = key[field]
        key[field] = hidden
        reopen(4)
        key[field] = value
    end
    s.sizes[-1] = hidden
    reopen(4)
    s.sizes[-1] = 4
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(s.sorts, 4)
    reopen(5)
    reopen(5)
    eq(#s.errors, 0)
end

-- The native sort deliberately ignores keys. Emulate the client's synchronous
-- cursor events and a locked source that can outlive the drop request.
local function packingClient(forever, slots)
    local s, _, keys, reopen = keyringClient(forever)
    local g, held, source = s.env
    local calls = {}
    s.clears, s.moves = 0, calls
    for i, slot in ipairs(slots) do
        keys[slot] = { itemID = 101+i, stackCount = 1, hyperlink = "item:" .. (101+i),
            guid = "Key" .. i, isLocked = false }
    end
    g.GetCursorInfo = function()
        if held then return "item", held.itemID, held.hyperlink end
        return s.cursor
    end
    g.C_Cursor = { GetCursorItem = function()
        if held then return { GetBagAndSlot = function() return -1, source end } end
    end }
    g.ClearCursor = function()
        assert(held)
        s.clears = s.clears+1
        held.isLocked = false
        held = nil
        s.fire("CURSOR_CHANGED")
    end
    g.C_Container.PickupContainerItem = function(bag, slot)
        assert(bag == -1 and s.keysEnabled and not s.combat and not s.cursor)
        assert(g.ContainerFrameCombinedBags:IsVisible() and not s.merchant)
        calls[#calls+1] = slot
        if not held then
            assert(keys[slot] and not keys[slot].isLocked)
            held, source = keys[slot], slot
            held.isLocked = true
            s.fire("CURSOR_CHANGED")
            s.fire("ITEM_LOCK_CHANGED", bag, slot)
            if s.onPickup then s.onPickup() end
        else
            assert(not keys[slot] and slot < source and not s.finish)
            if s.onDrop and s.onDrop() then return end
            local key, from = held, source
            held = nil
            s.fire("CURSOR_CHANGED")
            s.finish = function()
                s.finish = nil
                keys[slot], keys[from], key.isLocked = key, nil, false
            end
            if not s.delayed then s.finish() end
        end
    end
    local E, B = s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    return s, keys, reopen, E, B
end

local function exercisePacking(forever)
    local s, keys, reopen, E, B = packingClient(forever, { 4 })
    local g = s.env
    s.sizes[-1] = 1 -- The fourth displayed slot still holds the key.
    for i = 1, 3 do
        reopen(i)
        eq(keys[4], nil)
        eq(keys[1].guid, "Key1")
        eq(g.GetCursorInfo(), nil)
        reopen(i)
        keys[4], keys[1] = keys[1], nil
        s.fire("BAG_UPDATE_DELAYED")
        eq(#s.moves, i*2)
    end
    E.Edit(B, "account", "sort", false)
    reopen(3)
    B.View.panel.sort.handlers.OnClick(B.View.panel.sort)
    eq(s.sorts, 4)
    eq(#s.moves, 6)
    eq(keys[4].guid, "Key1")
    E.Edit(B, "account", "sort", true)
    E.Edit(B, "account", "reverse", true)
    eq(#s.moves, 6)
    s.showKeys = false
    reopen(5)
    eq(keys[1].guid, "Key1")
    reopen(5)
    -- The prior sort timeout and the next open can run on the same frame.
    keys[4], keys[1] = keys[1], nil
    g.ContainerFrameCombinedBags:Hide()
    g.ContainerFrameCombinedBags:Show()
    s.tick()
    eq(s.sorts, 6)
    eq(keys[1].guid, "Key1")
    eq(#s.errors, 0)

    s, keys, reopen = packingClient(forever, { 1, 3, 4, 8 })
    s.sizes[-1] = 8
    keys[3].guid = nil -- The keyring can lack usable GUIDs.
    keys[4].itemID, keys[4].hyperlink = keys[3].itemID, keys[3].hyperlink
    reopen(1)
    eq(table.concat(s.moves, ","), "3,2,4,3,8,4")
    eq(keys[1].guid, "Key1")
    eq(keys[2].guid, nil)
    eq(keys[3].guid, "Key3")
    eq(keys[4].guid, "Key4")
    eq(keys[8], nil)
    reopen(1)
    eq(#s.errors, 0)
end

local function exerciseDelayedPacking(forever)
    local s, keys, reopen = packingClient(forever, { 2, 3, 4 })
    local g = s.env
    local first = s.item(1, 200, 1, 10)
    first.guid = "Ordinary"
    local sort = g.C_Container.SortBags
    g.C_Container.SortBags = function()
        sort()
        first.isLocked = true
    end
    s.delayed = true
    reopen(1)
    eq(#s.moves, 0)
    s.fire("BAG_UPDATE_DELAYED")
    eq(#s.moves, 0)
    first.isLocked = false
    s.slots[2], s.slots[1] = first, nil
    s.fire("ITEM_UNLOCKED", 0, 1)
    eq(#s.moves, 2)
    -- Neither a lock nor an unchanged, apparently unlocked, layout proves a drop.
    s.fire("BAG_UPDATE_DELAYED")
    keys[2].isLocked = false
    s.fire("ITEM_LOCK_CHANGED", -1, 2)
    eq(#s.moves, 2)
    keys[2] = nil -- An update can clear the source before populating the target.
    s.fire("BAG_UPDATE_DELAYED")
    eq(#s.moves, 2)
    s.finish()
    keys[1].isLocked = true
    s.fire("BAG_UPDATE_DELAYED")
    eq(#s.moves, 2)
    keys[1].isLocked = false
    s.fire("ITEM_LOCK_CHANGED", -1, 1)
    eq(#s.moves, 4)
    s.finish()
    -- This is a confirmation of our drop, not another player move.
    s.fire("BAG_UPDATE", -1)
    eq(#s.moves, 4)
    s.fire("BAG_UPDATE_DELAYED")
    eq(table.concat(s.moves, ","), "2,1,3,2,4,3")
    s.finish()
    s.fire("BAG_UPDATE_DELAYED")
    for i = 1, 3 do eq(keys[i].guid, "Key" .. i) end
    eq(keys[4], nil)
    eq(s.slots[2], first)
    reopen(1)
    eq(#s.errors, 0)

    -- A synchronous native keyring edit invalidates the plan.
    s, keys, reopen = packingClient(forever, { 3, 4 })
    sort = s.env.C_Container.SortBags
    s.env.C_Container.SortBags = function()
        sort()
        keys[2], keys[3] = keys[3], nil
    end
    reopen(1)
    eq(#s.moves, 0)
    eq(keys[2].guid, "Key1")
    eq(keys[4].guid, "Key2")

    -- Closing cancels later moves but a submitted drop can still settle.
    s, keys, reopen = packingClient(forever, { 4 })
    s.delayed = true
    reopen(1)
    s.env.ContainerFrameCombinedBags:Hide()
    s.finish()
    s.fire("BAG_UPDATE_DELAYED")
    reopen(1)
    eq(keys[1].guid, "Key1")
    eq(#s.moves, 2)
end

local function exercisePackingAvailability(forever)
    local hidden = {}
    for _, unsafe in ipairs({
        function(s, g) s.cursor = "item" end,
        function(s, g) s.cursor = hidden end,
        function(s, g) s.merchant = true end,
        function(s, g) s.combat = true end,
        function(s, g) g.LootFrame = g.CreateFrame("Frame") end,
        function(s, g) g.SpellIsTargeting = function() return true end end,
        function(s, g) g.InputUtil = { IsGamepadUIEnabled = function() return true end } end,
        function(s, g) s.keysEnabled = hidden end,
        function(s, g) g.GetKeyRingSize = function() return hidden end end,
        function(s, g) s.contents[-1][4].isLocked = true end,
        function(s, g) s.contents[-1][4].hyperlink = hidden end,
        function(s, g) s.contents[-1][4].itemID = hidden end,
    }) do
        local s, keys, reopen = packingClient(forever, { 4 })
        s.env.issecretvalue = function(value) return value == hidden end
        unsafe(s, s.env)
        reopen(0)
        eq(#s.moves, 0)
        eq(keys[1], nil)
        eq(#s.errors, 0)
    end
    for _, unavailable in ipairs({
        function(s, g) g.C_Container.PickupContainerItem = nil end,
        function(s, g) g.ClearCursor = nil end,
        function(s, g) g.C_Cursor = nil end,
        function(s, g) s.keysEnabled = false end,
        function(s, g) g.C_ActionBar = nil end,
        function(s, g) g.C_EventUtils = { IsEventValid = function(event) return event ~= "ITEM_UNLOCKED" end } end,
    }) do
        local s, keys, reopen = packingClient(forever, { 4 })
        unavailable(s, s.env)
        reopen(1)
        reopen(1)
        eq(#s.moves, 0)
        eq(keys[1], nil)
        eq(#s.errors, 0)
    end
    local s, keys, reopen = packingClient(forever, { 4 })
    s.env.ContainerFrameCombinedBags:Show()
    s.cursor = "item"
    s.fire("CURSOR_CHANGED")
    s.cursor = nil
    s.fire("CURSOR_CHANGED")
    s.tick()
    eq(s.sorts, 0)
    eq(#s.moves, 0)
    reopen(1)
    eq(keys[1].guid, "Key1")

    -- Inconsistent cursor APIs cannot authorize a pickup or a cancellation.
    s, keys, reopen = packingClient(forever, { 4 })
    s.env.C_Cursor.GetCursorItem = function() return { GetBagAndSlot = function() return 0, 4 end } end
    reopen(1)
    eq(#s.moves, 0)
    eq(s.clears, 0)
end

local function exercisePackingInterruptions(forever)
    for _, interrupt in ipairs({
        function(s) s.env.ContainerFrameCombinedBags:Hide() end,
        function(s, E, B) B:Disable() end,
        function(s) s.env.SlashCmdList.EKOSYSTEM("reset all") end,
        function(s, E, B) E.Edit(B, "account", "sort", false) end,
        function(s) s.fire("GLOBAL_MOUSE_DOWN", "LeftButton") end,
        function(s) s.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", 5) end,
        function(s) s.fire("LOOT_OPENED") end,
        function(s) s.fire("BAG_CONTAINER_UPDATE") end,
        function(s) s.fire("PLAYER_REGEN_DISABLED") end,
        function(s) s.fire("ADDON_ACTION_BLOCKED", "EkoBags", "C_Container.PickupContainerItem()") end,
        function(s) s.cursor = "item" s.fire("CURSOR_CHANGED") s.cursor = nil end,
        function(s) s.env.InputUtil = { IsGamepadUIEnabled = function() return true end } end,
        function(s) s.merchant = true end,
        function(s) s.keysEnabled = false end,
        function(s) s.contents[-1][4].guid = "Replacement" end,
        function(s) s.tick() end, -- The observation timeout only stops work.
    }) do
        local s, keys, reopen, E, B = packingClient(forever, { 2, 4 })
        s.delayed = true
        reopen(1)
        eq(#s.moves, 2)
        interrupt(s, E, B)
        s.finish()
        s.fire("ITEM_UNLOCKED", -1, 2)
        s.fire("BAG_UPDATE_DELAYED")
        s.tick()
        eq(#s.moves, 2)
        eq(keys[2], nil)
        eq(s.sorts, 1)
        eq(#s.errors, 0)
    end
end

local function exercisePickupGuard(forever)
    local hidden = {}
    for _, interrupt in ipairs({
        function(s, keys) keys[1] = { itemID = 800, guid = "Other" } end,
        function(s, keys) keys[3].guid = "Replacement" end,
        function(s, keys) keys[4].isLocked = true end,
        function(s, keys) keys[1] = hidden end,
        function(s) s.env.TradeFrame:Show() end,
        function(s) s.merchant = true end,
        function(s) s.combat = true end,
        function(s) s.keysEnabled = false end,
        function(s) s.env.ContainerFrameCombinedBags:Hide() end,
        function(s) s.fire("ADDON_ACTION_FORBIDDEN", "EkoBags", "PickupContainerItem()") end,
        function() error("blocked pickup") end,
    }) do
        local s, keys, reopen = packingClient(forever, { 3, 4 })
        s.env.issecretvalue = function(value) return value == hidden end
        s.onPickup = function() interrupt(s, keys) end
        reopen(1)
        eq(table.concat(s.moves, ","), "3")
        eq(s.clears, 1)
        eq(s.env.GetCursorInfo(), nil)
        eq(keys[4].guid, "Key2")
        eq(#s.errors, 0)
    end
    -- Don't drop or cancel an unknown cursor, including the same ID from an ordinary bag.
    for _, replace in ipairs({
        function(g) g.GetCursorInfo = function() return "item", 999 end end,
        function(g) g.GetCursorInfo = function() return "item", hidden end end,
        function(g) g.GetCursorInfo = function() return "item", 102, "item:999" end end,
        function(g) g.C_Cursor.GetCursorItem = function() return nil end end,
        function(g) g.C_Cursor.GetCursorItem = function() return { GetBagAndSlot = function() return 0, 3 end } end end,
    }) do
        local s, keys, reopen = packingClient(forever, { 3, 4 })
        s.env.issecretvalue = function(value) return value == hidden end
        s.onPickup = function() replace(s.env) end
        reopen(1)
        eq(#s.moves, 1)
        eq(s.clears, 0)
        eq(keys[1], nil)
        eq(#s.errors, 0)
    end
    local s, keys, reopen = packingClient(forever, { 2, 4 })
    s.onDrop = function()
        s.fire("ADDON_ACTION_BLOCKED", "EkoBags", "C_Container.PickupContainerItem()")
        return true
    end
    reopen(1)
    eq(s.clears, 1)
    eq(keys[2].guid, "Key1")
    keys[4].guid = "Other"
    reopen(2) -- The blocked pickup stays off while ordinary sorts still work.
    eq(#s.moves, 2)
    eq(#s.errors, 0)

    -- Returning normally with an empty cursor and no inventory change
    -- does not authorize the next key or a retry in the same opening.
    s, keys, reopen = packingClient(forever, { 2, 4 })
    s.onDrop = function() s.env.ClearCursor() return true end
    reopen(1)
    for i = 1, 3 do
        s.fire("ITEM_UNLOCKED", -1, 2)
        s.fire("BAG_UPDATE_DELAYED")
    end
    s.tick()
    eq(#s.moves, 2)
    eq(keys[2].guid, "Key1")
    eq(keys[4].guid, "Key2")
    eq(#s.errors, 0)
end

local function exerciseSortResults(forever)
    local s = newClient(forever, "enUS")
    local g = s.env
    local host = g.ContainerFrameCombinedBags
    s.addBag(0, 4)
    s.item(1, 101, 2, 10).guid = "First"
    s.item(2, 101, 2, 10).guid = "Second"
    trackItemGUIDs(s)
    local function swap()
        s.slots[1], s.slots[2] = s.slots[2], s.slots[1]
    end
    local sort = g.C_Container.SortBags
    g.C_Container.SortBags = function()
        sort()
        if s.sorts == 1 then swap() end
        if s.sorts == 2 then s.slots[1].isLocked = true end
    end
    local core, bags = s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    local function reopen(expected)
        host:Hide()
        host:Show()
        s.tick()
        eq(s.sorts, expected)
    end
    -- Synchronous movement and a delayed merge, even after the panel closes.
    reopen(1)
    eq(s.slots[1].guid, "Second")
    reopen(1)
    swap()
    reopen(2)
    s.fire("BAG_UPDATE_DELAYED")
    host:Hide()
    s.slots[1].isLocked = false
    s.slots[1].stackCount, s.slots[2] = 4, nil
    s.fire("BAG_UPDATE_DELAYED")
    -- One sort can report more than one batch of changes.
    s.slots[1], s.slots[3] = nil, s.slots[1]
    s.fire("BAG_UPDATE_DELAYED")
    reopen(2)
    eq(s.slots[3].stackCount, 4)
    -- A pickup ends result tracking. A change in quantity is never a sort.
    s.slots[1], s.slots[3] = s.slots[3], nil
    s.item(2, 102, 3, 10).guid = "Third"
    reopen(3)
    s.cursor = "item"
    s.fire("CURSOR_CHANGED")
    swap()
    s.cursor = nil
    s.fire("CURSOR_CHANGED")
    s.fire("BAG_UPDATE_DELAYED")
    reopen(4)
    s.slots[2].stackCount = 5
    s.fire("BAG_UPDATE_DELAYED")
    reopen(5)
    -- A replacement with the same item ID and count is still a new item.
    s.slots[2].guid = "Replacement"
    s.fire("BAG_UPDATE_DELAYED")
    reopen(6)
    bags:Disable()
    swap()
    s.fire("BAG_UPDATE_DELAYED")
    core.Refresh()
    reopen(7)

    -- An invalid or restricted item cannot authorize or consume an opening.
    s.slots[1].stackCount = 7
    s.invalid = true
    reopen(7)
    s.invalid = nil
    local hidden = {}
    g.issecretvalue = function(value) return value == hidden end
    for _, field in ipairs({ "itemID", "stackCount", "isLocked", "guid" }) do
        local value = s.slots[1][field]
        s.slots[1][field] = hidden
        reopen(7)
        s.slots[1][field] = value
    end
    g.issecretvalue = nil
    reopen(8)
    reopen(8)
    g.C_Container.SortBags = function()
        sort()
        s.fire("ADDON_ACTION_FORBIDDEN", "EkoBags", "C_Container.SortBags()")
    end
    s.slots[1] = nil
    reopen(9)
    eq(bags.Inventory.sortBlocked, true)
    s.slots[2] = nil
    reopen(9)
    eq(#s.errors, 0)
end

local function exerciseBagRefresh(forever)
    local s = newClient(forever, "enUS")
    local g = s.env
    local host, box = g.ContainerFrameCombinedBags, g.BagItemSearchBox
    local slots = s.addBag(0, 8)
    if not forever then s.addBag(5, 2) end
    s.item(1, 100, 1, 20)
    local core, bags = s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    core.Edit(bags, "account", "mode", "separate")
    host:Show()
    s.tick()
    local view = bags.View.panel
    local label = view.labels[1]
    local first, empty, search, footer = slots[1].point, slots[2].point, box.point, view.footerRule.point
    local heading, title = label.point, label.label.point
    local frames = #s.frames
    local enumerations, enumerate = 0, host.EnumerateValidItems
    function host:EnumerateValidItems()
        enumerations = enumerations + 1
        return enumerate(self)
    end
    for _, event in ipairs({ "BAG_UPDATE_COOLDOWN", "ITEM_DATA_LOAD_RESULT", "INVENTORY_SEARCH_UPDATE" }) do
        slots[2].icon:Show()
        s.fire(event)
        s.tick()
        eq(slots[2].icon:IsShown(), false)
        eq(slots[2].point, empty)
    end
    s.cursor = "item"
    s.fire("CURSOR_CHANGED")
    s.tick()
    eq(enumerations, 0)
    s.cursor = nil
    s.fire("CURSOR_CHANGED")
    s.item(2, 101, 1, 30)
    s.fire("BAG_UPDATE_COOLDOWN")
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(slots[2].icon:IsShown(), true)
    s.slots[2], s.slots[1] = s.slots[1], s.slots[2]
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(slots[1].point, first)
    eq(slots[2].point, empty)
    eq(box.point, search)
    eq(view.footerRule.point, footer)
    eq(label.point, heading)
    eq(label.label.point, title)
    eq(#s.frames, frames)
    eq(s.sorts, 1)

    -- The native updater runs its own pass after the bag event. Repair it before paint.
    host:UpdateSearchBox()
    eq(box.point[4], 36)
    eq(box:GetWidth(), host:GetWidth()-52)
    host:UpdateItems()
    eq(slots[3].icon:IsShown(), false)
    eq(slots[1].point, first)
    host:UpdateFrameSize()
    host:UpdateItemLayout()
    g.UpdateContainerFrameAnchors()
    eq(slots[1].point[1], "TOPLEFT")
    eq(host:GetWidth(), 452)
    eq(s.sorts, 1)
    -- If only one anchor was displaced, leave its neighbors untouched.
    first = slots[1].point
    slots[2]:SetPoint("BOTTOMRIGHT", 0, 0)
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(slots[1].point, first)
    eq(slots[2].point[1], "TOPLEFT")
    bags:Disable()
    host:UpdateSearchBox()
    host:UpdateItems()
    g.UpdateContainerFrameAnchors()
    eq(box.point[4], 62)
    eq(slots[3].icon:IsShown(), true)
    eq(slots[1].point[1], "BOTTOMRIGHT")
    eq(#s.errors, 0)
end

local function exerciseBagClose(forever)
    local s = newClient(forever, "enUS")
    local g, ring = s.env, s.keyring()
    local host = g.ContainerFrameCombinedBags
    s.keysEnabled, s.showKeys = true, true
    local keys = s.addBag(-1, 4)
    s.contents[-1][1] = { itemID = 800 }
    s.addBag(0, 4)
    if not forever then s.addBag(5, 2) end
    local _, bags = s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    host:Show()
    s.tick()
    local flashes = 0
    for _, frame in ipairs({ host, ring, g.ContainerFrame6 }) do
        frame.Bg:HookScript("OnShow", function() flashes = flashes + 1 end)
    end
    host:Hide()
    -- Blizzard is still counting open containers until ToggleAllBags returns.
    eq(ring:IsShown(), true)
    eq(ring.Bg:IsVisible(), false)
    eq(keys[1]:IsVisible(), false)
    if not forever then eq(g.ContainerFrame6.Bg:IsVisible(), false) end
    eq(host.Bg:IsShown(), false)
    host:Show() -- reopening before the timer cancels the close
    s.tick()
    eq(keys[1]:IsVisible(), true)
    eq(ring:IsShown(), true)
    eq(flashes, 0)
    host:Hide()
    s.tick()
    eq(ring:IsShown(), false)
    eq(ring.Bg:IsShown(), true)
    eq(host.Bg:IsShown(), true)
    eq(flashes, 0)
    host:Show()
    s.tick()
    flashes = 0
    bags.View.panel.close.handlers.OnClick(bags.View.panel.close)
    eq(ring.Bg:IsVisible(), false)
    s.tick()
    eq(ring:IsShown(), false)
    eq(flashes, 0)
    eq(#s.errors, 0)
end

local function exerciseCombatBags(forever)
    local s = newClient(forever, "enUS")
    local g = s.env
    local host = g.ContainerFrameCombinedBags
    local slots = s.addBag(0, 3)
    local reagents
    if not forever then reagents = s.addBag(5, 2) end
    s.item(1, 100, 1, 20)
    local core, bags = s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    core.Edit(bags, "account", "columns", 6)
    local view = bags.View.panel
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    g.ContainerFrame_GenerateFrame(host)
    eq(view:IsVisible(), true)
    eq(host:GetWidth(), 284)
    s.tick()
    eq(slots[1].point[1], "TOPLEFT")
    eq(slots[2].icon:IsShown(), false)
    eq(s.sorts, 0)
    if reagents then
        eq(g.ContainerFrame6:IsShown(), true)
        eq(s.opens[5], 1)
        eq(reagents[1].point[2], host)
    end
    s.item(2, 101, 1, 30)
    host:UpdateFrameSize()
    host:UpdateItemLayout()
    s.fire("BAG_CONTAINER_UPDATE")
    s.tick()
    eq(host:GetWidth(), 284)
    eq(slots[2].point[4], 60)
    eq(slots[2].icon:IsShown(), true)
    eq(view.count.text, bags.L.free:format(reagents and 3 or 1, reagents and 5 or 3))
    if reagents then
        -- ToggleBackpack_Combined only hides the combined parent. Extra slots
        -- live on another render tree and must not float over the world.
        host:Hide()
        eq(reagents[1]:IsVisible(), false)
        g.ContainerFrame_GenerateFrame(host)
        eq(reagents[1]:IsVisible(), true)
        eq(reagents[1].point[2], host)
        s.tick()
        eq(g.ContainerFrame6:IsVisible(), true)
        host:Hide()
        s.tick()
        eq(reagents[1]:IsVisible(), false)
        s.combat = false
        s.fire("PLAYER_REGEN_ENABLED")
        eq(g.ContainerFrame6:IsShown(), false)
        eq(s.sorts, 0)
        s.combat = true
        s.fire("PLAYER_REGEN_DISABLED")
    end
    g.CloseAllBags()
    host:Show()
    host:UpdateItemLayout()
    s.tick()
    eq(view:IsVisible(), true)
    eq(slots[1].point[1], "TOPLEFT")
    g.CloseAllBags()
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    s.tick()
    eq(host.Bg:IsShown(), true)
    eq(s.sorts, 0)

    -- Lockdown can start and end between the opening and its queued sort.
    host:Show()
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    s.tick()
    eq(s.sorts, 0)
    eq(view:IsVisible(), true)
    g.CloseAllBags()
    for _, block in ipairs({
        function(value) host.protected = value end,
        function(value) slots[2].restricted = value end,
        function(value) g.BagItemSearchBox.protected = value end,
        function(value) g.issecretvalue = value and function(v) return v == false end or nil end,
    }) do
        s.combat = true
        s.fire("PLAYER_REGEN_DISABLED")
        block(true)
        host:Show()
        host:UpdateFrameSize()
        host:UpdateItemLayout()
        s.tick()
        eq(host:GetWidth(), 430)
        eq(host.Bg:IsShown(), true)
        eq(slots[1].point[1], "BOTTOMRIGHT")
        block(false)
        s.combat = false
        s.fire("PLAYER_REGEN_ENABLED")
        s.tick()
        eq(view:IsVisible(), true)
        eq(host:GetWidth(), 284)
        eq(s.sorts, 0)
        g.CloseAllBags()
        s.tick()
    end
    eq(#s.errors, 0)
end

local function exerciseCombatExtras(forever)
    for _, mode in ipairs({ "all", "regular", "separate" }) do
        local s = newClient(forever, "enUS")
        local g, ring = s.env, s.keyring()
        local host = g.ContainerFrameCombinedBags
        s.keysEnabled, s.showKeys = true, true
        g.Constants.InventoryConstants.NumReagentBagSlots = 1
        if not g.ContainerFrame6 then s.reagentBag() end
        local slots, reagents, keys = s.addBag(0, 3), s.addBag(5, 2), s.addBag(-1, 4)
        s.contents[5][1], s.contents[-1][2] = { itemID = 301 }, { itemID = 200 }
        local core, bags = s.load(false, "EkoMerchant")
        s.fire("PLAYER_LOGIN")
        core.Edit(bags, "account", "mode", mode)
        local view = bags.View.panel
        local function checkGrid()
            eq(view:IsVisible(), true)
            eq(view.count.text, bags.L.free:format(4, 5))
            eq(reagents[1]:IsVisible(), true)
            eq(keys[2]:IsVisible(), true)
            eq(reagents[1]:GetParent(), g.ContainerFrame6)
            eq(keys[2]:GetParent(), ring)
            eq(reagents[1].point[2], host)
            eq(keys[2].point[2], host)
            eq(keys[2].point[5] < reagents[1].point[5], true)
            eq(reagents[1].point[5] == slots[1].point[5], mode == "all")
            eq(view.labels[#view.labels].label.text, bags.L.keyring)
            eq(ring.Bg:IsShown(), false)
            eq(g.ContainerFrame6.Bg:IsShown(), false)
            eq(s.sorts, 0)
        end
        s.combat = true
        s.fire("PLAYER_REGEN_DISABLED")
        host:Show()
        s.tick()
        checkGrid()
        host:Hide()
        eq(keys[2]:IsVisible(), false)
        eq(reagents[1]:IsVisible(), false)
        g.ContainerFrame_GenerateFrame(host)
        s.tick()
        checkGrid()
        eq(s.opens[5], 1)
        eq(s.opens[-1], 1)
        g.CloseAllBags()
        eq(keys[2]:IsVisible(), false)
        eq(reagents[1]:IsVisible(), false)
        g.ContainerFrame_GenerateFrame(host)
        s.tick()
        checkGrid()
        eq(s.opens[5], 2)
        eq(s.opens[-1], 2)
        g.CloseAllBags()
        -- Native OpenAllBags generates the reagent bag before the queued draw.
        g.ContainerFrame_GenerateFrame(host)
        g.OpenBag(5)
        s.tick()
        checkGrid()
        eq(s.opens[5], 3)
        eq(s.opens[-1], 3)
        host:Hide()
        s.tick()
        eq(keys[2]:IsVisible(), false)
        eq(reagents[1]:IsVisible(), false)
        s.combat = false
        s.fire("PLAYER_REGEN_ENABLED")
        s.tick()
        eq(ring:IsShown(), false)
        eq(g.ContainerFrame6:IsShown(), false)
        eq(ring.Bg:IsShown(), true)
        eq(s.sorts, 0)
        eq(#s.errors, 0)
    end
end

local function exerciseCombatExtraGuards(forever)
    local function prepare()
        local s = newClient(forever, "enUS")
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

local function exerciseBagPosition(forever)
    local s = newClient(forever, "enUS")
    local g = s.env
    local host = g.ContainerFrameCombinedBags
    local slots = s.addBag(0, 10)
    local core, bags = s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    host:Show()
    s.tick()
    local header = bags.View.panel.header
    eq(host.point[1], "BOTTOMRIGHT")
    eq(header.dragButtons[1], "LeftButton")
    eq(header.dragButtons[2], nil)
    header.handlers.OnEnter(header)
    eq(type(bags.L.moveHint), "string")
    eq(g.GameTooltip.text, bags.View.panel.title.text)
    eq(g.GameTooltip.hint, bags.L.moveHint)
    local x, y
    g.GetCursorPosition = function() return x*0.75, y*0.75 end
    local function drag(left, top)
        local scale = host:GetScale()
        x, y = host:GetLeft()*scale+30, host:GetTop()*scale-20
        header.handlers.OnDragStart(header)
        x, y = left+30, g.UIParent:GetHeight()-top-20
        header.handlers.OnUpdate(header)
    end
    local anchor = slots[1].point
    drag(480, 270)
    eq(host.point[1], "TOPLEFT")
    eq(host.point[4], 480)
    eq(host.point[5], -270)
    eq(slots[1].point, anchor)
    header.handlers.OnDragStop(header)
    eq(header.handlers.OnUpdate, nil)
    s.tick()
    g.UpdateContainerFrameAnchors()
    eq(host.point[4], 480)
    eq(host.point[5], -270)
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(host:GetScale(), 1)
    eq(s.sorts, 1)
    drag(200, 300)
    host:Hide()
    eq(header.handlers.OnUpdate, nil)
    host:Show()
    s.tick()
    eq(host.point[4], 480)
    eq(host.point[5], -270)
    local other = newClient(forever, "enUS")
    other.env.EkoUIDB = g.EkoUIDB
    other.env.UnitGUID = function() return "Player-2" end
    other.addBag(0, 10)
    other.load(false, "EkoMerchant")
    other.fire("PLAYER_LOGIN")
    other.env.ContainerFrameCombinedBags:Show()
    other.tick()
    eq(other.env.ContainerFrameCombinedBags.point[4], 480)
    eq(other.env.ContainerFrameCombinedBags.point[5], -270)
    g.SlashCmdList.EKOSYSTEM("  BAGS   reset ")
    s.tick()
    eq(host.point[1], "BOTTOMRIGHT")
    eq(s.sorts, 1)
    eq(g.EkoSystemOptions, nil)
    core.Undo()
    s.tick()
    eq(host.point[4], 480)
    eq(host.point[5], -270)
    host:Hide()
    s.tick()
    g.SlashCmdList.EKOSYSTEM("bags reset")
    s.tick()
    eq(host:IsShown(), false)
    eq(bags.Placement.current(), nil)
    g.SlashCmdList.EKOSYSTEM("bags reset")
    core.Undo()
    host:Show()
    s.tick()
    eq(host.point[4], 480)
    g.UIParent:SetSize(960, 540)
    s.fire("DISPLAY_SIZE_CHANGED")
    s.tick()
    eq(host.point[4], 240)
    eq(host.point[5], -135)
    drag(-100, 800)
    header.handlers.OnDragStop(header)
    s.tick()
    eq(host:GetLeft(), 0)
    eq(host:GetBottom(), 0)
    core.Undo()
    s.tick()
    eq(host.point[4], 240)
    eq(host.point[5], -135)
    drag(700, 500)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(header.handlers.OnUpdate, nil)
    header.handlers.OnDragStart(header)
    eq(header.handlers.OnUpdate, nil)
    header.handlers.OnMouseUp(header, "RightButton")
    g.SlashCmdList.EKOSYSTEM("bags reset")
    eq(s.messages[#s.messages]:find(core.L.locked, 1, true) ~= nil, true)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    s.tick()
    eq(host.point[4], 240)
    eq(host.point[5], -135)
    header.handlers.OnMouseUp(header, "RightButton")
    s.tick()
    eq(host.point[1], "BOTTOMRIGHT")
    core.Undo()
    s.tick()
    eq(host.point[4], 240)
    core.Edit(bags, "account", "columns", 20)
    g.UIParent:SetSize(640, 480)
    s.fire("UI_SCALE_CHANGED")
    s.tick()
    eq(host:GetScale() < 1, true)
    eq(host:GetRight()*host:GetScale() <= 640.01, true)
    drag(5, 65)
    header.handlers.OnDragStop(header)
    s.tick()
    eq(math.abs(host:GetLeft()*host:GetScale()-5) < 0.01, true)
    eq(math.abs(host:GetTop()*host:GetScale()-415) < 0.01, true)
    eq(s.sorts, 1)
    bags:Disable()
    eq(host.point[1], "BOTTOMRIGHT")
    eq(host:GetScale(), 1)
    eq(#s.errors, 0)
end

local function exerciseSlotSize(forever)
    local s = newClient(forever, "enUS")
    local g = s.env
    local host = g.ContainerFrameCombinedBags
    s.keyring()
    s.keysEnabled, s.showKeys = true, true
    local keys = s.addBag(-1, 4)
    s.contents[-1][1] = { itemID = 200 }
    local slots = s.addBag(0, 12, 1)
    local reagents
    if not forever then reagents = s.addBag(5, 2) end
    s.item(1, 100, 8, 20)
    slots[1].Count:SetScale(0.9)
    local core, bags = s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    core.Edit(bags, "account", "sort", false)
    core.OpenModule(bags)
    host:Show()
    s.tick()
    local row = g.EkoSystemOptions.rows.EkoBags[3]
    local slider, view = row.slider, bags.View.panel
    eq(slider.amount.text, "100%")
    eq(slider.min, 80)
    eq(slider.max, 150)
    eq(slider.step, 5)
    local width, height = host:GetWidth(), host:GetHeight()
    local labelSize = view.labels[1].label.fontSize
    local function resize(value)
        slider:SetValue(value)
        slider.handlers.OnMouseUp(slider, "LeftButton")
        s.tick()
    end
    slider:SetValue(124)
    eq(slider.amount.text, "125%")
    eq(bags.settings.slotSize, 100)
    eq(host:GetWidth(), width)
    resize(150)
    eq(bags.settings.slotSize, 150)
    eq(bags.settings.columns, "auto")
    eq(host:GetWidth(), 10*63+32)
    eq(host:GetScale(), 1)
    eq(slots[1]:GetScale(), 1.5)
    eq(slots[2]:GetScale(), 1.5)
    eq(slots[13]:GetScale(), 1.5)
    eq(slots[1].point[4]*1.5, 18)
    eq(slots[2].point[4]*1.5, 18+63)
    eq(slots[11].point[5]*1.5, -90-63)
    eq(math.abs(slots[1].Count:GetScale()*1.5-0.9) < 0.0001, true)
    eq(keys[1]:GetScale(), 1.5)
    if reagents then eq(reagents[2]:GetScale(), 1.5) end
    eq(view.labels[1].label.fontSize, labelSize)
    eq(view.labels[1]:GetHeight(), 28)
    eq(view.settings:GetHeight(), 32)
    eq(view.sort:GetHeight(), 30)
    eq(g.BagItemSearchBox:GetHeight(), 32)
    eq(host.MoneyFrame:GetScale(), 1)
    local anchor = slots[1].point
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(slots[1].point, anchor)
    eq(slots[1].Count:GetScale(), 0.9/1.5)
    core.Undo()
    s.tick()
    eq(slider.amount.text, "100%")
    eq(slots[1]:GetScale(), 1)
    eq(slots[1].Count:GetScale(), 0.9)
    eq(host:GetHeight(), height)
    eq(host:GetWidth(), width)
    slider.handlers.OnMouseWheel(slider, 1)
    s.tick()
    eq(bags.settings.slotSize, 105)
    eq(slots[1]:GetScale(), 1.05)
    s.click(core.L.character)
    resize(80)
    eq(row.path:IsShown(), true)
    eq(slider.amount.text, "80%")
    eq(host:GetWidth(), 10*34+32)
    eq(slots[1]:GetScale(), 0.8)
    core.Edit(bags, "account", "columns", 6)
    s.tick()
    eq(host:GetWidth(), 6*42+32)
    eq(slots[1].point[4]*0.8, 42)
    eq(slots[7].point[5]*0.8, -90-34)
    row.reset.handlers.OnClick(row.reset)
    s.tick()
    eq(bags.settings.slotSize, 105)
    eq(row.path:IsShown(), false)
    resize(150)
    core.Edit(bags, "account", "empty", "summary")
    s.tick()
    local tile = view.summaries[1]
    eq(tile:GetWidth(), 56)
    eq(tile:GetScale(), 1)
    eq(tile.number.text, reagents and "+13" or "+11")
    eq(slots[2]:GetScale(), 1)
    local numberSize, captionSize = tile.number.fontSize, tile.caption.fontSize
    resize(80)
    eq(tile:GetWidth(), 30)
    eq(tile.number.fontSize, numberSize)
    eq(tile.caption.fontSize, captionSize)
    resize(150)
    s.cursor = "item"
    s.fire("CURSOR_CHANGED")
    s.tick()
    eq(slots[2]:GetScale(), 1.5)
    eq(tile:IsVisible(), false)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(slider:IsEnabled(), false)
    slider.handlers.OnMouseWheel(slider, -1)
    eq(bags.settings.slotSize, 150)
    -- A protected number blocks the layout, and secret scales are never read
    -- for offsets or overwritten. The next safe refresh repairs the slot.
    slots[1].Count.protected = true
    slots[1]:SetPoint("BOTTOMRIGHT", 0, 0)
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(slots[1].point[1], "BOTTOMRIGHT")
    slots[1].Count.protected = false
    local token = {}
    slots[1].Count.scale = token
    g.issecretvalue = function(value) return value == token end
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(slots[1].point[1], "BOTTOMRIGHT")
    eq(slots[1].Count.scale, token)
    slots[1].Count.scale = 0.9
    g.issecretvalue = nil
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(slots[1].point[1], "TOPLEFT")
    eq(slots[1].Count:GetScale(), 0.9/1.5)
    local removed = table.remove(host.buttons)
    removed.protected = true
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(removed:GetScale(), 1.5)
    s.combat, removed.protected = false, false
    s.fire("PLAYER_REGEN_ENABLED")
    s.tick()
    eq(removed:GetScale(), 1)
    eq(removed.Count:GetScale(), 1)
    s.cursor = nil
    core.Edit(bags, "account", "empty", "slots")
    core.Edit(bags, "account", "columns", 15)
    g.UIParent:SetSize(800, 600)
    s.fire("DISPLAY_SIZE_CHANGED")
    s.tick()
    eq(host:GetScale(), 1)
    eq(host:GetWidth() <= 800-22, true)
    eq(slots[1]:GetScale() > 1 and slots[1]:GetScale() < 1.5, true)
    eq(bags.settings.slotSize, 150)
    -- Reserve a second line for money, even when a wider grid would fit.
    core.Edit(bags, "account", "columns", 8)
    g.UIParent:SetSize(800, 432)
    s.fire("DISPLAY_SIZE_CHANGED")
    resize(120)
    eq(host:GetScale(), 1)
    eq(host:GetHeight() <= 432-85-12, true)
    eq(slots[1]:GetScale() > 1 and slots[1]:GetScale() < 1.2, true)
    g.UIParent:SetSize(1920, 1080)
    s.fire("DISPLAY_SIZE_CHANGED")
    resize(150)
    eq(slots[1]:GetScale(), 1.5)
    g.CloseAllBags()
    s.tick()
    eq(keys[1]:GetScale(), 1)
    eq(slots[1].Count:GetScale(), 0.9)
    if reagents then eq(reagents[1]:GetScale(), 1) end
    host:Show()
    s.tick()
    eq(slots[1]:GetScale(), 1.5)
    bags:Disable()
    eq(slots[1]:GetScale(), 1)
    eq(slots[1].Count:GetScale(), 0.9)
    eq(s.sorts, 0)
    eq(#s.errors, 0)
end

local function exerciseBagFit(forever)
    local s = newClient(forever, "enUS")
    local g, ring = s.env, s.keyring()
    local host = g.ContainerFrameCombinedBags
    g.UIParent:SetSize(800, 600)
    s.keysEnabled, s.showKeys = true, true
    s.addBag(-1, 4)
    s.contents[-1][1] = { itemID = 200 }
    s.addBag(0, 24)
    for i = 1, 4 do s.addBag(i, 30) end
    if not forever then s.addBag(5, 28) end
    local core, bags = s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    core.Edit(bags, "account", "columns", 6)
    host:Show()
    s.tick()
    eq(host:GetWidth(), 6*42+32)
    eq(host:GetHeight()*host:GetScale() <= 600-85, true)
    eq(ring:GetScale(), host:GetScale())
    if not forever then eq(g.ContainerFrame6:GetScale(), host:GetScale()) end
    core.Edit(bags, "account", "columns", 20)
    s.tick()
    eq(host:GetWidth(), 20*42+32)
    eq(host:GetWidth()*host:GetScale() <= 800-10, true)
    eq(ring:GetScale(), host:GetScale())
    g.UIParent:SetSize(1920, 1080)
    s.fire("UI_SCALE_CHANGED")
    s.tick()
    eq(host:GetScale(), 1)
    eq(ring:GetScale(), 1)
    g.UIParent:SetSize(800, 600)
    g.issecretvalue = function(value) return value == 790 end
    s.fire("DISPLAY_SIZE_CHANGED")
    s.tick()
    eq(host:GetScale(), 1)
    g.issecretvalue = nil
    s.fire("DISPLAY_SIZE_CHANGED")
    s.tick()
    eq(host:GetScale() < 1, true)
    host:Hide()
    s.tick()
    eq(host:GetScale(), 1)
    eq(ring:GetScale(), 1)
    eq(#s.errors, 0)
end

local function exerciseFullRow(forever)
    local s = newClient(forever, "enUS")
    local host = s.env.ContainerFrameCombinedBags
    local items = s.addBag(0, 11)
    for i = 1, 10 do s.item(i, i, 1, 10) end
    local core, bags = s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    core.Edit(bags, "account", "empty", "summary")
    host:Show()
    s.tick()
    local gear = bags.View.panel.settings
    eq(s.env.EkoSystemOptions, nil)
    gear.handlers.OnClick(gear)
    eq(s.env.EkoSystemOptions.tabs.EkoBags.selected, true)
    local tile = bags.View.panel.summaries[1]
    eq(tile.point[4], 18)
    eq(tile.point[5], items[1].point[5]-42)
    eq(tile.number.text, "+1")
    tile.handlers.OnEnter(tile)
    s.item(11, 11, 1, 10)
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(tile:IsVisible(), false)
    eq(s.env.GameTooltip:IsShown(), false)
    eq(#s.errors, 0)
end

local function exerciseKeys(forever, locale)
    local s = newClient(forever, locale)
    local g, ring = s.env, s.keyring()
    local host, stack = g.ContainerFrameCombinedBags, g.ContainerFrameContainer
    local backpack = s.addBag(0, 3)
    -- Forever characters can have both special containers, as can the synthetic Retail case.
    g.Constants.InventoryConstants.NumReagentBagSlots = 1
    if not g.ContainerFrame6 then s.reagentBag() end
    local reagents = s.addBag(5, 2)
    s.contents[5][1] = { itemID = 301 }
    local oldLevel = stack:GetFrameLevel()
    host:SetFrameLevel(oldLevel+20)
    local keys = s.addBag(-1, 4)
    s.contents[-1][2] = { itemID = 200 }
    s.sizes[-1] = 32 -- Only the live buttons should be used.
    local core, bags = s.load()
    s.fire("PLAYER_LOGIN")
    host:Show()
    s.tick()
    eq(ring:IsShown(), false)
    s.keysEnabled = true
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(ring:IsShown(), false)
    s.showKeys = true
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    local view = bags.View.panel
    eq(view.labels[1].label.text, bags.L.keyring)
    eq(view.labels[1].icon.texture, "keyring")
    eq(view.count.text, bags.L.free:format(4, 5))
    local withKeys = host:GetHeight()
    s.contents[-1][2] = nil
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(view.labels[1]:IsVisible(), false)
    eq(host:GetHeight(), withKeys-72)
    for _, key in ipairs(keys) do eq(key:IsVisible(), false) end
    eq(view.count.text, bags.L.free:format(4, 5))
    s.cursor = "item"
    s.fire("CURSOR_CHANGED")
    s.tick()
    eq(view.labels[1]:IsVisible(), false)
    eq(keys[1]:IsVisible(), false)
    s.cursor = nil
    s.contents[-1][4] = { itemID = 200 }
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(view.labels[1]:IsVisible(), true)
    eq(keys[4]:IsVisible(), true)
    eq(host:GetHeight(), withKeys)
    s.contents[-1][2], s.contents[-1][4] = s.contents[-1][4], nil
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    for _, target in ipairs({ host, g.BagItemSearchBox, backpack[1], keys[2], reagents[1], host }) do
        s.mouseDown(target)
        eq(stack:GetFrameLevel() > host:GetFrameLevel(), true)
        eq(keys[2]:IsVisible() and reagents[1]:IsVisible(), true)
        eq(keys[2]:GetParent(), ring)
        eq(reagents[1]:GetParent(), g.ContainerFrame6)
    end
    eq(keys[2].point[2], host)
    eq(keys[2]:GetBagID(), -1)
    eq(ring.Bg:IsShown(), false)
    eq(ring:IsMouseEnabled(), false)
    core.Edit(bags, "account", "mode", "regular")
    s.tick()
    eq(view.labels[2].label.text, bags.L.keyring)
    core.Edit(bags, "account", "empty", "summary")
    s.tick()
    eq(keys[1]:IsShown(), false)
    eq(keys[2]:IsShown(), true)
    eq(#view.summaries, 2)
    eq(view.summaries[1].number.text, "+3")
    eq(view.summaries[1].point[4], 18)
    eq(view.summaries[2].number.text, "+1")
    eq(view.labels[2].label.text, bags.L.keyring)
    s.contents[-1][2] = nil
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(view.labels[2]:IsVisible(), false)
    eq(view.labels[1].label.text, bags.L.reagents)
    host:Hide()
    s.tick()
    eq(host:IsToplevel(), true)
    eq(stack:GetFrameLevel(), oldLevel)
    eq(ring:IsShown(), false)
    eq(s.sorts, 1)
    ring:Show()
    s.tick()
    s.tick()
    eq(host:IsShown(), true)
    eq(s.sorts, 1)
    eq(view.labels[2]:IsVisible(), false)
    s.contents[-1][2] = { itemID = 200 }
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(view.labels[2]:IsVisible(), true)
    eq(view.labels[2].label.text, bags.L.keyring)
    s.mouseDown(g.BagItemSearchBox)
    eq(stack:GetFrameLevel() > host:GetFrameLevel(), true)
    ring:Hide()
    s.tick()
    s.tick()
    eq(host:IsShown(), false)
    host:Show()
    s.tick()
    bags:Disable()
    eq(s.combined, false)
    eq(host:IsToplevel(), true)
    eq(stack:GetFrameLevel(), oldLevel)
    eq(ring.Bg:IsShown(), true)
    eq(ring:IsMouseEnabled(), true)
    eq(keys[1]:IsShown(), true)
    eq(keys[2].point[1], "BOTTOMRIGHT")
    eq(#s.errors, 0)
end

local function exerciseResetAll(forever, locale)
    -- The parent owns both databases, even when neither feature is loaded.
    local s = newClient(forever, locale)
    local g = s.env
    g.EkoUIDB = {
        mapX = 1, mapY = 0, mapHidden = true, shareVersions = false,
        typeface = "AddOns/Aurora.ttf", fontSize = 18,
        bagMoney = { alt = { name = "Alt", copper = 900 } },
        values = { character = { alt = { EkoBags = { junk = true }, EkoMerchant = { quick = true } } } },
    }
    g.EkoBagsDB = { version = 1, keep = { [30] = "item:30" }, sell = { [40] = "item:40" } }
    s.guild = true
    local E = s.load(true)
    s.fire("PLAYER_LOGIN")
    local P, ctx = E.Profiles, E.context
    for _, scope in ipairs(P.order) do P.set(E.db, ctx, "sample", scope, "enabled", false) end
    P.bind(E.db, ctx, "sample", "TANK")
    E.Edit({ name = "EkoBags" }, "account", "sort", false)
    local undo = E.undo
    local command = g.SlashCmdList.EKOSYSTEM
    for _, wrong in ipairs({ "reset", "reset all now", "resetall", "reset al" }) do command(wrong) end
    eq(E.undo, undo)
    eq(E.db.mapHidden, true)
    eq(g.EkoBagsDB.keep[30], "item:30")
    s.combat = true
    command("reset all")
    eq(s.messages[#s.messages]:find(E.L.locked, 1, true) ~= nil, true)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    s.tick()
    eq(E.undo, undo)
    eq(E.db.bagMoney.alt.copper, 900)
    eq(g.EkoBagsDB.keep[30], "item:30")

    E.Toggle()
    local f = g.EkoSystemOptions
    f.fontLarger.handlers.OnClick(f.fontLarger)
    f.face.handlers.OnClick(f.face)
    eq(f.sample.fontSize, 19)
    eq(f.fontMenu:IsVisible(), true)
    eq(#s.sent, 0)
    command("  ReSeT  \t ALL ")
    eq(s.messages[#s.messages]:find(E.L.resetAllDone:format(E.L.undo), 1, true) ~= nil, true)
    eq(E.db, g.EkoUIDB)
    eq(E.db.version, 1)
    eq(next(E.db.values), nil)
    eq(next(E.db.roles), nil)
    eq(E.db.bagMoney, nil)
    eq(g.EkoBagsDB, nil)
    eq(f.draft, nil)
    eq(f.fontMenu:IsVisible(), false)
    eq(f.mapToggle.label.fontPath, "mock")
    eq(f.sample.fontSize, 15)
    eq(E.mapButton:IsVisible(), true)
    eq(E.mapButton.point[4], -80)
    eq(E.mapButton.point[5], -60)
    eq(f.updateToggle.value, true)
    eq(#s.sent, 1)
    eq(f.undo:IsEnabled(), true)

    -- Loading the features later must not resurrect old profiles or migration data.
    local reload = newClient(forever, locale)
    reload.env.EkoUIDB, reload.env.EkoBagsDB = g.EkoUIDB, g.EkoBagsDB
    local restored, bags, merchant = reload.load()
    reload.fire("PLAYER_LOGIN")
    eq(bags.settings.sort, true)
    eq(merchant.Merchant.active, false)
    eq(restored.db.bagMoney.alt, nil)
    eq(reload.env.EkoBagsDB, nil)
    eq(restored.undo, nil)

    s.combat = true
    E.Undo()
    eq(E.db.mapHidden, nil)
    s.combat = false
    f.undo.handlers.OnClick(f.undo)
    eq(E.undo, nil)
    eq(E.db, g.EkoUIDB)
    eq(f.undo:IsEnabled(), false)
    eq(E.mapButton:IsVisible(), false)
    eq(E.mapButton.point[4], 100)
    eq(f.mapToggle.label.fontPath, "AddOns/Aurora.ttf")
    eq(f.sample.fontSize, 18)
    eq(f.updateToggle.value, false)
    s.fire("CHAT_MSG_ADDON", s.prefix, "9.0.0", "GUILD")
    eq(E.db.newerVersion, nil)
    eq(P.binding(E.db, ctx, "sample"), "TANK")
    eq(E.db.values.build[ctx.keys.build].sample.enabled, false)
    eq(E.db.values.character.alt.EkoMerchant.quick, true)
    eq(E.db.values.account.account.EkoBags.sort, false)
    eq(E.db.bagMoney.alt.copper, 900)
    eq(g.EkoBagsDB.keep[30], "item:30")
    eq(g.EkoBagsDB.sell[40], "item:40")
    eq(#s.errors, 0)
end

local function exerciseResetProtection(forever)
    for _, key in ipairs({ "EkoUIDB", "EkoBagsDB" }) do
        local s = newClient(forever, "enUS")
        local g = s.env
        g.EkoUIDB = { mapHidden = true }
        g.EkoBagsDB = { keep = { [30] = "item:30" } }
        g[key].version = 2
        local E = s.load(true)
        s.fire("PLAYER_LOGIN")
        if key == "EkoUIDB" then
            eq(g.SlashCmdList.EKOSYSTEM, nil)
        else
            E.Widgets.ApplyFont(nil, 18)
            local undo = E.undo
            g.SlashCmdList.EKOSYSTEM("reset all")
            eq(E.undo, undo)
            eq(E.db.fontSize, 18)
        end
        eq(s.messages[#s.messages]:find(E.L.versionError, 1, true) ~= nil, true)
        eq(g[key].version, 2)
        eq(g.EkoUIDB.mapHidden, true)
        eq(g.EkoBagsDB.keep[30], "item:30")
    end

    -- A sort queued before the reset must not run under the restored defaults.
    local s = newClient(forever, "enUS")
    local g = s.env
    g.Minimap, g.C_ChatInfo = nil, nil
    local ring = s.keyring()
    s.keysEnabled, s.showKeys = true, true
    s.addBag(0, 3)
    s.addBag(-1, 2)
    local E = s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    ring:Show()
    g.SlashCmdList.EKOSYSTEM("reset all")
    E.Undo()
    s.tick()
    s.tick()
    eq(s.sorts, 0)
    eq(g.ContainerFrameCombinedBags:IsShown(), false)
    ring:Hide()
    g.ContainerFrameCombinedBags:Show()
    g.SlashCmdList.EKOSYSTEM("reset all")
    s.tick()
    eq(s.sorts, 0)
    E.Undo()
    s.tick()
    eq(s.sorts, 0)
    g.ContainerFrameCombinedBags:Hide()
    g.ContainerFrameCombinedBags:Show()
    s.tick()
    eq(s.sorts, 1)
    eq(#s.errors, 0)
end

local function exerciseResetModules(forever, omit)
    local s = newClient(forever, "enUS")
    local g = s.env
    local host = g.ContainerFrameCombinedBags
    g.EkoUIDB = {
        newerVersion = "9.0.0", updateNotice = s.now,
        bagMoney = { alt = { name = "Alt", copper = 900 } },
        values = { account = { account = {
            EkoBags = { mode = "separate", sort = false, position = { x = 0.25, y = 0.25 } },
            EkoMerchant = { quick = true, junk = true, limit = 2 },
        } } },
    }
    g.EkoBagsDB = { version = 1, keep = { [30] = "item:30" } }
    s.bagFilters()
    s.bagFlags[1] = { [2] = true }
    s.addBag(0, 3)
    s.addBag(1, 2)
    s.item(2, 30, 1, 30)
    local E, B, M = s.load(false, omit)
    s.fire("PLAYER_LOGIN")
    if B then
        host:Show()
        s.tick()
        eq(host.point[4], 480)
        local assign = B.View.panel.labels[2].assign
        assign.handlers.OnClick(assign)
        eq(g.EkoBagsAssignments:IsVisible(), true)
        local header = B.View.panel.header
        header.handlers.OnDragStart(header)
        header.handlers.OnUpdate(header)
        s.money = 123
    end
    local review, quick, panel
    if M then
        s.merchant = true
        g.MerchantFrame:Show()
        s.fire("MERCHANT_SHOW")
        -- Leave an actionable manual selection on screen when the reset starts.
        s.item(1, 10, 1, 10)
        s.fire("BAG_UPDATE_DELAYED")
        review, quick = s.button(M.L.review), M.Merchant.quick
        s.click(M.L.review)
        panel = g.EkoMerchantReview
        eq(panel.sell:IsVisible(), true)
        eq(quick.label.text, M.L.quickSell:format(1, "10"))
    end
    E.mapButton.handlers.OnDragStart(E.mapButton)
    g.SlashCmdList.EKOSYSTEM("reset all")
    s.tick()
    eq(g.EkoSystemOptions, nil)
    eq(E.mapButton.handlers.OnUpdate, nil)
    eq(E.db.newerVersion, nil)
    eq(E.db.updateNotice, nil)
    eq(g.EkoBagsDB, nil)
    if B then
        eq(B.active, true)
        eq(B.settings.mode, "all")
        eq(B.settings.sort, true)
        eq(B.View.panel.header.handlers.OnUpdate, nil)
        eq(g.EkoBagsAssignments:IsShown(), false)
        eq(s.bagFlags[1][2], true)
        eq(#s.assignments, 0)
        eq(host.point[1], "BOTTOMRIGHT")
        eq(E.db.bagMoney.alt, nil)
        eq(E.db.bagMoney["Player-1"].copper, 123)
    else
        eq(E.db.bagMoney, nil)
    end
    if M then
        eq(M.Merchant.active, false)
        eq(panel:IsShown(), false)
        eq(review:IsShown(), false)
        eq(quick:IsShown(), false)
        panel.sell.handlers.OnClick(panel.sell)
        quick.handlers.OnClick(quick)
    end
    E.Undo()
    s.tick()
    eq(E.db.newerVersion, "9.0.0")
    eq(E.db.updateNotice, s.now)
    eq(E.db.bagMoney.alt.copper, 900)
    eq(g.EkoBagsDB.keep[30], "item:30")
    if B then
        eq(B.settings.mode, "separate")
        eq(B.settings.sort, false)
        eq(host.point[4], 480)
    end
    if M then
        eq(M.Merchant.active, true)
        eq(panel:IsShown(), false)
        eq(review:IsVisible(), true)
        eq(quick.label.text, M.L.quickSell:format(1, "10"))
    end
    eq(#s.sold, 0)
    eq(s.sorts, 0)
    eq(#s.errors, 0)
end

local function quickClient(forever, settings)
    local s = newClient(forever, "enUS")
    local g = s.env
    g.EkoUIDB = { values = { account = { account = { EkoMerchant = settings or { quick = true } } } } }
    local core, _, merchant = s.load(false, "EkoBags")
    s.fire("PLAYER_LOGIN")
    s.merchant = true
    return s, g, core, merchant
end

local function exerciseQuickVisits(forever)
    -- A saved opt-in takes effect on the first opening, even without EkoBags.
    local s, g, core, merchant = quickClient(forever)
    for i = 1, 23 do s.item(i, i, 1, 10) end
    g.MerchantFrame:Show()
    core.Refresh()
    eq(#s.sold, 0)
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 8)
    local button = merchant.Merchant.quick
    eq(button.label.text, merchant.L.limitReached)
    core.Edit(merchant, "account", "quick", false)
    core.Undo()
    core.Edit(merchant, "account", "limit", 20)
    s.fire("MERCHANT_SHOW")
    s.fire("BAG_UPDATE_DELAYED")
    s.fire("BAG_SLOT_FLAGS_UPDATED")
    s.fire("ITEM_DATA_LOAD_RESULT")
    g.MerchantFrame:Hide()
    g.MerchantFrame:Show()
    s.tick()
    eq(#s.sold, 8)
    eq(button.label.text, merchant.L.quickSell:format(4, "40"))
    button.handlers.OnClick(button)
    eq(#s.sold, 12)
    eq(button:IsEnabled(), false)
    s.fire("MERCHANT_CLOSED")
    core.Edit(merchant, "character", "quick", false)
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 12)
    core.Undo()
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 12)
    s.fire("MERCHANT_CLOSED")
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 23)
    eq(#s.errors, 0)

    -- When the event arrives first, only its priced, eligible stacks can be sold.
    s, g, core, merchant = quickClient(forever)
    s.item(1, 1, 1, 10)
    s.item(2, 2, 1, nil)
    s.item(3, 3, 1, 20).quest = true
    s.item(4, 4, 1, 20).hasNoValue = true
    s.item(5, 5, 1, 20).hasLoot = true
    s.item(6, 6, 1, 20).isLocked = true
    s.item(7, 7, 1, 20).quality = 1
    s.item(8, 8, 1, 0)
    s.item(9, 9, 1, 20)
    s.gear["item:9"] = true
    g.EkoBagsDB.keep[10] = "item:10"
    s.item(10, 10, 1, 20)
    s.sizes[1], s.excluded[1] = 1, true
    s.contents[1] = { s.item(11, 11, 1, 20) }
    s.slots[11] = nil
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 0)
    s.prices["item:2"] = 20
    s.fire("ITEM_DATA_LOAD_RESULT")
    s.fire("MERCHANT_SHOW")
    g.MerchantFrame:Show()
    s.tick()
    eq(table.concat(s.sold, ","), "1")
    eq(merchant.Merchant.quick.label.text, merchant.L.quickSell:format(1, "20"))
    core.Edit(merchant, "account", "gear", true)
    s.excluded[1] = false
    s.fire("BAG_SLOT_FLAGS_UPDATED")
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 1)
    s.fire("MERCHANT_CLOSED")
    s.fire("MERCHANT_SHOW")
    eq(table.concat(s.sold, ","), "1,2,9,11")
    eq(#s.errors, 0)
end

local function exerciseQuickStops(forever)
    -- No deferred request survives these interruptions, even after reactivation.
    for _, interrupt in ipairs({
        function(s) s.fire("MERCHANT_CLOSED") end,
        function(s, g, core) g.SlashCmdList.EKOSYSTEM("reset all") core.Undo() end,
        function(s, g, core, merchant) merchant:Disable() core.Refresh() end,
        function(s, g, core, merchant) core.Edit(merchant, "account", "quick", false) core.Undo() end,
        function(s, g, core, merchant) core.Edit(merchant, "account", "gear", true) end,
        function(s) s.fire("PLAYER_REGEN_DISABLED") s.fire("PLAYER_REGEN_ENABLED") end,
        function(s) s.item(1, 99, 1, 10) end,
        function(s) s.excluded[0] = true end,
        function(s, g) g.EkoBagsDB.keep[1] = "item:1" end,
    }) do
        local s, g, core, merchant = quickClient(forever)
        s.item(1, 1, 1, 10)
        s.fire("MERCHANT_SHOW")
        interrupt(s, g, core, merchant)
        g.MerchantFrame:Show()
        s.tick()
        eq(#s.sold, 0)
        eq(#s.errors, 0)
    end

    for _, block in ipairs({
        function(s) s.cursor = "item" end,
        function(s) s.combat = true end,
        function(s) s.merchant = false end,
        function(s, g) g.TradeFrame:Show() end,
        function(s, g) g.SpellIsTargeting = function() return true end end,
        function(s, g) g.MerchantFrame.selectedTab = 2 end,
        function(s, g) g.MerchantFrame.forbidden = true end,
        function(s, g) g.C_PlayerInteractionManager = nil end,
        function(s, g) g.C_PlayerInteractionManager.IsInteractingWithNpcOfType = function() error("restricted") end end,
        function(s, g) g.C_Container.UseContainerItem = nil end,
        function(s, g) g.C_Container.GetBackpackSellJunkDisabled = function() return nil end end,
        function(s, g) g.issecretvalue = function(value) return value == "item:1" end end,
        function(s, g) g.issecretvalue = function(value) return value == 10 end end,
    }) do
        local s, g = quickClient(forever)
        s.item(1, 1, 1, 10)
        g.MerchantFrame:Show()
        block(s, g)
        s.fire("MERCHANT_SHOW")
        s.cursor, s.combat, s.merchant, g.issecretvalue = nil, false, true, nil
        s.fire("CURSOR_CHANGED")
        s.fire("PLAYER_REGEN_ENABLED")
        s.fire("MERCHANT_SHOW")
        s.tick()
        eq(#s.sold, 0)
        eq(#s.errors, 0)
    end

    -- The merchant or next stack can change synchronously during UseContainerItem.
    for _, interrupt in ipairs({
        function(s) s.fire("MERCHANT_CLOSED") end,
        function(s, g) g.SlashCmdList.EKOSYSTEM("reset all") end,
        function(s, g, core, merchant) merchant:Disable() end,
        function(s) s.combat = true end,
        function(s) s.merchant = false end,
        function(s) s.slots[2].stackCount = 2 end,
        function(s) s.prices["item:2"] = 99 end,
        function(s, g) g.EkoBagsDB.keep[2] = "item:2" end,
        function(s, g) g.issecretvalue = function(value) return value == "item:2" end end,
    }) do
        local s, g, core, merchant = quickClient(forever, { quick = true, limit = 2 })
        s.item(1, 1, 1, 10)
        s.item(2, 2, 1, 20)
        s.afterSale = function() interrupt(s, g, core, merchant) end
        g.MerchantFrame:Show()
        s.fire("MERCHANT_SHOW")
        eq(#s.sold, 1)
        eq(s.slots[2].itemID, 2)
        eq(merchant.Merchant.quick:IsEnabled(), false)
        eq(#s.errors, 0)
    end

    for _, event in ipairs({ "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN", "restricted", "error" }) do
        local s, g, _, merchant = quickClient(forever)
        local calls = 0
        g.C_Container.UseContainerItem = function()
            calls = calls + 1
            if event == "error" then error("blocked") end
            if event == "restricted" then
                g.issecretvalue = function(value) return value == "hidden" end
                s.fire("ADDON_ACTION_BLOCKED", "EkoMerchant", "hidden")
                return
            end
            s.fire(event, "EkoMerchant", "C_Container.UseContainerItem()")
        end
        s.item(1, 1, 1, 10)
        s.item(2, 2, 1, 20)
        g.MerchantFrame:Show()
        s.fire("MERCHANT_SHOW")
        s.fire("MERCHANT_CLOSED")
        s.fire("MERCHANT_SHOW")
        eq(calls, 1)
        eq(merchant.Inventory.saleBlocked, true)
        eq(#s.errors, 0)
    end

    -- A normal return is not proof of a sale. Do not retry on any refresh.
    local s, g, core, merchant = quickClient(forever, { quick = true, limit = 1 })
    local calls = 0
    g.C_Container.UseContainerItem = function()
        calls = calls + 1
        s.fire("MERCHANT_SHOW")
        s.fire("BAG_UPDATE_DELAYED")
    end
    s.item(1, 1, 1, 10)
    g.MerchantFrame:Show()
    s.fire("MERCHANT_SHOW")
    s.fire("ITEM_DATA_LOAD_RESULT")
    core.Refresh()
    eq(calls, 1)
    eq(#s.sold, 0)
    eq(merchant.Merchant.quick.label.text, merchant.L.limitReached)
end

local function junkBadge(button)
    for _, child in ipairs(button.children) do
        if child.kind == "Frame" and child.point and child.point[1] == "TOPRIGHT" then return child end
    end
end

local function exerciseJunkShortcut(forever, locale)
    local s = newClient(forever, locale)
    local g = s.env
    local host = s.separateBag(0)
    local buttons = s.addBag(0, 3, 1, host)
    local gray = s.item(1, 21, 2, 8)
    local rare = s.item(2, 22, 3, 5)
    rare.quality, rare.itemName = 4, "Shard"
    s.item(3, 22, 1, 5).quality = 4
    local coin = buttons[1]:CreateTexture()
    coin:SetPoint("TOPLEFT", 0, 0)
    buttons[1].JunkIcon = coin
    local E, _, M = s.load(false, "EkoBags")
    local L, R = M.L, M.Rules
    s.fire("PLAYER_LOGIN")
    eq(M.settings.junkKey, false)
    eq(s.keyboard, nil)
    host:Show()
    host:UpdateItems()
    local badge = junkBadge(buttons[1])
    eq(badge:IsVisible(), true)
    eq(badge:IsMouseEnabled(), false)
    eq(badge:GetWidth(), 13)
    eq(junkBadge(buttons[2]), nil)
    eq(coin:IsVisible(), true)
    eq(coin.point[1], "TOPLEFT")
    s.mouseFocus = buttons[2]
    s.key("J")
    eq(g.EkoBagsDB, nil)
    E.Toggle()
    local f = g.EkoSystemOptions
    f.search:SetText(L.trash .. " " .. L.junkKey)
    eq(f.results[1].result.key, "junkKey")
    f.search.handlers.OnEnterPressed(f.search)
    local rows = f.rows.EkoMerchant
    local row = rows[6]
    local key = row.shortcut
    local function click(button) button.handlers.OnClick(button) end
    eq(row.focus:IsVisible(), true)
    eq(row.title.text, L.junkKey)
    eq(f.hint.text, L.junkKeyHint)
    eq(key.label.text, E.L.no)
    eq(s.keyboard:IsVisible(), false)
    click(key)
    eq(key.label.text, E.L.pressKey)
    eq(key.clear.label.text, E.L.back)
    s.bindings.B, s.overrides.K = "OPENALLBAGS", "OTHER"
    s.key("B")
    eq(key.label.text, E.L.keyConflict)
    s.key("K")
    eq(M.settings.junkKey, false)
    s.key("ESCAPE")
    eq(s.keyboard:IsVisible(), false)
    click(key)
    click(key.clear)
    eq(E.undo, nil)
    click(key)
    s.ctrl, s.alt, s.shift = true, true, true
    s.key("LCTRL")
    eq(key.selected, true)
    s.typing = f.search
    s.key("J")
    eq(M.settings.junkKey, false)
    s.typing = nil
    s.key("J", 2)
    eq(M.settings.junkKey, "ALT-CTRL-SHIFT-J")
    eq(R.get(22), nil)
    eq(row.reset:IsShown(), true)
    click(f.scopes[2])
    eq(key.label.text, "ALT-CTRL-SHIFT-J")
    eq(row.reset:IsShown(), false)
    click(key)
    s.key("U")
    eq(M.settings.junkKey, "ALT-CTRL-SHIFT-U")
    click(row.reset)
    eq(M.settings.junkKey, "ALT-CTRL-SHIFT-J")
    click(key.clear)
    eq(M.settings.junkKey, false)
    eq(row.mark:IsShown(), true)
    eq(row.reset:IsShown(), true)
    click(f.scopes[1])
    eq(key.label.text, "ALT-CTRL-SHIFT-J")
    eq(row.path.to.text:find(E.L.no, 1, true) ~= nil, true)
    eq(s.keyboard:IsVisible(), false)
    local reload = newClient(forever, locale)
    reload.env.EkoUIDB = g.EkoUIDB
    local _, _, restored = reload.load(false, "EkoBags")
    reload.fire("PLAYER_LOGIN")
    eq(restored.settings.junkKey, false)
    E.Undo()
    eq(M.settings.junkKey, "ALT-CTRL-SHIFT-J")
    s.shift = false
    s.key("J")
    eq(R.get(22), nil)
    s.shift = true
    s.key("J", 3)
    eq(R.get(22), "sell")
    eq(g.EkoBagsDB.sell[22], rare.itemName)
    eq(s.messages[#s.messages]:find(L.setJunk:format(rare.hyperlink), 1, true) ~= nil, true)
    eq(junkBadge(buttons[2]):IsVisible(), true)
    eq(junkBadge(buttons[3]):IsVisible(), true)
    s.key("J")
    eq(R.get(22), nil)
    eq(s.messages[#s.messages]:find(L.unsetJunk:format(rare.hyperlink), 1, true) ~= nil, true)
    eq(junkBadge(buttons[3]):IsVisible(), false)
    s.mouseFocus = buttons[1]
    s.key("J")
    eq(R.get(21), "keep")
    eq(badge:IsVisible(), false)
    eq(coin:IsVisible(), true)
    E.Undo()
    eq(badge:IsVisible(), true)
    click(rows[5].action)
    local panel = g.EkoMerchantReview
    click(panel.rows[2].other)
    eq(junkBadge(buttons[3]):IsVisible(), true)
    click(panel.rows[1].action)
    eq(badge:IsVisible(), false)
    eq(R.get(21), "keep")
    s.key("J")
    eq(R.get(21), "sell")
    eq(panel.rows[1].other.selected, true)
    eq(badge:IsVisible(), true)
    g.SlashCmdList.EKOSYSTEM("reset all")
    eq(s.keyboard:IsVisible(), false)
    eq(junkBadge(buttons[2]):IsVisible(), false)
    eq(badge:IsVisible(), true)
    E.Undo()
    eq(s.keyboard:IsVisible(), true)
    eq(junkBadge(buttons[2]):IsVisible(), true)
    host:Hide()
    eq(s.keyboard:IsVisible(), false)
    host:Show()
    host:UpdateItems()
    eq(junkBadge(buttons[2]):IsVisible(), true)
    eq(s.keyboard:IsVisible(), true)
    click(row.reset)
    eq(M.settings.junkKey, false)
    click(key)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(s.keyboard:IsVisible(), false)
    eq(key:IsEnabled(), false)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    click(key)
    click(f.scopes[2])
    eq(s.keyboard:IsVisible(), false)
    click(key)
    f.search:SetText("x")
    eq(s.keyboard:IsVisible(), false)
    f.search:SetText("")
    click(key)
    E.Toggle()
    eq(s.keyboard:IsVisible(), false)
    M:Disable()
    eq(next(M.BagItems.events), nil)
    eq(badge:IsVisible(), false)
    eq(junkBadge(buttons[3]):IsVisible(), false)
    host:UpdateItems()
    eq(badge:IsVisible(), false)
    eq(coin:IsVisible(), true)
    eq(M.Merchant.active, false)
    eq(#s.sold, 0)
    eq(#s.errors, 0)
end

local function exerciseJunkGuards(forever)
    local s = newClient(forever, "enUS")
    local g = s.env
    local host = g.ContainerFrameCombinedBags
    local buttons = s.addBag(0, 3, 1)
    local button = buttons[1]
    local item = s.item(1, 200, 1, 7)
    item.quality, item.hyperlink, item.itemName = 5, nil, "Charm"
    local other = s.item(2, 201, 2, 6)
    local extra
    if not forever then
        extra = s.addBag(5, 1)[1]
        s.contents[5][1] = other
    end
    local click, drag = function() end, function() end
    button:SetScript("OnClick", click)
    button:SetScript("OnDragStart", drag)
    g.EkoUIDB = { values = { account = { account = {
        EkoBags = { sort = false }, EkoMerchant = { junkKey = "J" },
    } } } }
    local E, B, M = s.load()
    local R = M.Rules
    s.fire("PLAYER_LOGIN")
    g.ContainerFrame_GenerateFrame(host)
    s.tick()
    if extra then g.ContainerFrame6:UpdateItems() end
    eq(B.active, true)
    eq(button.handlers.OnClick, click)
    eq(button.handlers.OnDragStart, drag)
    eq(button.handlers.OnKeyDown, nil)
    eq(s.keyboard.handlers.OnUpdate, nil)
    eq(s.keyboard:IsVisible(), true)
    eq(junkBadge(buttons[2]):IsVisible(), true)
    if extra then eq(junkBadge(extra):IsVisible(), true) end
    local fake = g.CreateFrame("ItemButton", nil, host)
    fake.GetBagID, fake.GetID = button.GetBagID, button.GetID
    local child = g.CreateFrame("Button", nil, button)
    for _, target in ipairs({ fake, child, g.BankFrame, g.TradeFrame, g.UIParent, s.forbidden,
        g.BagItemSearchBox, buttons[3], buttons[4] }) do
        s.mouseFocus = target
        s.key("J")
    end
    s.mouseFocus = button
    local function blocked(t, field, value)
        local before = t[field]
        t[field] = value
        s.key("J")
        t[field] = before
        eq(g.EkoBagsDB, nil)
        eq(#s.messages, 0)
    end
    blocked(s, "covered", true)
    blocked(s, "typing", g.BagItemSearchBox)
    blocked(s, "combat", true)
    blocked(s, "cursor", "item")
    blocked(s, "ctrl", true)
    blocked(s, "meta", true)
    blocked(s.bindings, "J", "TOGGLECHARACTER0")
    blocked(s.overrides, "J", "CLICK Addon")
    blocked(item, "isLocked", true)
    blocked(item, "isFiltered", true)
    blocked(item, "quality", nil)
    blocked(button, "shown", false)
    blocked(button, "forbidden", true)
    blocked(host, "forbidden", true)
    blocked(button, "HasItem", function() return nil end)
    blocked(button, "GetBagID", function() return -1 end)
    blocked(button, "GetBagID", function() return 12 end)
    blocked(button, "GetID", function() return 0 end)
    blocked(s.sizes, 0, 0)
    blocked(g, "ContainerFrameUtil_GetItemButtonAndContainer", function() return fake, host end)
    blocked(g, "ContainerFrameUtil_GetItemButtonAndContainer", function() return button, fake end)
    blocked(g.C_Container, "GetContainerItemID", function() return 333 end)
    blocked(g, "GetMouseFoci", function() return { child, button } end)
    blocked(g, "GetBindingAction", function() return nil end)
    local restricted = {}
    g.issecretvalue = function(value) return value == restricted end
    for _, field in ipairs({ "itemID", "quality", "hyperlink", "itemName", "isFiltered", "isLocked", "stackCount" }) do
        blocked(item, field, restricted)
    end
    for _, field in ipairs({ "GetCurrentKeyBoardFocus", "GetBindingAction", "IsControlKeyDown", "GetMouseFoci" }) do
        blocked(g, field, function() return restricted end)
    end
    blocked(s, "mouseFocus", restricted)
    blocked(s.slots, 1, restricted)
    blocked(button, "GetID", function() return restricted end)
    blocked(button, "GetBagID", function() return restricted end)
    blocked(g.C_Container, "GetContainerItemID", function() return restricted end)
    s.key(restricted)
    g.issecretvalue = nil
    eq(g.EkoBagsDB, nil)
    s.key("J")
    eq(s.messages[1]:find("Charm was set as junk", 1, true) ~= nil, true)
    eq(R.get(200), "sell")
    local badge = junkBadge(button)
    eq(badge:IsVisible(), true)
    item.hyperlink = "|cffa335ee|Hitem:200:0:0:0|h[Charm]|h|r"
    item.isFiltered = true
    host:UpdateSearchResults()
    eq(badge:IsVisible(), false)
    s.key("J")
    eq(R.get(200), "sell")
    item.isFiltered = false
    host:UpdateSearchResults()
    eq(badge:IsVisible(), true)
    s.key("J")
    eq(R.get(200), nil)
    eq(s.messages[2]:find(item.hyperlink .. " was set as NOT junk", 1, true) ~= nil, true)
    eq(badge:IsVisible(), false)
    -- Bag data can change before Blizzard repaints the button.
    s.slots[1] = other
    s.key("J")
    s.fire("BAG_UPDATE_DELAYED")
    eq(badge:IsVisible(), true)
    s.key("J")
    eq(R.get(201), nil)
    host:UpdateItems()
    s.key("J")
    eq(R.get(201), "keep")
    eq(badge:IsVisible(), false)
    eq(junkBadge(buttons[2]):IsVisible(), false)
    if extra then eq(junkBadge(extra):IsVisible(), false) end
    E.Undo()
    eq(badge:IsVisible(), true)
    local id = button.GetID
    button.GetID = function() return 2 end
    s.key("J")
    eq(R.get(201), nil)
    button.GetID = id
    table.remove(host.buttons, 1)
    s.key("J")
    eq(R.get(201), nil)
    host:UpdateItemSlots()
    eq(badge:IsVisible(), false)
    table.insert(host.buttons, 1, button)
    s.slots[1] = item
    host:UpdateItems()
    eq(badge:IsVisible(), false)
    for quality = 1, 8 do
        item.quality = quality
        s.key("J")
        eq(R.get(200), "sell")
        eq(junkBadge(button), badge)
        s.key("J")
        eq(R.get(200), nil)
    end
    if extra then
        s.mouseFocus = extra
        s.key("J")
        eq(R.get(201), "keep")
        E.Undo()
    end
    -- An edit at an open merchant invalidates the displayed selection.
    -- A new mark must never initiate an additional quick-sale batch.
    R.set(201, "Item", "keep")
    E.Edit(M, "account", "quick", true)
    s.merchant = true
    g.MerchantFrame:Show()
    s.fire("MERCHANT_SHOW")
    eq(M.Merchant.quick:IsEnabled(), false)
    s.mouseFocus = buttons[2]
    s.key("J")
    eq(M.Merchant.quick:IsEnabled(), true)
    s.key("J")
    eq(M.Merchant.quick:IsEnabled(), false)
    M:Disable()
    eq(s.keyboard:IsVisible(), false)
    eq(junkBadge(buttons[2]):IsVisible(), false)
    eq(button.handlers.OnClick, click)
    eq(button.handlers.OnDragStart, drag)
    eq(#s.errors, 0)
    eq(#s.sold, 0)
    eq(s.sorts, 0)

    for _, missing in ipairs({ "GetBindingAction", "GetCurrentKeyBoardFocus", "GetMouseFoci",
        "ContainerFrameUtil_GetItemButtonAndContainer", "noPropagation" }) do
        local solo = newClient(forever, "enUS")
        solo.env[missing] = nil
        solo.noPropagation = missing == "noPropagation"
        local core, _, merchant = solo.load(false, "EkoBags")
        solo.fire("PLAYER_LOGIN")
        core.OpenModule(merchant)
        local key = solo.env.EkoSystemOptions.rows.EkoMerchant[6].shortcut
        eq(key:IsEnabled(), false)
        eq(key.label.text, core.L.unavailable)
        eq(merchant.failed, nil)
        eq(#solo.errors, 0)
    end
end

local function exerciseRules(forever, locale)
    local s = newClient(forever, locale)
    local g = s.env
    local core, _, merchant = s.load(false, "EkoBags")
    local L, I, R = merchant.L, merchant.Inventory, merchant.Rules
    s.fire("PLAYER_LOGIN")
    local gray = s.item(1, 21, 2, 8)
    local rare = s.item(2, 22, 3, 5)
    rare.quality, s.quality[rare.hyperlink] = 3, 3
    core.Toggle()
    local f = g.EkoSystemOptions
    f.search:SetText(L.trash .. " " .. L.openRules)
    eq(f.results[1].result.key, "rules")
    f.search.handlers.OnEnterPressed(f.search)
    eq(g.EkoMerchantReview, nil)
    local rows = f.rows.EkoMerchant
    eq(rows[5].focus:IsVisible(), true)
    eq(f.hint.text, L.bagsHint)
    eq(rows[1].title.text, L.junk)
    for i = 2, 5 do eq(rows[i].section, nil) end
    local open = rows[5].action
    core.Edit(merchant, "account", "rules", true)
    eq(core.undo, nil)
    eq(merchant.settings.rules, nil)
    f.scopes[2].handlers.OnClick(f.scopes[2])
    eq(rows[5].reset:IsVisible(), false)
    eq(rows[5].mark:IsVisible(), false)
    eq(rows[5].path:IsVisible(), false)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(open:IsEnabled(), false)
    open.handlers.OnClick(open)
    eq(g.EkoMerchantReview, nil)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(open:IsEnabled(), true)
    open.handlers.OnClick(open)
    local panel = g.EkoMerchantReview
    eq(panel:IsVisible(), true)
    eq(panel.bags.selected, true)
    eq(panel.total.text, L.stacks:format(2))
    eq(panel.sell:IsVisible(), false)
    eq(g.EkoBagsDB, nil)
    eq(core.undo, nil)
    core.Refresh()
    eq(panel:IsVisible(), true)
    local first, second = panel.rows[1], panel.rows[2]
    eq(first.amount.text, "16")
    eq(second.amount.text, "15")
    eq(R.isJunk(21, 0), true)
    eq(R.isJunk(22, 3), false)
    first.action.handlers.OnClick(first.action)
    second.other.handlers.OnClick(second.other)
    eq(first.action.selected, true)
    eq(second.other.selected, true)
    eq(R.isJunk(21, 0), false)
    eq(R.isJunk(22, 3), true)
    eq(g.EkoBagsDB.keep[21], gray.hyperlink)
    eq(g.EkoBagsDB.sell[22], rare.hyperlink)
    core.Undo()
    eq(R.get(22), nil)
    eq(second.other.selected, false)
    second.other.handlers.OnClick(second.other)
    eq(merchant.settings.junk, false)
    eq(merchant.settings.quick, false)
    s.merchant = true
    g.MerchantFrame:Show()
    s.fire("MERCHANT_SHOW")
    s.click(L.sale)
    eq(first.item.id, 22)
    eq(panel.note.text, L.disabled)
    eq(panel.sell:IsVisible(), false)
    panel.sell.handlers.OnClick(panel.sell)
    eq(I.offer(I.scan({}), {}), false)
    eq(#s.sold, 0)
    eq(merchant.Merchant.quick, nil)
    open.handlers.OnClick(open)
    eq(panel:IsVisible(), true)
    eq(panel.bags.selected, true)
    s.slots[2] = nil
    s.fire("BAG_UPDATE_DELAYED")
    eq(second.other:IsEnabled(), false)
    second.other.handlers.OnClick(second.other)
    eq(R.get(22), "sell")
    s.click(L.marked)
    eq(panel.total.text, L.rules:format(1))
    eq(first.item.name, rare.hyperlink)
    eq(first.amount.text, "#22")
    first.handlers.OnEnter(first)
    eq(g.GameTooltip.text, rare.hyperlink)
    first.action.handlers.OnClick(first.action)
    eq(g.GameTooltip:IsShown(), false)
    eq(panel.empty.text, L.noMarks)
    eq(first.item, nil)
    eq(R.get(22), "keep")
    eq(g.EkoBagsDB.sell[22], nil)
    s.click(L.kept)
    second.action.handlers.OnClick(second.action)
    eq(g.EkoBagsDB.keep[22], nil)
    eq(g.EkoBagsDB.sell[22], rare.hyperlink)
    s.click(L.marked)
    first.other.handlers.OnClick(first.other)
    eq(R.get(22), nil)
    eq(R.toggle(21, 0, gray.hyperlink), true)
    eq(R.get(21), "sell")
    eq(R.toggle(21, 0, gray.hyperlink), true)
    eq(R.get(21), "keep")
    eq(R.toggle(22, 3, rare.hyperlink), true)
    eq(R.toggle(22, 3, rare.hyperlink), true)
    eq(R.get(22), nil)
    for id = 101, 109 do R.set(id, "Item " .. id, "sell") end
    eq(panel.number.text, "1 / 2")
    panel.next.handlers.OnEnter(panel.next)
    eq(g.GameTooltip.text, L.nextPage)
    panel.next.handlers.OnLeave(panel.next)
    panel.next.handlers.OnClick(panel.next)
    eq(first.item.id, 109)
    eq(second:IsVisible(), false)
    first.other.handlers.OnClick(first.other)
    eq(panel.number.text, "1 / 1")
    eq(first.item.id, 101)
    g.EkoBagsDB.sell[21] = "conflict"
    eq(R.get(21), "keep")
    eq(#R.list("sell"), 8)
    eq(#I.scan({}), 0)
    local reload = newClient(forever, locale)
    reload.env.EkoBagsDB = g.EkoBagsDB
    local _, _, restored = reload.load(false, "EkoBags")
    reload.fire("PLAYER_LOGIN")
    eq(restored.Rules.get(21), "keep")
    eq(restored.Rules.get(101), "sell")
    g.SlashCmdList.EKOSYSTEM("reset all")
    eq(g.EkoBagsDB, nil)
    eq(panel:IsShown(), false)
    core.Undo()
    eq(R.get(21), "keep")
    eq(R.get(101), "sell")
    g.SlashCmdList.EKOMERCHANT()
    eq(panel.bags.selected, true)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(panel:IsShown(), false)
    eq(R.set(21, gray.hyperlink, "sell"), false)
    eq(#s.sold, 0)
    s.combat = false
    merchant.failed = true
    core.Redraw()
    eq(open:IsEnabled(), false)
    open.handlers.OnClick(open)
    eq(panel:IsShown(), false)
    eq(#s.errors, 0)
end

local function exerciseMarkedSales(forever)
    local s = newClient(forever, "enUS")
    local g = s.env
    local core, _, merchant = s.load(false, "EkoBags")
    local I, R, L = merchant.Inventory, merchant.Rules, merchant.L
    s.fire("PLAYER_LOGIN")
    core.Edit(merchant, "account", "junk", true)
    local keep = g.EkoBagsDB.keep
    local function mark(slot, quality, price)
        local item = s.item(slot, 200+slot, 2, price)
        item.quality, s.quality[item.hyperlink] = quality, quality
        R.set(item.itemID, item.hyperlink, "sell")
        return item
    end
    local good = mark(1, 3, 200)
    local gear = mark(2, 4, 50)
    s.classes[gear.hyperlink] = 4
    s.item(3, 203, 2, 3)
    s.gear["item:203"] = true
    mark(4, 2, 10).quest = true
    mark(5, 2, 10).isLocked = true
    mark(6, 2, 10).hasNoValue = true
    mark(7, 2, 10).hasLoot = true
    mark(8, 2, nil)
    mark(9, 2, 0)
    mark(10, 2, 50).purchase = { money = 10, currencyCount = 0, itemCount = 0, refundSeconds = 120 }
    s.classes[mark(11, 2, 10).hyperlink] = g.Enum.ItemClass.Questitem
    local rows, total, pending = I.scan(keep)
    eq(#rows, 3)
    eq(total, 506)
    eq(pending, true)
    s.merchant = true
    g.MerchantFrame:Show()
    s.fire("MERCHANT_SHOW")
    s.excluded[0] = true
    eq(I.offer(rows, keep), false)
    s.excluded[0] = false
    good.quality = 1
    eq(#I.scan(keep), 2)
    s.quality[good.hyperlink] = 1
    eq(I.offer(rows, keep), false)
    good.quality, s.quality[good.hyperlink] = 3, 3
    good.purchase = { money = 0, currencyCount = 1, itemCount = 0, refundSeconds = 60 }
    eq(I.offer(rows, keep), false)
    good.purchase = nil
    g.MerchantFrame.selectedTab = 2
    eq(I.offer(rows, keep), false)
    g.MerchantFrame.selectedTab = 1
    g.InRepairMode = function() return true end
    eq(I.offer(rows, keep), false)
    g.InRepairMode = function() return false end
    s.cursor = "item"
    eq(I.offer(rows, keep), false)
    s.cursor = nil
    local token = {}
    g.issecretvalue = function(value) return value == token end
    gear.quality = token
    eq(I.offer(rows, keep), false)
    eq(R.toggle(token, 0), false)
    gear.quality = 4
    eq(I.offer(I.scan(nil, true), keep), false)
    R.set(201, good.hyperlink, nil)
    eq(I.offer(rows, keep), false)
    R.set(201, good.hyperlink, "sell")
    eq(I.offer(rows, keep), false)
    eq(#s.sold, 0)
    s.click(L.review)
    local panel = g.EkoMerchantReview
    eq(panel.total.text, L.total:format(3, "506"))
    eq(panel.sell.label.text, L.sell:format("506"))
    core.Edit(merchant, "account", "quick", true)
    local quick = merchant.Merchant.quick
    eq(quick.label.text, L.quickSell:format(1, "400"))
    core.Edit(merchant, "account", "gear", true)
    eq(quick.label.text, L.quickSell:format(3, "506"))
    R.set(201, good.hyperlink, "keep")
    eq(quick.label.text, L.quickSell:format(2, "106"))
    eq(panel.sell.label.text, L.sell:format("106"))
    R.set(201, good.hyperlink, "sell")
    core.Edit(merchant, "account", "gear", false)
    quick.handlers.OnClick(quick)
    eq(#s.sold, 1)
    eq(s.sold[1], 201)
    eq(panel.sell:IsShown(), false)
    s.click(L.refresh)
    s.click(L.sell:format("106"))
    eq(#s.sold, 3)
    eq(s.sold[2], 202)
    eq(s.sold[3], 203)

    -- Automatic sales use the very same rules for grays and explicitly marked items.
    s.fire("MERCHANT_CLOSED")
    mark(1, 3, 200)
    mark(2, 4, 50)
    s.item(3, 203, 2, 3)
    s.item(12, 212, 1, 10)
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 5)
    eq(s.sold[4], 201)
    eq(s.sold[5], 212)
    core.Edit(merchant, "account", "gear", true)
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 5)
    s.fire("MERCHANT_CLOSED")
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 7)
    eq(s.sold[6], 202)
    eq(s.sold[7], 203)
    eq(#s.errors, 0)
end

local function exerciseSalePages(forever)
    local s = newClient(forever, "deDE")
    local g = s.env
    local core, _, merchant = s.load(false, "EkoBags")
    local L = merchant.L
    s.fire("PLAYER_LOGIN")
    for i = 1, 10 do s.item(i, i, 1, i) end
    local purchase = g.C_Container.GetContainerItemPurchaseInfo
    g.C_Container.GetContainerItemPurchaseInfo = nil
    core.Edit(merchant, "account", "junk", true)
    eq(merchant.Merchant.active, false)
    g.SlashCmdList.EKOMERCHANT()
    local panel = g.EkoMerchantReview
    eq(panel.rows[1].item.id, 1)
    s.click(L.sale)
    eq(panel.note.text, L.merchantUnavailable)
    eq(panel.sell:IsVisible(), false)
    panel:Hide()
    g.C_Container.GetContainerItemPurchaseInfo = purchase
    core.Refresh()
    g.MerchantFrame:Show()
    s.merchant = true
    s.fire("MERCHANT_SHOW")
    s.click(L.review)
    eq(panel.total.text, L.total:format(10, "55"))
    eq(panel.sell.label.text, L.sell:format("36"))
    panel.next.handlers.OnClick(panel.next)
    eq(panel.rows[1].item.id, 9)
    eq(panel.rows[3].item, nil)
    eq(panel.total.text, L.total:format(10, "55"))
    eq(panel.sell.label.text, L.sell:format("19"))
    s.prices["item:10"] = 20
    s.click(L.sell:format("19"))
    eq(#s.sold, 0)
    eq(panel.sell:IsVisible(), false)
    s.click(L.refresh)
    s.click(L.sell:format("29"))
    eq(#s.sold, 2)
    eq(s.sold[1], 9)
    eq(s.sold[2], 10)
    s.click(L.refresh)
    eq(panel.number.text, "1 / 1")
    eq(panel.total.text, L.total:format(8, "36"))
    core.Edit(merchant, "account", "junk", false)
    panel.sell.handlers.OnClick(panel.sell)
    eq(#s.sold, 2)
    eq(#s.errors, 0)
end

-- The two Mainline MerchantFrame templates reuse the same twelve native rows.
local function nativeMerchant(g)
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

local function exerciseMerchantSkin(forever)
    local s = newClient(forever, "enUS")
    local g = s.env
    local host, checkControls = nativeMerchant(g)
    local anchor = host.point
    g.C_Container = nil -- Styling must not require either sale workflow.
    local E, _, M = s.load(false, "EkoBags")
    s.fire("PLAYER_LOGIN")
    eq(M.settings.skin, false)
    eq(next(M.Skin.events), nil)
    host:Show()
    s.fire("MERCHANT_SHOW")
    eq(host.NineSlice:GetAlpha(), 0.7)
    local start = #s.frames
    E.Edit(M, "account", "skin", true)
    eq(M.Merchant.active, false)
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
    E.Edit(M, "character", "skin", false)
    eq(host.NineSlice:GetAlpha(), 0.7)
    eq(g.MerchantItem1NameFrame:GetAlpha(), 1)
    eq(g.MerchantItem1NameFrame.vertex[2], 0)
    eq(g.MerchantFrameBottomLeftBorder:IsShown(), false)
    eq(g.BuybackBG:IsShown(), true)
    eq(next(M.Skin.events), nil)
    for i = start+1, count do eq(s.frames[i]:IsShown(), false) end
    E.Undo()
    eq(host.NineSlice:GetAlpha(), 0)
    g.SlashCmdList.EKOSYSTEM("reset all")
    eq(host.NineSlice:GetAlpha(), 0.7)
    E.Undo()
    eq(host.NineSlice:GetAlpha(), 0)
    host:Hide()
    s.fire("MERCHANT_CLOSED")
    eq(host.Bg:GetAlpha(), 1)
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

local function exerciseMerchantFallback(forever)
    local s = newClient(forever, "enUS")
    local g = s.env
    local host = nativeMerchant(g)
    local E, _, M = s.load(false, "EkoBags")
    s.fire("PLAYER_LOGIN")
    g.MerchantFrame = nil
    E.Edit(M, "account", "skin", true)
    s.fire("MERCHANT_SHOW")
    eq(M:Hint(), M.L.skin .. "   /   " .. E.L.unavailable)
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
    E.Edit(M, "account", "skin", false)
    eq(M:Hint(), M.guidance)
    eq(last.SlotTexture:GetAlpha(), 0.5)
    eq(host.NineSlice:GetAlpha(), 0.7)
    last.SlotTexture.forbidden = false
    E.Refresh()
    eq(last.SlotTexture:GetAlpha(), 1)
    E.Undo()
    eq(host.NineSlice:GetAlpha(), 0)
    E.Edit(M, "account", "junk", true)
    eq(M.Merchant.active, true)
    host.Bg:SetAlpha(0.2) -- Another addon has taken over this region.
    s.fire("ADDON_ACTION_BLOCKED", "EkoMerchant", "Texture:SetAlpha()")
    eq(host.Bg:GetAlpha(), 0.2)
    eq(host.NineSlice:GetAlpha(), 0.7)
    eq(next(M.Skin.events), nil)
    eq(M:Hint(), M.L.skin .. "   /   " .. E.L.unavailable)
    E.Refresh()
    s.fire("MERCHANT_SHOW")
    eq(host.NineSlice:GetAlpha(), 0.7)
    eq(M.Merchant.active, true)
    eq(#s.errors, 0)
    eq(#s.sold, 0)
end

local function exerciseVendor(forever, locale)
    local s = newClient(forever, locale)
    local g = s.env
    g.EkoUIDB = { values = { account = { account = { EkoBags = { junk = true } } } } }
    g.EkoBagsDB = { version = 1, keep = { [30] = "item:30" } }
    local core, absent, merchant = s.load(false, "EkoBags")
    s.fire("PLAYER_LOGIN")
    eq(absent, nil)
    eq(merchant.settings.junk, true)
    eq(merchant.settings.gear, false)
    eq(merchant.settings.limit, 8)
    eq(merchant.settings.quick, false)
    s.item(1, 10, 2, 10)
    s.gear["item:10"] = true
    s.item(2, 20, 2, 50)
    s.item(3, 30, 2, 50)
    s.item(4, 40, 1, 80).quest = true
    s.item(5, 50, 1, 80)
    s.item(6, 60, 1, nil)
    s.item(7, 70, 1, 20)
    s.merchant = true
    g.MerchantFrame:Show()
    s.fire("MERCHANT_SHOW")
    local button = merchant.Merchant.quick
    eq(button:IsVisible(), false)
    core.Edit(merchant, "character", "limit", 2)
    core.Edit(merchant, "account", "quick", true)
    local review = s.button(merchant.L.review)
    core.Edit(merchant, "character", "junk", false)
    eq(review:IsVisible(), false)
    eq(button:IsVisible(), true)
    g.SlashCmdList.EKOMERCHANT()
    eq(g.EkoMerchantReview:IsVisible(), true)
    g.SlashCmdList.EKOMERCHANT()
    core.Edit(merchant, "character", "junk", nil)
    eq(review:IsVisible(), true)
    eq(button.label.text, merchant.L.quickSell:format(2, "180"))
    eq(#s.sold, 0)
    button.handlers.OnClick(button)
    eq(#s.sold, 2)
    eq(s.sold[1], 20)
    eq(s.sold[2], 50)
    eq(button:IsEnabled(), false)
    s.fire("MERCHANT_SHOW")
    button.handlers.OnClick(button)
    eq(#s.sold, 2)
    eq(button.label.text, merchant.L.limitReached)
    s.fire("MERCHANT_CLOSED")
    s.fire("MERCHANT_SHOW")
    eq(#s.sold, 3)
    eq(s.sold[3], 70)
    eq(s.messages[#s.messages]:find(merchant.L.quickCheck:format(1, "20"), 1, true) ~= nil, true)
    eq(button.label.text, merchant.L.none)
    core.Edit(merchant, "character", "gear", true)
    eq(button.label.text, merchant.L.quickSell:format(1, "20"))
    s.slots[1].stackCount = 3
    button.handlers.OnClick(button)
    eq(#s.sold, 3)
    s.fire("MERCHANT_CLOSED")
    s.combat = true
    s.fire("MERCHANT_SHOW")
    button.handlers.OnClick(button)
    eq(#s.sold, 3)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(#s.sold, 3)
    button.handlers.OnClick(button)
    eq(#s.sold, 4)
    eq(s.sold[4], 10)
    eq(s.slots[3].itemID, 30)
    eq(s.slots[4].itemID, 40)
    eq(s.slots[6].itemID, 60)
    eq(#s.errors, 0)
end

for _, locale in ipairs({ "enUS", "enGB", "deDE", "esES", "esMX", "frFR", "itIT", "koKR",
    "ptBR", "ptPT", "ruRU", "zhCN", "zhTW", "unknown" }) do
    exercise(false, locale)
    exercise(true, locale)
    for _, forever in ipairs({ true, false }) do
        exerciseLayout(forever, locale)
        exerciseKeys(forever, locale)
        exerciseVendor(forever, locale)
        exerciseJunkShortcut(forever, locale)
        exerciseRules(forever, locale)
        exerciseResetAll(forever, locale)
    end
end

for _, forever in ipairs({ true, false }) do
    dofile("tests/merchant/learning.lua")(newClient, eq, forever, junkBadge)
    exerciseQuickVisits(forever)
    exerciseQuickStops(forever)
    exerciseMarkedSales(forever)
    exerciseSalePages(forever)
    exerciseMerchantSkin(forever)
    exerciseJunkGuards(forever)
    exerciseMerchantFallback(forever)
    exerciseResetProtection(forever)
    exerciseResetModules(forever)
    exerciseResetModules(forever, "EkoBags")
    exerciseResetModules(forever, "EkoMerchant")
    local s = newClient(forever, "enUS")
    local g = s.env
    g.UnitName = function() return "Bank", "Auctions" end
    local core = s.load(true)
    s.fire("PLAYER_LOGIN")
    local expected = forever and "Bank Auctions" or "Bank"
    eq(core.context.labels.character, expected)
    g.NameUtil = { GetFullNameWithoutRealm = function(first, second) return first .. " " .. second end }
    eq(core.Profiles.capture().labels.character, expected)
    core.Toggle()
    eq(g.EkoSystemOptions.client.text:find(expected, 1, true) ~= nil, true)
    eq(core.context.keys.character, "Player-1")
    g.issecretvalue = function(value) return value == "Auctions" end
    eq(core.Profiles.capture().labels.character, nil)
end

local function exerciseUpdates(forever)
    local function login(version, db, prepare)
        local s = newClient(forever, "enUS")
        s.guild = true
        s.env.EkoUIDB = db
        s.env.C_AddOns.GetAddOnMetadata = function() return version end
        if prepare then prepare(s) end
        local E = s.load(true)
        s.fire("PLAYER_LOGIN")
        E.Toggle()
        return s, E, s.env.EkoSystemOptions
    end
    local s, E, f = login("0.1.9")
    eq(s.prefix, "EkoSystemVer1")
    eq(f.updateToggle.value, true)
    eq(E.db.shareVersions, true)
    eq(s.sent[1][2], "?0.1.9")
    eq(s.sent[1][3], "GUILD")
    local legacy, saved, settings = login("0.1.9", { version = 1 })
    eq(#legacy.sent, 1)
    settings.updateToggle.handlers.OnClick(settings.updateToggle)
    eq(saved.db.shareVersions, false)
    local quiet, _, disabled = login("0.1.9", saved.db)
    eq(disabled.updateToggle.value, false)
    eq(quiet.prefix, nil)
    quiet.fire("PLAYER_GUILD_UPDATE")
    eq(#quiet.sent, 0)
    disabled.updateToggle.handlers.OnClick(disabled.updateToggle)
    eq(#quiet.sent, 1)
    s.fire("PLAYER_GUILD_UPDATE")
    s.fire("PLAYER_ENTERING_WORLD")
    eq(#s.sent, 1)
    s.party = true
    s.fire("GROUP_ROSTER_UPDATE")
    eq(s.sent[2][3], "PARTY")
    s.raid = true
    s.fire("GROUP_ROSTER_UPDATE")
    s.fire("GROUP_ROSTER_UPDATE")
    eq(#s.sent, 3)
    eq(s.sent[3][3], "RAID")

    local function hear(text, channel, key)
        s.fire("CHAT_MSG_ADDON", key or s.prefix, text, channel or "GUILD", "Other-Realm")
    end
    s.env.issecretvalue = function(value) return value == "9.0.0" end
    for _, bad in ipairs({ "0.1.8", "0.1.9", "0.1.9-beta.100", "9.0.0", "0.1.10-rc.2",
        "0.1.10|Tfile|t", "1.0", "1.1.0\n", "10000000.2.3", {}, "1.0.0-beta.3 junk" }) do hear(bad) end
    hear("2.0.0", "WHISPER")
    hear("2.0.0", "PARTY")
    hear("2.0.0", "GUILD", "Other")
    s.chatLocked = true
    hear("2.0.0")
    s.chatLocked = false
    eq(E.db.newerVersion, nil)
    eq(#s.messages, 0)
    local other = login("0.1.10-beta.2", { shareVersions = true })
    other.fire("CHAT_MSG_ADDON", unpack(s.sent[1]))
    other.fire("CHAT_MSG_ADDON", unpack(s.sent[1]))
    other.tick()
    eq(#other.sent, 2)
    eq(other.sent[2][2], "0.1.10-beta.2")
    s.fire("CHAT_MSG_ADDON", unpack(other.sent[2]))
    eq(E.db.newerVersion, "0.1.10-beta.2")
    eq(#s.messages, 1)
    eq(s.messages[1]:find(E.L.updateAvailable:format("0.1.10-beta.2"), 1, true) ~= nil, true)
    eq(f.updateIcon:IsVisible(), true)
    eq(f.updateIcon.point[2], f.title)
    eq(f.updateIcon.point[3], "RIGHT")
    E.Widgets.ApplyFont(nil, 20)
    eq(f.title:GetWidth(), math.ceil(f.title:GetUnboundedStringWidth()))
    eq(f.client.point[2] > 56+f.title:GetWidth()+30, true)
    hear("0.1.10-alpha.9")
    eq(E.db.newerVersion, "0.1.10-beta.2")
    hear("0.1.10-beta.10", "RAID")
    eq(E.db.newerVersion, "0.1.10-beta.10")
    hear("?0.1.10")
    hear("0.1.10")
    eq(E.db.newerVersion, "0.1.10")
    eq(#s.messages, 1)
    f.updateIcon.handlers.OnEnter(f.updateIcon)
    eq(s.env.GameTooltip.text, E.L.updateAvailable:format("0.1.10"))
    hear("?0.1.8")
    f.updateToggle.handlers.OnClick(f.updateToggle)
    s.tick()
    eq(#s.sent, 3)
    eq(f.updateIcon:IsVisible(), false)
    eq(s.env.GameTooltip:IsShown(), false)
    hear("7.0.0")
    eq(E.db.newerVersion, nil)
    E.Undo()
    eq(E.db.newerVersion, "0.1.10")
    eq(f.updateIcon:IsVisible(), true)
    hear("?0.1.7")
    hear("0.1.9")
    s.tick()
    eq(#s.sent, 3)
    s.combat = true
    s.now = s.now + 86400
    hear("?1.0.0")
    eq(#s.messages, 1)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(#s.messages, 2)
    local reload, _, panel = login("0.1.9", E.db, function(client) client.now = s.now end)
    eq(#reload.messages, 0)
    eq(panel.updateIcon:IsVisible(), true)
    local tomorrow = login("0.1.9", E.db, function(client) client.now = s.now+86400 end)
    eq(#tomorrow.messages, 1)
    local updated, _, clean = login("1.0.0", E.db)
    eq(#updated.messages, 0)
    eq(clean.updateIcon:IsShown(), false)
    eq(E.db.newerVersion, nil)

    for _, reason in ipairs({ "trial", "veteran", "chatLocked", "combat" }) do
        local restricted = login("1.0.0", { shareVersions = true }, function(client) client[reason] = true end)
        eq(#restricted.sent, 0)
    end
    for _, reason in ipairs({ "missing", "registration", "throw", "lockdown", "blocked" }) do
        local client, core = login("1.0.0", { shareVersions = true }, function(c)
            if reason == "missing" then c.env.C_ChatInfo = nil end
            if reason == "registration" then c.registration = 3 end
            if reason == "throw" then c.env.C_ChatInfo.SendAddonMessage = function() error("blocked") end end
            if reason == "lockdown" then c.sendResult = 11 end
        end)
        if reason == "blocked" then client.fire("ADDON_ACTION_BLOCKED", "EkoSystem", "C_ChatInfo.SendAddonMessage()") end
        client.party = true
        client.fire("GROUP_ROSTER_UPDATE")
        eq(#client.sent, (reason == "blocked" or reason == "lockdown") and 1 or 0)
        eq(core.mapButton:IsVisible(), true)
    end
end

local function checkPanelEdge(panel)
    local strips = 0
    for _, child in ipairs(panel.children) do
        local anchor, _, _, x, y = child:GetPoint()
        if child.kind == "Texture" and anchor == "TOPLEFT" and x == 0 and y == 0
            and child:GetHeight() <= 2 and child:GetWidth() > 100 then
            strips = strips+1
        end
    end
    eq(strips, 0)
end

local function exerciseFocus(forever)
    local s = newClient(forever, "enUS")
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
    g.SlashCmdList.EKOMERCHANT()
    local review = g.EkoMerchantReview
    checkPanelEdge(options)
    checkPanelEdge(cover)
    checkPanelEdge(review)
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

    local solo = newClient(forever, "enUS")
    local core, _, merchant = solo.load(false, "EkoBags")
    solo.fire("PLAYER_LOGIN")
    core.Edit(merchant, "account", "junk", true)
    core.Toggle()
    solo.env.SlashCmdList.EKOMERCHANT()
    local first, second = solo.env.EkoSystemOptions, solo.env.EkoMerchantReview
    local top = second:GetFrameLevel()
    for i = 1, 25 do
        solo.mouseDown(first.mapToggle)
        eq(first:GetFrameLevel(), top)
        solo.mouseDown(second)
        eq(second:GetFrameLevel(), top)
    end
    local missing = newClient(forever, "enUS")
    missing.env.GetMouseFoci = nil
    local base = missing.load(false, "EkoMerchant")
    missing.fire("PLAYER_LOGIN")
    base.Toggle()
    missing.env.ContainerFrameCombinedBags:Show()
    missing.tick()
    eq(missing.env.EkoSystemOptions:GetFrameStrata(), "DIALOG")
    eq(#missing.errors, 0)
end

local function exerciseAssignments(forever)
    local s = newClient(forever, "enUS")
    s.bagFilters()
    local g, host = s.env, s.env.ContainerFrameCombinedBags
    s.addBag(0, 3)
    s.addBag(1, 2)
    s.addBag(2, 2)
    s.addBag(3, 2)
    s.specialty[3] = true
    if not forever then s.addBag(5, 2) end
    s.bagNames[1], s.bagNames[2] = "Silk Pack", "Silk Pack"
    s.bagFlags[2] = { [2] = true, [32] = true, [1] = true, [256] = true }
    s.excluded[2] = true
    local E, B = s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    E.Edit(B, "account", "order", "2103")
    host:Show()
    s.tick()
    local view = B.View.panel
    eq(#view.labels, 0)
    E.Edit(B, "account", "mode", "separate")
    s.tick()
    local second, first = view.labels[1].assign, view.labels[2].assign
    eq(second:IsVisible(), true)
    eq(second.selected, true)
    eq(first.selected, false)
    for i = 3, #view.labels do eq(view.labels[i].assign, nil) end
    eq(view.labels[1].label:GetWidth() < view.labels[1]:GetWidth()-32, true)
    second.handlers.OnEnter(second)
    eq(g.GameTooltip.hint:find("Equipment", 1, true) ~= nil, true)
    eq(g.GameTooltip.hint:find("Quest Items", 1, true) ~= nil, true)
    eq(#s.assignments, 0)
    second.handlers.OnClick(second)
    local panel = g.EkoBagsAssignments
    eq(panel:IsVisible(), true)
    checkPanelEdge(panel)
    eq(g.GameTooltip:IsShown(), false)
    eq(panel.bag.label.text:find("Bag 2", 1, true) ~= nil, true)
    eq(#panel.rows, 6)
    local function toggle(i)
        local b = panel.rows[i].toggle
        b.handlers.OnClick(b)
    end
    eq(panel.rows[1].toggle.value, true)
    eq(panel.rows[5].toggle.value, true)
    toggle(2)
    eq(s.assignments[1][1], 2)
    eq(s.assignments[1][2], 4)
    eq(s.assignments[1][3], true)
    eq(s.lastFilter[3], true)
    eq(panel.rows[2].toggle.value, true)
    toggle(1)
    eq(s.bagFlags[2][2], false)
    eq(s.bagFlags[2][4], true)
    eq(s.bagFlags[2][32], true)
    eq(s.bagFlags[2][1], true)
    eq(s.bagFlags[2][256], true)
    eq(s.excluded[2], true)
    eq(#s.sold, 0)
    eq(s.sorts, 1)
    s.bagFlags[2] = {}
    s.fire("BAG_SLOT_FLAGS_UPDATED", 2)
    s.tick()
    eq(second.selected, false)
    eq(panel.rows[2].toggle.value, false)
    E.Edit(B, "character", "mode", "regular")
    toggle(1)
    second.handlers.OnClick(second)
    eq(panel:IsShown(), false)
    s.tick()
    eq(second:IsVisible(), false)
    eq(first:IsVisible(), false)
    eq(#s.assignments, 2)
    E.Edit(B, "character", "mode", nil)
    E.Edit(B, "account", "empty", "none")
    s.tick()
    eq(second:IsVisible(), true)
    second.handlers.OnClick(second)
    s.bagGUIDs[2] = "replacement"
    toggle(4)
    eq(panel:IsShown(), false)
    eq(#s.assignments, 2)
    s.fire("BAG_CONTAINER_UPDATE")
    s.tick()
    second.handlers.OnClick(second)
    eq(panel:IsVisible(), true)
    E.Edit(B, "account", "order", "1203")
    s.tick()
    eq(panel:IsShown(), false)
    second.handlers.OnClick(second)
    toggle(6)
    eq(s.assignments[3][1], 1)
    eq(s.assignments[3][2], 128)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(second:IsEnabled(), false)
    toggle(3)
    eq(panel:IsShown(), false)
    eq(#s.assignments, 3)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    s.tick()
    eq(second:IsEnabled(), true)
    second.handlers.OnClick(second)
    E.Edit(B, "account", "mode", "all")
    toggle(2)
    s.tick()
    eq(second:IsVisible(), false)
    eq(panel:IsShown(), false)
    eq(s.bagFlags[1][128], true)
    eq(#s.assignments, 3)
    E.Edit(B, "account", "mode", "separate")
    s.tick()
    second.handlers.OnClick(second)
    host:Hide()
    eq(panel:IsShown(), false)
    host:Show()
    s.tick()
    second.handlers.OnClick(second)
    eq(panel:IsShown(), true)
    B:Disable()
    eq(panel:IsShown(), false)
    toggle(4)
    eq(#s.assignments, 3)
    eq(#s.errors, 0)
end

local function exerciseAssignmentFailures(forever)
    local s = newClient(forever, "enUS")
    local g = s.env
    s.bagFilters()
    s.addBag(1, 2)
    local setter = g.C_Container.SetBagSlotFlag
    g.C_Container.SetBagSlotFlag = nil
    local E, B = s.load(false, "EkoMerchant")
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

exerciseAssignments(true)
exerciseAssignments(false)
exerciseAssignmentFailures(true)
exerciseAssignmentFailures(false)
exerciseFocus(true)
exerciseFocus(false)
exerciseUpdates(true)
exerciseUpdates(false)
exerciseAmmoBags(true)
exerciseAmmoBags(false)
exerciseBagMoney(true)
exerciseBagMoney(false)
exerciseSortOnOpen(true)
exerciseSortOnOpen(false)
exerciseKeyringSort(true)
exerciseKeyringSort(false)
exerciseKeyringMove(true)
exerciseKeyringMove(false)
exerciseKeyringReturn(true)
exerciseKeyringReturn(false)
exerciseKeyringBounds(true)
exerciseKeyringBounds(false)
exerciseKeyringIdentity(true)
exerciseKeyringIdentity(false)
exercisePacking(true)
exercisePacking(false)
for _, forever in ipairs({ true, false }) do
    exerciseDelayedPacking(forever)
    exercisePackingAvailability(forever)
    exercisePackingInterruptions(forever)
    exercisePickupGuard(forever)
end
exerciseSortResults(true)
exerciseSortResults(false)
exerciseBagRefresh(true)
exerciseBagRefresh(false)
exerciseBagClose(true)
exerciseBagClose(false)
exerciseCombatBags(true)
exerciseCombatBags(false)
exerciseCombatExtras(true)
exerciseCombatExtras(false)
exerciseCombatExtraGuards(true)
exerciseCombatExtraGuards(false)
exerciseBagPosition(true)
exerciseBagPosition(false)
exerciseSlotSize(true)
exerciseSlotSize(false)
exerciseBagFit(true)
exerciseBagFit(false)
exerciseFullRow(true)
exerciseFullRow(false)
local core = newClient(true, "enUS")
core.env.Minimap = nil
local E = core.load(true)
core.fire("PLAYER_LOGIN")
core.env.SlashCmdList.EKOSYSTEM()
eq(#E.modules, 0)
eq(core.env.EkoSystemOptions.empty:IsVisible(), true)
eq(core.env.EkoSystemOptions.mapToggle:IsEnabled(), false)
local full = newClient(true, "enUS")
local suite, bags = full.load()
full.fire("PLAYER_LOGIN")
local recovered = false
suite.Register({ name = "Fault", options = {}, Apply = function() error("simulated failure") end,
    Disable = function() recovered = true end })
eq(recovered, true)
eq(#full.errors, 1)
eq(bags.active, true)
full.env.ContainerFrameSettingsManager = nil
suite.Refresh()
eq(bags.active, false)
eq(bags:Hint(), bags.L.unsupported)
print(("Passed %d assertions across %d client and locale combinations plus isolation checks."):format(checks, runs))
