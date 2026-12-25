local setup = dofile("tests/maps/map.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local map, scroll = setup(s)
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
    local row = rows[7]
    -- The connector sits left of the child's icon. The icon and label stay put.
    eq(rows[6].child, nil)
    eq(row.child:IsVisible() and row.child.stem:IsVisible(), true)
    eq(row.child.point[2], row.icon)
    eq(row.child.point[1] .. " " .. row.child.point[3], "RIGHT LEFT")
    eq(row.icon.point[2]+row.child.point[4], 30)
    eq(row.icon.point[2]+row.child.point[4]-row.child:GetWidth(), 18)
    eq(row.icon.point[2]-rows[6].icon.point[2], 20)
    eq(row.title.point[2]-rows[6].title.point[2], 20)
    eq(row.toggle:IsEnabled(), false)
    eq(row.value, true)
    eq(row.title:GetUnboundedStringWidth() <= row.title:GetWidth(), true)
    eq(settings.hint.text, M.L.hideCollectedHint)
    eq(settings.hint:GetStringHeight() <= settings.hint:GetHeight(), true)
    s.clickButton(rows[6].toggle)
    eq(row.toggle:IsEnabled(), true)
    local v = M.view
    eq(#v.travel, 1)
    eq(M.hideCollected, true)
    eq(v.info.line, nil)
    map.x = 0
    E.Widgets.ApplyFont(nil, 12)
    eq(v.info:IsVisible(), false)
    map.x = 0.33574
    E.Undo()
    M.updateMapText()
    eq(v.info:IsVisible(), true)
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
    eq(row.child:IsVisible(), true)
    eq(row.child.point[2], row.icon)
    eq(#v.travel, 25)
    map.id, map.full = 1437, false
    map:OnMapChanged()
    local line = v.info.line
    local function status(text)
        eq(#v.travel, 1)
        eq(v.info.label.text, E.Widgets.GlyphText("book") .. " · " .. (title and title .. " · " or "")
            .. "33.6, 48.0\n" .. M.L.bookAt78146)
        eq(v.info.line, line)
        eq(line:IsVisible(), true)
        eq(line.label.text, text)
        eq(line.check:IsVisible(), text == M.L.bookCompleted)
        eq(line.exclamation:IsVisible(), text == M.L.bookCollected)
        eq(line.cross:IsVisible(), text == M.L.bookMissing)
        eq(line.label.point[2], text == E.L.unavailable and 0 or 20)
        eq(line:GetWidth() <= v.info:GetWidth()-16, true)
        eq(line.label:GetStringHeight() <= line:GetHeight(), true)
        eq(v.info:GetHeight() >= v.info.label:GetStringHeight()+line:GetHeight()+14, true)
    end
    status(M.L.bookCollected)
    eq(line:IsMouseEnabled(), false)
    for _, mark in ipairs({ line.check, line.exclamation, line.cross }) do
        eq(mark:IsMouseEnabled(), false)
        eq(mark:GetWidth(), 16)
    end
    eq(line.check.children[1].texture, E.Widgets.sheet)
    eq(#line.exclamation.children, 2)
    eq(#line.cross.children, 2)
    for i = 1, 4 do
        eq(line.check.children[1].vertex[i], E.Widgets.success[i])
        for _, piece in ipairs(line.exclamation.children) do eq(piece.color[i], E.Widgets.pending[i]) end
        for _, piece in ipairs(line.cross.children) do eq(piece.color[i], E.Widgets.missing[i]) end
    end
    title = "Book"
    s.fire("GET_ITEM_INFO_RECEIVED", item, true)
    status(M.L.bookCollected)
    local width = scroll:GetWidth()
    scroll:SetSize(228, scroll:GetHeight())
    map:OnMapChanged()
    status(M.L.bookCollected)
    eq(v.info:GetWidth() <= 148, true)
    local height = v.info:GetHeight()
    E.Widgets.ApplyFont(nil, 12)
    status(M.L.bookCollected)
    eq(v.info:GetHeight() < height, true)
    E.Undo()
    eq(v.info:GetHeight(), height)
    scroll:SetSize(width, scroll:GetHeight())
    map.full = true
    map:OnMapChanged()
    status(M.L.bookCollected)
    map.x = 0
    M.updateMapText()
    eq(line:IsVisible(), false)
    map.id, map.x, map.y = 1413, 0.45986, 0.36270
    map:OnMapChanged()
    eq(v.info.label.text, E.Widgets.GlyphText("book") .. " · " .. title .. " · 46.0, 36.3\n" .. M.L.bookAt78143)
    eq(line.cross:IsVisible(), true)
    map.id, map.x, map.y, map.full = 1437, 0.33574, 0.47967, false
    map:OnMapChanged()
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
    eq(line:IsVisible(), false)
    local function detached()
        for _, event in ipairs({ "PLAYERBANKSLOTS_CHANGED", "BANKFRAME_OPENED", "BAG_UPDATE_DELAYED",
            "QUEST_TURNED_IN", "GET_ITEM_INFO_RECEIVED" }) do eq(M.events.events[event], nil) end
    end
    map:Hide()
    detached()
    map:Show()
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    eq(M.events.events.BAG_UPDATE_DELAYED, true)
    eq(#v.travel, 1)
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
