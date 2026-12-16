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
    eq(s.combined, nil)
    eq(s.sorts, 0)
    eq(M.Merchant.active, false)
    eq(g.EkoBagsDB, nil)
    g.SlashCmdList.EKOSYSTEM("status")
    eq(#s.messages, 3)
    eq(s.messages[1]:find("EkoSystem " .. g.C_AddOns.GetAddOnMetadata("EkoSystem", "Version"), 1, true) ~= nil, true)
    eq(s.messages[2]:find("EkoBags " .. g.C_AddOns.GetAddOnMetadata("EkoBags", "Version"), 1, true) ~= nil, true)
    assert(s.messages[1]:find(forever and "16001" or "120107"))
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
    map.handlers.OnEnter(map)
    eq(g.GameTooltip.text, E.L.title)
    eq(g.GameTooltip.hint, E.L.mapHint)
    map.handlers.OnDragStart(map)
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
    eq(window.search.icon.texture, E.Widgets.sheet)
    for _, tab in pairs(window.tabs) do
        eq(tab.icon.texture, E.Widgets.sheet)
        eq(-tab.point[3]+tab:GetHeight() <= window:GetHeight()-16, true)
    end
    eq(window.tabs.EkoPlates.icon.gray, true)
    eq(window.tabs.EkoPlates:IsEnabled(), false)
    eq(window.mapIcon.texture, E.Widgets.sheet)
    eq(window.general:IsVisible(), true)
    eq(window.mapToggle.label.shadow, 0)
    eq(window.mapToggle.label.fontSize, 15)
    eq(#window.fonts, 4)
    eq(window.fontMenu:IsVisible(), false)
    window.face.handlers.OnClick(window.face)
    eq(window.fontMenu:IsVisible(), true)
    eq(window.fontPager:IsVisible(), false)
    local candidate
    for _, button in ipairs(window.fontChoices) do
        if button.item and button.item.path == "AddOns/Aurora.ttf" then candidate = button end
        if button.item and button.item.path == "broken.ttf" then eq(button:IsEnabled(), false) end
    end
    eq(candidate.label.fontPath, "AddOns/Aurora.ttf")
    candidate.handlers.OnClick(candidate)
    eq(window.face.label.fontPath, candidate.item.path)
    eq(window.fontMenu:IsVisible(), false)
    eq(window.dismissFonts:IsVisible(), false)
    eq(g.EkoUIDB.typeface, nil)
    eq(window.sample.text:find(E.L.sample, 1, true), 1)
    window.fontCancel.handlers.OnClick(window.fontCancel)
    local originalFonts = window.fonts
    window.fonts = {}
    for i = 1, 21 do window.fonts[i] = { path = "font" .. i, name = "face" .. i } end
    window.face.handlers.OnClick(window.face)
    eq(window.fontPager:IsVisible(), true)
    eq(-window.fontMenu.point[3]+window.fontMenu:GetHeight() <= window:GetHeight(), true)
    window.fontMenu.handlers.OnMouseWheel(window.fontMenu, -1)
    eq(window.fontChoices[1].label.fontPath, "font9")
    window.fontNext.handlers.OnClick(window.fontNext)
    eq(window.fontChoices[1].label.fontPath, "font17")
    eq(window.fontChoices[6]:IsVisible(), false)
    eq(window.fontNext:IsEnabled(), false)
    window.dismissFonts.handlers.OnMouseDown(window.dismissFonts)
    eq(window.fontMenu:IsVisible(), false)
    window.fonts = originalFonts
    window.face.handlers.OnClick(window.face)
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
    E.Undo()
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
    g.SlashCmdList.EKOSYSTEM("font reset")
    eq(g.EkoUIDB.fontSize, nil)
    eq(window.mapToggle.label.fontSize, 15)
    window.mapToggle.handlers.OnClick(window.mapToggle)
    eq(map:IsShown(), false)
    g.SlashCmdList.EKOSYSTEM()
    g.SlashCmdList.EKOSYSTEM()
    window.mapToggle.handlers.OnClick(window.mapToggle)
    eq(map:IsShown(), true)
    window.search:SetText(B.L.reverse)
    eq(window.matches:IsVisible(), true)
    eq(window.results[1].result.key, "reverse")
    window.results[1].handlers.OnClick(window.results[1])
    eq(window.content:IsVisible(), true)
    eq(window.roles:IsVisible(), false)
    eq(window.rows.EkoBags[4].focus:IsVisible(), true)
    window.search:SetText("EkoMerchant " .. M.L.limit)
    eq(window.results[1].result.key, "limit")
    window.search:SetText("a_nonexistent_string[")
    eq(window.resultTitle.text, E.L.noResults)
    window.search.handlers.OnEscapePressed(window.search)
    window.search:SetText("EkoBags " .. B.L.organization)
    eq(window.results[1].result.module, B)
    window.search:SetText(B.L.upgradeOffer)
    eq(window.results[1].result.key, "hideUpgrade")
    window.search:SetText("")
    local rows = window.rows.EkoBags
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
    eq(rows[3].section.label.text, B.L.organization)
    rows[3].handlers.OnEnter(rows[3])
    eq(window.hint.text, B.L.orderHint)
    eq(g.GameTooltip:IsShown(), false)
    rows[3].handlers.OnLeave(rows[3])
    s.click(M.name)
    eq(rows[1].section:IsVisible(), false)
    eq(window.rows.EkoMerchant[2].section.label.text, M.L.selling)
    s.click(B.name)
    local row = window.rows.EkoBags[1]
    eq(row.path:IsShown(), false)
    eq(row.reset:IsShown(), false)
    E.Edit(B, "account", "combined", true)
    eq(row.path.text, E.L.default .. "  →  " .. E.L.account)
    eq(row.reset:IsVisible(), true)
    s.click(E.L.character)
    eq(row.value, true)
    eq(row.path:IsVisible(), false)
    eq(row.reset:IsVisible(), false)
    row.toggle.handlers.OnClick(row.toggle)
    eq(row.value, false)
    eq(row.mark:IsShown(), true)
    eq(row.path.text, E.L.account .. "  →  " .. E.L.character)
    s.click(E.L.account)
    eq(row.value, true)
    eq(row.path.text:find(E.L.character, 1, true) ~= nil, true)
    eq(B.settings.combined, false)
    s.click(E.L.character)
    row.reset.handlers.OnClick(row.reset)
    eq(row.value, true)
    eq(row.reset:IsVisible(), false)
    E.Undo()
    eq(row.value, false)
    eq(row.reset:IsVisible(), true)
    row.reset.handlers.OnClick(row.reset)
    s.click(E.L.account)
    row.reset.handlers.OnClick(row.reset)
    eq(row.mark:IsVisible(), false)
    local toggle = row.toggle
    toggle.handlers.OnClick(toggle)
    eq(s.combined, true)
    eq(s.sorts, 0)
    s.click(E.L.undo)
    eq(s.combined, false)
    E.Edit(B, "account", "combined", true)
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
    eq(s.button(B.L.sortNow).parent.icon.texture, B.icon)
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
    s.click(B.L.sortNow)
    eq(s.sorts, 2)
    s.loaded.Bagnon, s.loaded.Scrap = true, true
    assert(B:Hint():find("Bagnon") and M:Hint():find("Scrap"))
    E.Edit(B, "account", "combined", false)
    eq(s.combined, false)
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
    E.Edit(B, "account", "combined", true)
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
    E.Edit(B, "account", "combined", false)
    eq(#s.errors, 0)

    local disabled = newClient(forever, locale)
    disabled.env.EkoUIDB, disabled.env.EkoBagsDB = g.EkoUIDB, g.EkoBagsDB
    local base = disabled.load(true)
    disabled.fire("PLAYER_LOGIN")
    eq(#base.modules, 0)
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
    eq(loaded.active, false)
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
    local reagents
    if not forever then reagents = s.addBag(5, 2) end
    s.item(1, 100, 1, 20)
    s.contents[1][2] = { itemID = 200 }
    if reagents then s.contents[5][1] = { itemID = 300 } end
    g.EkoUIDB = { values = {
        account = { account = { EkoBags = { combined = true, sort = false, hideUpgrade = true } } },
        class = { PRIEST = { EkoBags = { combined = false, sort = true } } },
        slot = { ["Player-1/group/1"] = { EkoBags = { combined = false } } },
    } }
    local core, bags = s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    eq(#core.modules, 1)
    eq(bags.settings.combined, true)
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
    local order = window.rows.EkoBags[3].controls
    order[2].handlers.OnClick(order[2])
    order[1].handlers.OnClick(order[1])
    eq(bags.settings.order:sub(1, 2), "10")
    s.click(bags.L.reverse)
    host:Show()
    s.tick()
    eq(s.sorts, 0)
    eq(host.Bg:IsShown(), false)
    eq(host.AddSlotsButton:IsShown(), false)
    eq(a[4]:IsShown(), false)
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
        eq(view.labels[1].text, bags.L.reagents)
        eq(reagents[1].point[5] < a[1].point[5], true)
    end
    s.click(bags.L.summary)
    s.tick()
    eq(view.summary.text, bags.L.openSlots:format(forever and 3 or 4))
    eq(a[2]:IsShown(), false)
    eq(a[1]:IsShown(), true)
    eq(b[2]:IsShown(), true)
    eq(view.count:IsShown(), false)
    s.cursor = "item"
    s.fire("CURSOR_CHANGED")
    s.tick()
    eq(a[2]:IsShown(), true)
    eq(view.summary:IsShown(), false)
    s.cursor = nil
    s.fire("CURSOR_CHANGED")
    s.tick()
    s.click(bags.L.nothing)
    s.tick()
    eq(a[2]:IsShown(), false)
    eq(view.summary:IsShown(), false)
    s.item(2, 401, 1, 15)
    s.fire("BAG_UPDATE_DELAYED")
    s.tick()
    eq(a[2]:IsShown(), true)
    core.Edit(bags, "account", "hideUpgrade", false)
    s.tick()
    eq(host.AddSlotsButton:IsShown(), true)
    eq(a[4]:IsShown(), true)
    core.Edit(bags, "account", "combined", false)
    eq(host.Bg:IsShown(), true)
    eq(a[3]:IsShown(), true)
    eq(a[3].point[1], "BOTTOMRIGHT")
    eq(g.BagItemAutoSortButton:GetAlpha(), 1)
    if reagents then eq(g.ContainerFrame6:IsMouseEnabled(), true) end
    window.close.handlers.OnClick(window.close)
    eq(window:IsVisible(), false)
    eq(#s.errors, 0)
end

local function exerciseKeys(forever, locale)
    local s = newClient(forever, locale)
    local g, ring = s.env, s.keyring()
    local host = g.ContainerFrameCombinedBags
    s.addBag(0, 3)
    if not forever then s.addBag(5, 2) end
    local keys = s.addBag(-1, 4)
    s.contents[-1][2] = { itemID = 200 }
    s.sizes[-1] = 32 -- Only the live buttons should be used.
    local core, bags = s.load()
    s.fire("PLAYER_LOGIN")
    core.Edit(bags, "account", "combined", true)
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
    eq(view.labels[1].text, bags.L.keyring)
    eq(view.count.text, bags.L.free:format(forever and 3 or 5, forever and 3 or 5))
    eq(keys[2].point[2], host)
    eq(keys[2]:GetBagID(), -1)
    eq(ring.Bg:IsShown(), false)
    eq(ring:IsMouseEnabled(), false)
    core.Edit(bags, "account", "mode", "regular")
    s.tick()
    eq(view.labels[forever and 1 or 2].text, bags.L.keyring)
    core.Edit(bags, "account", "empty", "summary")
    s.tick()
    eq(keys[1]:IsShown(), false)
    eq(keys[2]:IsShown(), true)
    eq(view.summary.text, bags.L.openSlots:format(forever and 3 or 5))
    host:Hide()
    s.tick()
    eq(ring:IsShown(), false)
    eq(s.sorts, 1)
    ring:Show()
    s.tick()
    s.tick()
    eq(host:IsShown(), true)
    eq(s.sorts, 2)
    eq(view.labels[1].text, bags.L.keyring)
    ring:Hide()
    s.tick()
    s.tick()
    eq(host:IsShown(), false)
    host:Show()
    s.tick()
    core.Edit(bags, "account", "combined", false)
    eq(ring.Bg:IsShown(), true)
    eq(ring:IsMouseEnabled(), true)
    eq(keys[1]:IsShown(), true)
    eq(keys[2].point[1], "BOTTOMRIGHT")
    eq(#s.errors, 0)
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
    eq(button.label.text, merchant.L.quickSell:format(1, "20"))
    core.Edit(merchant, "character", "gear", true)
    eq(button.label.text, merchant.L.quickSell:format(2, "40"))
    s.slots[1].stackCount = 3
    button.handlers.OnClick(button)
    eq(#s.sold, 2)
    s.fire("MERCHANT_CLOSED")
    s.fire("MERCHANT_SHOW")
    s.combat = true
    button.handlers.OnClick(button)
    eq(#s.sold, 2)
    s.combat = false
    button.handlers.OnClick(button)
    eq(#s.sold, 4)
    eq(s.sold[3], 10)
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
    end
end

for _, forever in ipairs({ true, false }) do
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
eq(bags.settings.combined, false)
full.env.ContainerFrameSettingsManager = nil
suite.Edit(bags, "account", "combined", true)
eq(bags:Hint(), bags.L.unsupported)
print(("Passed %d assertions across %d client and locale combinations plus isolation checks."):format(checks, runs))
