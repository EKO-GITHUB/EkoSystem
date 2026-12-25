local fixture = dofile("tests/merchant/fixtures/known.lua")
local known = { "Already known", "UsageRequirement" }
local learn = { "Use: Teaches you how to summon this mount.", "ItemSpellTriggerLearn" }

return function(newClient, eq)
    local s = newClient()
    local g = s.env
    fixture(s, eq)
    local expected = {}
    local function mark(...) for _, i in ipairs({ ... }) do expected[i] = true end end
    -- Each collection, once with and once without the item.
    s.heirlooms[101], s.heirlooms[102] = true, false
    s.mounts[103], s.mounts[104] = true, false
    s.toys[105], s.toys[106] = true, false
    s.pets[107], s.pets[108] = 1, 0
    mark(1, 3, 5, 7)
    -- A recipe holds the tooltip of its product, which can be known by itself
    -- and can teach something as well.
    local toy = { { "Toy" }, { "Use: Drive the car.", "ItemSpellTriggerOnUse" }, known }
    s.recipe(9, true, { "Feet" })
    s.recipe(10, false, { "Feet" })
    s.recipe(11, false, learn, known)
    s.recipe(12, true, learn, known)
    s.recipe(13, false, known, learn)
    s.recipe(14, false, unpack(toy))
    s.recipe(15, true, unpack(toy))
    mark(9, 12, 15)
    -- Without a teaching line below the product, only a line above it counts.
    s.tips[16] = { { false, "NestedBlock" }, { "\nChopper" }, known }
    s.tips[17] = { known, { false, "NestedBlock" }, { "\nChopper", "ItemName" } }
    s.tips[18] = { learn, { "\nChopper", "ItemName" }, learn, known }
    mark(17)
    -- The label can carry colors, stand above other requirements and use the
    -- capitals of the second string. Part of a sentence is not enough.
    s.tips[19] = { learn, { "|cffff2020Already known|r" }, { "Requires Riding (75)" }, { "Requires Exalted" },
        { "Requires Level 40" }, { "Requires Night Elf" }, { false, "SellPrice" } }
    s.tips[20] = { { "Use: Collect these.", "LearnTransmogSet" }, { "|cnRED_FONT_COLOR:Already Known|r" } }
    s.tips[21] = { { "Already known to many" }, { "Used" }, { false, 0, "Already known" }, { false } }
    s.stock[22].name = "Already known"
    mark(19, 20)
    -- Pet data without a species says nothing. Go on with the toys and the text.
    s.pets[123], s.toys[123], s.pets[124], s.tips[24], s.pets[125] = "none", true, "none", { known }, "none"
    mark(23, 24)
    -- A mount without a journal entry for this item leaves it to the text. The
    -- same name never does.
    s.tips[26], s.stock[27].name = { learn, known }, s.stock[3].name
    mark(26)
    -- Purely cosmetic gear counts once collected. Other gear never does.
    s.cosmetics["item:128"], s.cosmetics["item:129"] = true, false
    mark(28)
    eq(g.C_TransmogCollection.PlayerHasTransmogByItemInfo("item:130"), true)
    -- Spell and currency offers have no item ID.
    s.stock[31].id, s.stock[31].link, s.stock[31].spellID, s.spells[900] = nil, nil, 900, true
    s.stock[32].id, s.stock[32].link, s.stock[32].spellID, s.tips[32] = nil, nil, 901, { known }
    s.stock[33] = { name = "Marks", texture = 1, price = 0, numAvailable = -1, stackCount = 1, isUsable = true,
        isPurchasable = true, isQuestStartItem = false, hasExtendedCost = false, currencyID = 91 }
    s.tips[33] = { known }
    mark(31, 32)
    s.stock[5].numAvailable = 0
    s.stock[3].link, s.stock[4].link = "|cff0070dd|Hitem:103|h", "|cnIQ4:|Hitem:104|h"

    local E, _, M = s.load(false, "EkoBags")
    s.fire("PLAYER_LOGIN")
    s.open()
    local f = M.Shop.view
    local frames = #s.frames
    local function each(check)
        for offset = 0, f.scroll.max do
            f.scroll:SetValue(offset)
            eq(f:IsVisible(), true)
            for _, cell in ipairs(f.cells) do if cell:IsVisible() then check(cell, cell:GetID()) end end
        end
        f.scroll:SetValue(0)
    end
    -- Off by default. Known heirlooms keep the look from Blizzard's pages.
    local before = {}
    eq(M.settings.known, false)
    each(function(cell, i)
        s.marked(f, i, false)
        before[i] = { cell.warn:IsVisible(), cell.icon.gray, cell.stock:GetText(), cell.label:GetText() }
    end)
    eq(#before, 33)
    eq(before[1][1], true)
    eq(before[1][2], true)
    eq(before[2][1], false)
    eq(before[5][1], true)
    eq(before[5][3], M.L.soldOut)
    eq(before[9][1], true)
    eq(before[10][1], false)
    eq(before[3][4], "|cff0070ddBlade 3|r")
    eq(before[4][4], "|cnIQ4:Blade 4|r")
    eq(s.reads, 0)
    eq(next(M.Known.events), nil)

    E.Edit(M, "account", "known", true)
    each(function(cell, i)
        s.marked(f, i, expected[i] or false, not expected[i] and before[i][1])
        -- Only the color, the check, the warning and a marked name change.
        eq(cell.icon.gray, before[i][2])
        eq(cell.stock:GetText(), before[i][3])
        eq(cell.label:GetText(), expected[i] and s.stock[i].name or before[i][4])
        eq(cell.offer.known, nil)
    end)
    eq(s.reads > 0, true)
    -- Later passes come from memory.
    local reads = s.reads
    each(function(_, i) s.marked(f, i, expected[i] or false) end)
    s.fire("PLAYER_MONEY")
    s.fire("MERCHANT_UPDATE")
    eq(s.reads, reads)
    -- Hover and press keep their own colors above the green one.
    local cell, W = s.cell(f, 3), E.Widgets
    s.hover(cell)
    eq(cell.bg.color[1], W.theme.hover.background[1])
    s.mouseDown(cell, "LeftButton")
    eq(cell.bg.color[1], W.theme.pressed.background[1])
    cell.handlers.OnMouseUp(cell, "LeftButton")
    cell.handlers.OnLeave(cell)
    s.mouseFocus = nil
    s.marked(f, 3, true)
    -- A reused cell never keeps the mark of its previous offer.
    f.search:SetText("Blade 4")
    s.marked(f, 4, false)
    f.search:SetText("Blade 5")
    s.marked(f, 5, true)
    f.search:SetText("Blade 6")
    s.marked(f, 6, false)
    f.search:SetText("")
    -- The mark never blocks a purchase, a pickup or a link.
    s.use(s.cell(f, 7))
    s.use(s.cell(f, 9))
    s.use(s.cell(f, 3), "LeftButton")
    g.ClearCursor()
    eq(#s.actionsTaken, 3)
    eq(s.actionsTaken[1].index, 7)
    eq(s.actionsTaken[2].index, 9)
    eq(s.actionsTaken[3].index, 3)
    -- A name turns white with its mark and gets its color back without it.
    s.mounts[104] = true
    s.fire("NEW_MOUNT_ADDED", 5104)
    s.tick()
    eq(s.marked(f, 4, true).label:GetText(), "Blade 4")
    E.Edit(M, "account", "known", false)
    eq(s.marked(f, 3, false).label:GetText(), before[3][4])
    eq(s.marked(f, 4, false).label:GetText(), before[4][4])
    E.Edit(M, "account", "known", true)
    s.marked(f, 4, true)
    -- Buyback shows Blizzard's own rows.
    g.MerchantFrame.selectedTab = 2
    g.MerchantFrame_UpdateBuybackInfo()
    eq(f:IsVisible(), false)
    eq(next(M.Known.events), nil)
    eq(#s.frames, frames)
    eq(#s.errors, 0)
    eq(#E.Diagnostics.List(), 0)
end
