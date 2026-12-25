local fixture = dofile("tests/merchant/fixtures/known.lua")
local known = { "Already known", "UsageRequirement" }

return function(newClient, eq)
    local s = newClient()
    local g = s.env
    local host = fixture(s, eq)
    s.recipe(1, false)
    s.mounts[102], s.pets[103] = false, 0
    s.tips[31] = { known }
    local E, _, M = s.load(false, "EkoBags")
    s.fire("PLAYER_LOGIN")
    s.open()
    local f, K = M.Shop.view, M.Known
    local frames = #s.frames
    local function listening(wanted) eq(next(K.events) ~= nil, wanted) end
    local function happen(...)
        s.fire(...)
        s.tick()
    end
    listening(false)
    E.Edit(M, "account", "known", true)
    listening(true)
    eq(s.reads, 12)
    s.marked(f, 1, false, false)

    -- A burst of events costs one update on the next frame.
    s.recipe(1, true)
    s.fire("NEW_RECIPE_LEARNED", 5)
    s.fire("SPELLS_CHANGED")
    s.fire("SPELLS_CHANGED")
    eq(#s.timers, 1)
    s.marked(f, 1, false)
    s.tick()
    s.marked(f, 1, true, false)
    eq(s.reads, 24)
    s.fire("MERCHANT_UPDATE")
    s.marked(f, 1, true, false)
    eq(s.reads, 24)

    -- A press survives the update, since the offer itself did not change.
    local cell = s.cell(f, 2)
    local offer = cell.offer
    s.mouseDown(cell, "RightButton")
    s.mounts[102] = true
    happen("NEW_MOUNT_ADDED", 5102)
    s.marked(f, 2, true)
    eq(cell.offer, offer)
    cell.handlers.OnMouseUp(cell, "RightButton")
    cell.handlers.OnClick(cell, "RightButton")
    eq(#s.actionsTaken, 1)
    eq(s.actionsTaken[1].index, 2)
    for i, change in ipairs({
        { "NEW_PET_ADDED", function() s.pets[103] = 1 end },
        { "NEW_TOY_ADDED", function() s.toys[104] = true end },
        { "TOYS_UPDATED", function() s.toys[105] = true end },
        { "HEIRLOOMS_UPDATED", function() s.heirlooms[106] = true end },
        { "SPELLS_CHANGED", function() s.tips[7] = { known } end },
        { "TRANSMOG_COLLECTION_UPDATED", function() s.cosmetics["item:108"] = true end },
    }) do
        s.marked(f, 2+i, false)
        change[2]()
        happen(change[1])
        s.marked(f, 2+i, true)
    end
    -- Dropping a profession removes the mark.
    s.recipe(1, false)
    happen("SKILL_LINES_CHANGED")
    s.marked(f, 1, false)
    s.recipe(1, true)
    happen("SKILL_LINES_CHANGED")
    s.marked(f, 1, true)
    -- A grimoire is only known for the demon that is out.
    s.tips[7] = {}
    s.fire("UNIT_PET", "party1")
    eq(#s.timers, 0)
    happen("UNIT_PET", "player")
    s.marked(f, 7, false)
    s.tips[7] = { known }
    happen("UNIT_PET", "player")
    s.marked(f, 7, true)

    -- Late text belongs to one tooltip. Ignore updates for all others.
    local reads = s.reads
    s.tips[9] = { known }
    s.fire("TOOLTIP_DATA_UPDATE", 99999)
    eq(#s.timers, 0)
    s.fire("TOOLTIP_DATA_UPDATE", s.instances[9])
    s.fire("TOOLTIP_DATA_UPDATE", s.instances[9])
    eq(#s.timers, 1)
    s.tick()
    s.marked(f, 9, true)
    eq(s.reads, reads+1)
    -- Without an ID, only offers that are not known yet need another look.
    happen("TOOLTIP_DATA_UPDATE")
    eq(s.reads, reads+4)
    -- Without a complete tooltip there is no answer to remember. Any later
    -- update of a tooltip or of the shop asks again.
    for _, late in ipairs({ "TOOLTIP_DATA_UPDATE", "MERCHANT_UPDATE", "PLAYER_MONEY" }) do
        for _, absent in ipairs({ true, false }) do
            s.absent[10], s.tips[10] = absent, { { g.RETRIEVING_ITEM_INFO } }
            happen("NEW_RECIPE_LEARNED")
            s.marked(f, 10, false)
            s.absent[10], s.tips[10] = nil, { known }
            happen(late, late == "TOOLTIP_DATA_UPDATE" and 99999 or nil)
            s.marked(f, 10, true)
        end
    end
    -- A slot that already holds another item waits for the shop's own update.
    local link = s.stock[11].link
    s.stock[11].link, s.tips[11] = "item:999", { known }
    happen("NEW_RECIPE_LEARNED")
    s.marked(f, 11, false)
    s.stock[11].link = link
    s.fire("MERCHANT_UPDATE")
    s.marked(f, 11, true)
    -- So does a slot past the end of a shorter list, whose tooltip call fails.
    local last = s.stock[12]
    local count = g.GetMerchantNumItems
    g.GetMerchantNumItems = function() return 11 end
    s.tips[12] = { known }
    happen("NEW_RECIPE_LEARNED")
    s.marked(f, 12, false)
    eq(last, s.stock[12])
    g.GetMerchantNumItems = count
    s.fire("MERCHANT_UPDATE")
    s.marked(f, 12, true)
    -- Offers outside the view wait until they appear.
    eq(s.instances[31], nil)
    f.scroll:SetValue(f.scroll.max)
    s.marked(f, 31, true)
    eq(s.instances[14], nil)
    f.scroll:SetValue(0)

    -- Both scopes apply at once. Reset and Undo work with the shop open.
    E.Edit(M, "character", "known", false)
    listening(false)
    s.marked(f, 1, false, true)
    s.marked(f, 2, false, false)
    reads = s.reads
    s.fire("NEW_RECIPE_LEARNED")
    s.fire("MERCHANT_UPDATE")
    eq(#s.timers, 0)
    eq(s.reads, reads)
    E.Edit(M, "character", "known", nil)
    listening(true)
    s.marked(f, 1, true, false)
    E.Undo()
    listening(false)
    s.marked(f, 1, false, true)
    E.Edit(M, "character", "known", nil)
    s.marked(f, 1, true, false)

    -- Leaving the list releases every listener and a waiting update.
    local function idle(leave, back)
        listening(true)
        s.fire("NEW_RECIPE_LEARNED")
        leave()
        listening(false)
        eq(f:IsVisible(), false)
        reads = s.reads
        s.tick()
        s.fire("NEW_MOUNT_ADDED", 1)
        s.fire("TOOLTIP_DATA_UPDATE")
        eq(#s.timers, 0)
        eq(s.reads, reads)
        back()
        eq(f:IsVisible(), true)
        listening(true)
        s.marked(f, 1, true)
    end
    idle(function() s.combat = true s.fire("PLAYER_REGEN_DISABLED") end,
        function() s.combat = false s.fire("PLAYER_REGEN_ENABLED") end)
    idle(function() host.selectedTab = 2 g.MerchantFrame_UpdateBuybackInfo() end,
        function() host.selectedTab = 1 g.MerchantFrame_UpdateMerchantInfo() end)
    idle(function() M:Disable() end, E.Refresh)
    idle(function() host:Hide() s.merchant = false s.fire("MERCHANT_CLOSED") end, s.open)
    -- A new visit starts without the old answers.
    host:Hide()
    s.fire("MERCHANT_CLOSED")
    s.mounts[102] = false
    s.open()
    s.marked(f, 2, false)
    eq(#s.frames, frames)
    eq(#s.actionsTaken, 1)
    eq(#s.errors, 0)
    eq(#E.Diagnostics.List(), 0)
end
