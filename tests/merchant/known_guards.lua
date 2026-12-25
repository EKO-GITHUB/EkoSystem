local fixture = dofile("tests/merchant/fixtures/known.lua")
local known = { "Already known", "UsageRequirement" }

return function(newClient, eq)
    local s = newClient()
    local g = s.env
    fixture(s, eq)
    s.mounts[101], s.toys[102], s.pets[103], s.heirlooms[104] = true, true, 2, true
    s.stock[5].id, s.stock[5].link, s.stock[5].spellID, s.spells[900] = nil, nil, 900, true
    s.recipe(6, true)
    s.tips[7], s.cosmetics["item:108"] = { known }, true
    local E, _, M = s.load(false, "EkoBags")
    s.fire("PLAYER_LOGIN")
    E.Edit(M, "account", "known", true)
    s.open()
    local f = M.Shop.view
    -- The list stays up and offers stay for sale whatever a lookup does. Name
    -- the slots that lose their mark.
    local function expect(...)
        local lost = {}
        for _, i in ipairs({ ... }) do lost[i] = true end
        s.fire("NEW_RECIPE_LEARNED")
        s.tick()
        s.fire("MERCHANT_UPDATE")
        eq(f:IsVisible(), true)
        eq(g.MerchantItem1:IsVisible(), false)
        for i = 1, 8 do s.marked(f, i, not lost[i]) end
        s.marked(f, 9, false)
        local count = #s.actionsTaken
        s.use(s.cell(f, 1))
        eq(#s.actionsTaken, count+1)
    end
    expect()

    -- A missing, failing or hidden lookup costs only its own marks.
    local function secret() return "secret", "secret", "secret", "secret", "secret", "secret" end
    g.issecretvalue = function(value) return value == "secret" end
    g.issecrettable = function(value) return value.restricted end
    local function without(owner, key, ...)
        local original = owner[key]
        for _, value in ipairs({ false, function() error("unavailable") end, secret }) do
            owner[key] = value or nil
            expect(...)
        end
        owner[key] = original
        expect()
    end
    without(g.C_MountJournal, "GetMountFromItem", 1)
    without(g, "PlayerHasToy", 2)
    without(g.C_PetJournal, "GetPetInfoByItemID", 3)
    without(g.C_PetJournal, "GetNumCollectedInfo", 3)
    without(g.C_SpellBook, "IsSpellKnown", 5)
    without(g.C_TooltipInfo, "GetMerchantItem", 6, 7)
    without(g.C_Item, "IsCosmeticItem", 8)
    without(g.C_TransmogCollection, "PlayerHasTransmogByItemInfo", 8)
    for name, slot in pairs({ C_MountJournal = 1, C_PetJournal = 3, C_SpellBook = 5, C_TransmogCollection = 8 }) do
        local original = g[name]
        g[name] = nil
        expect(slot)
        g[name] = original
    end
    -- One of the two labels is enough. The second one can be missing.
    g.ERR_COSMETIC_KNOWN = nil
    expect()
    g.ITEM_SPELL_KNOWN = nil
    expect(6, 7)
    g.ERR_COSMETIC_KNOWN = "Already Known"
    expect()
    g.ITEM_SPELL_KNOWN = "Already known"
    g.RETRIEVING_ITEM_INFO = nil
    expect()
    local enum = g.Enum
    g.Enum = setmetatable({ TooltipDataLineType = false }, { __index = enum })
    expect(6, 7)
    g.Enum = enum

    -- One hidden part of a tooltip leaves no answer, without an error. The next
    -- repaint asks again.
    local original = g.C_TooltipInfo.GetMerchantItem
    for _, change in ipairs({
        function(data) data.restricted = true end,
        function(data) data.dataInstanceID = "secret" end,
        function(data) data.lines = "secret" end,
        function(data) data.lines.restricted = true end,
        function(data) data.lines[2].restricted = true end,
        function(data) data.lines[2].type = "secret" end,
        function(data) data.lines[2].leftText = "secret" end,
        function(data) data.lines = nil end,
        function(data) data.lines = {} end,
    }) do
        g.C_TooltipInfo.GetMerchantItem = function(index)
            local data = original(index)
            if index == 6 or index == 7 then change(data) end
            return data
        end
        expect(6, 7)
        g.C_TooltipInfo.GetMerchantItem = original
        s.fire("PLAYER_MONEY")
        s.marked(f, 6, true)
        s.marked(f, 7, true)
    end
    s.fire("TOOLTIP_DATA_UPDATE", "secret")
    s.fire("UNIT_PET", "secret")
    eq(#s.timers, 0)
    eq(#s.errors, 0)
    eq(#E.Diagnostics.List(), 0)

    -- If the update itself fails, drop the marks and keep the shop.
    f.Mark = function() error("broken") end
    s.fire("NEW_RECIPE_LEARNED")
    s.tick()
    f.Mark = nil
    eq(#E.Diagnostics.List(), 1)
    eq(next(M.Known.events), nil)
    s.fire("MERCHANT_UPDATE")
    eq(f:IsVisible(), true)
    for i = 1, 8 do s.marked(f, i, false) end
    eq(M.failed, nil)
    local count = #s.actionsTaken
    s.use(s.cell(f, 1))
    eq(#s.actionsTaken, count+1)
end
