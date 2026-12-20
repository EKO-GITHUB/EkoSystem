local setup = dofile("tests/maps/map.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local map = setup(s)
    local g, E, M = s.env, s.load(true), s.loadAddon("EkoMaps")
    local carried, bank, completed, title, reads = 0, 0, false, nil, 0
    local hidden = {}
    local item, quest = 209848, 78146
    g.issecretvalue = function(value) return value == hidden end
    g.C_QuestLog = { IsQuestFlaggedCompleted = function(id)
        if id == quest then return completed end
        return false
    end }
    g.C_Item.GetItemCount = function(id, includeBank, uses, reagentBank, accountBank)
        assert(includeBank and not uses and not reagentBank and not accountBank)
        reads = reads+1
        if id ~= item then return 0 end
        if bank == hidden then return hidden end
        return carried+bank
    end
    g.C_Item.GetItemInfo = function() return title end
    map.id, map.x, map.y = 1437, 0.33574, 0.47967
    s.fire("PLAYER_LOGIN")
    map:Show()
    eq(M.world, false)
    E.Edit(M, "account", "hideCollected", true)
    eq(M.world, false)
    eq(reads, 0)
    if not forever then
        E.Edit(M, "account", "book", true)
        eq(M.travel, nil)
        eq(M.events.events.BAG_UPDATE_DELAYED, nil)
        return
    end
    E.Undo()
    E.Widgets.ApplyFont(nil, 20)
    g.SlashCmdList.EKOMAPS("")
    local settings = g.EkoSystemOptions
    settings.search:SetText(M.L.hideCollected)
    eq(settings.results[1].result.key, "hideCollected")
    s.clickButton(settings.results[1])
    local rows = settings.rows[M.subpage]
    local row = rows[6]
    eq(row.toggle:IsEnabled(), false)
    eq(row.value, true)
    eq(row.title:GetUnboundedStringWidth() <= row.title:GetWidth(), true)
    eq(settings.hint.text, M.L.hideCollectedHint)
    eq(settings.hint:GetStringHeight() <= settings.hint:GetHeight(), true)
    s.clickButton(rows[5].toggle)
    eq(row.toggle:IsEnabled(), true)
    local v = M.view
    eq(#v.travel, 1)
    eq(M.hideCollected, true)
    local original = v.travel
    s.fire("BAG_UPDATE_DELAYED")
    eq(v.travel, original)
    carried = 1
    s.fire("BAG_UPDATE_DELAYED")
    eq(#v.travel, 0)
    eq(v.info:IsVisible(), false)
    eq(M.events.events.GET_ITEM_INFO_RECEIVED, nil)
    eq(M.events.events.QUEST_TURNED_IN, true)
    carried, bank = 0, 1
    s.fire("PLAYERBANKSLOTS_CHANGED", 1)
    eq(#v.travel, 0)
    bank = 0
    s.fire("PLAYERBANKSLOTS_CHANGED", 1)
    eq(#v.travel, 1)
    bank = 1
    s.fire("BANKFRAME_OPENED")
    eq(#v.travel, 0)
    map.id, map.full = 1415, true
    map:OnMapChanged()
    eq(#v.travel, 24)
    s.clickButton(settings.scopes[2])
    s.clickButton(row.toggle)
    eq(row.value, false)
    eq(row.path:IsShown(), true)
    eq(#v.travel, 25)
    map.id, map.full = 1437, false
    map:OnMapChanged()
    local function status(text)
        eq(#v.travel, 1)
        eq(v.info.label.text, (title or M.L.book) .. " · 33.6, 48.0\n" .. text)
    end
    status(M.L.bookCollected)
    title = "Book"
    s.fire("GET_ITEM_INFO_RECEIVED", item, true)
    status(M.L.bookCollected)
    bank = 0
    s.fire("BAG_UPDATE_DELAYED")
    status(M.L.bookMissing)
    bank = hidden
    s.fire("PLAYERBANKSLOTS_CHANGED", 1)
    status(E.L.unavailable)
    bank = 1
    s.fire("PLAYERBANKSLOTS_CHANGED", 1)
    status(M.L.bookCollected)
    completed = true
    s.fire("QUEST_TURNED_IN", quest)
    status(M.L.bookCompleted)
    eq(M.events.events.BAG_UPDATE_DELAYED, nil)
    s.clickButton(row.reset)
    eq(row.value, true)
    eq(#v.travel, 0)
    E.Undo()
    status(M.L.bookCompleted)
    completed, g.C_Item.GetItemCount = false, nil
    map:Hide()
    map:Show()
    status(E.L.unavailable)
    s.clickButton(row.toggle)
    eq(#v.travel, 1)
    local function detached()
        for _, event in ipairs({ "PLAYERBANKSLOTS_CHANGED", "BANKFRAME_OPENED", "BAG_UPDATE_DELAYED",
            "QUEST_TURNED_IN", "GET_ITEM_INFO_RECEIVED" }) do eq(M.events.events[event], nil) end
    end
    map:Hide()
    detached()
    map:Show()
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    detached()
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(M.events.events.BAG_UPDATE_DELAYED, true)
    E.Edit(M, "character", "book", false)
    detached()
    eq(M.world, false)
    eq(M.travel, nil)
    eq(#E.Diagnostics.List(), 0)
    eq(#s.errors, 0)
end
