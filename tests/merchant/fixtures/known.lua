local stock = dofile("tests/merchant/fixtures/stock.lua")

-- Add collections and tooltip text to the stock fixture. Tables use item IDs,
-- except for tips, absent and instances, which use the slot. Slot 1 holds item 101.
return function(s, eq)
    local g = s.env
    local host = stock(s, eq)
    local kinds = { SellPrice = 11, NestedBlock = 19, ItemBinding = 20, ItemName = 22, ItemSpellTriggerLearn = 38,
        LearnTransmogSet = 39, UsageRequirement = 43, ItemSpellTriggerOnUse = 44 }
    g.Enum.TooltipDataLineType = kinds
    g.ITEM_SPELL_KNOWN, g.ERR_COSMETIC_KNOWN = "Already known", "Already Known"
    g.RETRIEVING_ITEM_INFO = "Retrieving item information"
    s.heirlooms, s.mounts, s.toys, s.pets, s.spells, s.cosmetics = {}, {}, {}, {}, {}, {}
    s.tips, s.absent, s.instances, s.reads = {}, {}, {}, 0
    g.C_Heirloom = { IsItemHeirloom = function(id) return s.heirlooms[id] ~= nil end,
        PlayerHasHeirloom = function(id) return s.heirlooms[id] or false end }
    g.C_MountJournal = {
        GetMountFromItem = function(id) return s.mounts[id] ~= nil and id+5000 or nil end,
        GetMountInfoByID = function(id)
            return "Mount", 1, 2, false, true, 3, false, false, nil, false, s.mounts[id-5000], id, false
        end,
    }
    g.PlayerHasToy = function(id) return s.toys[id] or false end
    g.C_PetJournal = {
        GetPetInfoByItemID = function(id)
            local count = s.pets[id]
            if count then return "Pet", 1, 2, 3, "", "", false, true, true, false, true, 4, count ~= "none" and id+7000 or nil end
        end,
        GetNumCollectedInfo = function(id) return s.pets[assert(id)-7000], 3 end,
    }
    g.C_SpellBook = { IsSpellKnown = function(id) return s.spells[id] or false end }
    g.C_Item.IsCosmeticItem = function(link) return s.cosmetics[link] ~= nil end
    -- Any gear can have a collected appearance.
    g.C_TransmogCollection = { PlayerHasTransmogByItemInfo = function(link) return s.cosmetics[link] ~= false end }
    g.C_TooltipInfo = { GetMerchantItem = function(index)
        local item = assert(s.stock[index], "invalid slot")
        s.reads = s.reads+1
        s.instances[index] = s.reads
        if s.absent[index] then return end
        local lines = { { type = kinds.ItemName, leftText = item.name } }
        for _, line in ipairs(s.tips[index] or {}) do
            lines[#lines+1] = { leftText = line[1] or nil, rightText = line[3], type = kinds[line[2]] or 0 }
        end
        return { type = 0, id = item.id, dataInstanceID = s.reads, lines = lines }
    end }
    -- The order of a recipe tooltip on Retail: its name, the whole product,
    -- its own teaching line, the reagents and its own requirements. The client
    -- reports a known recipe as unusable.
    function s.recipe(index, known, ...)
        local tip = { { "Binds when picked up", "ItemBinding" }, { false, "NestedBlock" }, { "\nProduct", "ItemName" }, ... }
        for _, line in ipairs({ { "Use: Teaches you how to make it.", "ItemSpellTriggerLearn" }, { "Leather (4)" },
            { "Requires Leatherworking (75)", "UsageRequirement" } }) do tip[#tip+1] = line end
        if known then tip[#tip+1] = { "Already known", "UsageRequirement" } end
        tip[#tip+1] = { false, "SellPrice" }
        s.stock[index].isUsable, s.tips[index] = not known, tip
    end
    function s.cell(view, index)
        for _, cell in ipairs(view.cells) do
            if cell:IsVisible() and cell:GetID() == index then return cell end
        end
        error("No visible cell for slot " .. index)
    end
    -- Check the color, the check mark and the warning of one visible cell.
    function s.marked(view, index, known, warn)
        local W, cell = g.EkoSystem.Widgets, s.cell(view, index)
        local color = known and W.theme.known.background or W.theme.secondary.background
        for i = 1, 4 do eq(cell.bg.color[i], color[i]) end
        eq(cell.variant, known and "known" or "secondary")
        eq(cell.check:IsVisible(), known)
        if warn ~= nil then eq(cell.warn:IsVisible(), warn) end
        return cell
    end
    return host
end
