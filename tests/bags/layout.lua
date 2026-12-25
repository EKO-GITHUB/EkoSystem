local checkEmptySlots = dofile("tests/bags/empty_slots.lua")
local checkColumns = dofile("tests/bags/columns.lua")

-- Exercise actual button positioning, including hidden slots, locked extensions and the separate Retail host.
return function(newClient, eq, forever)
    local s = newClient()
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
    local core, bags = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    eq(#core.modules, 1)
    eq(bags.settings.combined, nil)
    eq(bags.active, true)
    eq(g.EkoUIDB.values.account.account.EkoBags.combined, false)
    eq(g.SlashCmdList.EKOMERCHANTS, nil)

    core.Toggle()
    local window = g.EkoSystemOptions
    eq(window.tabs.EkoMerchants.icon.gray, true)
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

    g.OpenAllBags()
    s.tick()
    eq(s.sorts, 0)
    eq(host.Bg:IsShown(), false)
    eq(host.PortraitButton:IsShown(), false)
    eq(s.titleProxy:IsShown(), false)
    local title = bags.View.panel.title
    eq(title.text, "EkoBags - |cffffffffIris|r")
    eq(title.wordWrap, false)
    eq(title:GetWidth(), host:GetWidth()-182)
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

    -- Exercise the same native buttons through regrouping, resizing and disable.
    local grid = { backpack = a, bag = b, reagents = reagents, view = view, title = title, box = box }
    checkEmptySlots(s, eq, core, bags, grid)
    checkColumns(s, eq, core, bags, grid)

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
