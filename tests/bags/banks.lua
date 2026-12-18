local native = dofile("tests/bags/fixtures/banks.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local g = s.env
    local bank, panel, loadGuild = native(s, forever)
    local slots = panel.pool
    local carried = s.addBag(0, 3)
    local E, B = s.load(false, "EkoMerchant")
    s.fire("PLAYER_LOGIN")
    local function change(key, value)
        E.Edit(B, "account", key, value)
        s.tick()
    end
    local function restored(button)
        for i = 1, 5 do eq(button.point[i], button.native[i]) end
        eq(button:GetScale(), 1)
        eq(button.Count:GetScale(), 1)
        eq(button:IsShown(), true)
    end
    local function checkBounds(button, host, bottom)
        local _, parent, _, x, y = button:GetPoint()
        eq(parent, host)
        local k = button:GetScale()
        eq(k >= 0.8 and k <= 1.5, true)
        eq(x*k >= 22 and (x+37)*k <= host:GetWidth()-22, true)
        eq(-y*k >= 60 and (37-y)*k <= host:GetHeight()-bottom, true)
    end
    local function countTile(host)
        for _, child in ipairs(host.children) do
            if child.SetCount then return child end
        end
    end
    local function fill(host, color)
        for _, child in ipairs(host.children) do
            if child.color and child.color[1] == color[1] and child.color[2] == color[2]
                and child.color[3] == color[3] then return child end
        end
    end

    -- The bank opens the backpack in OnShow. The first regular opening is
    -- still eligible for a real sort once the player has left the bank.
    bank:Show()
    g.ContainerFrameCombinedBags:Show()
    s.tick()
    eq(s.sorts, 0)
    eq(carried[1]:IsVisible(), true)
    eq(bank.Background:GetAlpha(), 0)
    eq(bank.Bg:GetAlpha(), 0)
    local ink, accent = fill(bank, E.Widgets.ink), fill(bank, E.Widgets.accent)
    eq(ink:IsVisible(), true)
    eq(accent:IsVisible(), true)
    eq(accent.sublevel < 0, true)
    eq(fill(panel, E.Widgets.panel):IsVisible(), true)
    eq(fill(slots[1], E.Widgets.surface):IsVisible(), true)
    eq(bank.BankItemSearchBox:IsVisible(), true)
    eq((forever and panel.PurchaseButton or panel.AutoDepositFrame):IsVisible(), true)
    eq(slots[1].point[2], panel)
    eq(slots[2].point[4] - slots[1].point[4], 42)
    eq(slots[11].point[5] < slots[1].point[5], true)
    change("columns", 6)
    eq(slots[7].point[4], slots[1].point[4])
    change("slotSize", 125)
    eq(slots[1]:GetScale(), 1.25)
    eq(slots[1].Count:GetScale(), 0.8)
    change("reverse", true)
    eq(slots[24].point[4] < slots[23].point[4], true)
    local tab, id = slots[17]:GetBankTabID(), slots[17]:GetContainerSlotID()
    eq(tab, forever and 7 or 6)
    eq(id, forever and 1 or 17)
    slots[17].handlers.OnClick(slots[17])
    eq(s.clicked, slots[17])
    local anchor, frames = slots[17].point, #s.frames
    panel:RefreshAllItemsForSelectedTab()
    E.Refresh()
    eq(slots[17].point, anchor)
    eq(#s.frames, frames)
    panel.items[17] = true
    slots[17].searchOverlay:Show()
    panel:RefreshAllItemsForSelectedTab()
    change("empty", "summary")
    local tile = countTile(panel)
    eq(tile.number:GetText(), "+23")
    eq(tile.description, B.L.openSlots:format(23))
    eq(slots[17].searchOverlay:IsVisible(), true)
    eq(slots[18]:IsShown(), false)
    s.cursor = "item"
    s.fire("CURSOR_CHANGED")
    eq(slots[18]:IsVisible(), true)
    eq(tile:IsVisible(), false)
    s.cursor = nil
    s.fire("CURSOR_CHANGED")
    eq(slots[18]:IsVisible(), false)
    panel.items[18] = true
    panel:RefreshAllItemsForSelectedTab()
    eq(slots[18]:IsVisible(), true)
    eq(tile.number:GetText(), "+22")
    change("empty", "none")
    eq(tile:IsVisible(), false)

    -- Blizzard releases the whole pool at each page switch and can reuse
    -- a scaled hidden slot for an occupied slot on the next tab.
    panel.items, panel.kind = { true }, 2
    panel:GenerateItemSlotsForSelectedTab(4, 15)
    eq(slots[1]:IsVisible(), true)
    eq(slots[1]:GetBankTabID(), 15)
    eq(slots[17]:GetScale(), 1)
    eq(slots[17]:IsShown(), false)
    eq(slots[17]:GetNumPoints(), 0)
    panel:SetItemDisplayEnabled(false)
    panel.PurchasePrompt:Show()
    eq(panel.PurchasePrompt:IsVisible(), true)
    eq(slots[1]:IsShown(), false)
    eq(slots[1]:GetNumPoints(), 0)
    eq(bank.Background:GetAlpha(), 0.7)
    eq(ink:IsShown(), false)
    eq(accent:IsShown(), false)
    panel.PurchasePrompt:Hide()
    change("empty", "slots")
    local full = forever and 88 or 98
    panel:GenerateItemSlotsForSelectedTab(full, 6)
    for _, columns in ipairs({ 6, 20, "auto" }) do
        change("columns", columns)
        for i = 1, full do checkBounds(slots[i], panel, forever and 146 or 72) end
    end
    eq(s.sorts, 0)
    bank:Hide()
    for i = 1, full do restored(slots[i]) end
    eq(bank.Background:GetAlpha(), 0.7)
    g.ContainerFrameCombinedBags:Hide()
    s.tick()
    g.ContainerFrameCombinedBags:Show()
    s.tick()
    eq(s.sorts, 1)
    g.ContainerFrameCombinedBags:Hide()
    s.tick()

    -- No guild addon exists at login. Native tab and mode changes drive Update.
    local guild = loadGuild()
    local first, last = guild.Columns[1].Buttons[1], guild.Columns[7].Buttons[14]
    guild.items[98], guild.items[1] = true, true
    guild:Show()
    eq(guild.RedMarbleBG:GetAlpha(), 0)
    eq(guild.Columns[1].Background:GetAlpha(), 0)
    eq(fill(guild, E.Widgets.ink):IsVisible(), true)
    eq(fill(guild, E.Widgets.accent):IsVisible(), true)
    eq(guild.WithdrawButton:IsVisible(), true)
    eq(guild.TabTitle:IsVisible(), true)
    eq(last:GetID(), 98)
    eq(last:GetParent(), guild.Columns[7])
    eq(last.point[5] > first.point[5], true)
    for _, column in ipairs(guild.Columns) do
        for _, button in ipairs(column.Buttons) do checkBounds(button, guild, 60) end
    end
    change("empty", "summary")
    tile = countTile(guild)
    eq(tile.number:GetText(), "+96")
    eq(first.point[4] > last.point[4], true)
    eq(guild.Columns[3].Buttons[3]:IsVisible(), false)
    s.cursor = "item"
    s.fire("CURSOR_CHANGED")
    eq(guild.Columns[3].Buttons[3]:IsVisible(), true)
    first.handlers.OnReceiveDrag(first)
    eq(s.dropped, first)
    s.cursor = nil
    s.fire("CURSOR_CHANGED")
    -- A new guild tab can load after another member's update. Trust the
    -- icons on the current page and keep Blizzard's physical slot IDs.
    guild.tab, guild.items = 5, {}
    guild:Update()
    eq(tile.number:GetText(), "+98")
    eq(last:IsVisible(), false)
    guild.items[98] = true
    guild:Update()
    eq(last:IsVisible(), true)
    eq(last:GetID(), 98)
    eq(first:IsVisible(), false)
    guild.tab, guild.items = 2, { true }
    guild:Update()
    eq(tile.number:GetText(), "+97")
    eq(last:IsVisible(), false)
    eq(first:IsVisible(), true)
    for _, mode in ipairs({ "log", "moneylog", "tabinfo" }) do
        guild.mode = mode
        guild:Update()
        eq(tile:IsVisible(), false)
        eq(first:IsVisible(), false)
        eq((mode == "tabinfo" and guild.Info or guild.Log):IsVisible(), true)
        restored(first)
        restored(last)
        guild.mode = "bank"
        guild:Update()
        eq(tile:IsVisible(), true)
    end
    guild.buying = true
    guild:Update()
    eq(guild.BuyInfo:IsVisible(), true)
    eq(tile:IsVisible(), false)
    guild.buying, guild.noViewableTabs = false, true
    guild:Update()
    eq(guild.Columns[1]:IsShown(), false)
    guild.noViewableTabs, guild.view = nil, false
    guild:Update()
    restored(first)
    guild.view, guild.deposit, guild.withdrawals = true, false, 0
    guild:Update()
    restored(last)
    eq(guild.Columns[1].Background:GetAlpha(), 1)
    guild.withdrawals = 1
    guild:Update()
    eq(tile:IsVisible(), true)
    guild:Hide()
    restored(first)
    guild:Show()
    B:Disable()
    eq(tile:IsVisible(), false)
    eq(guild.RedMarbleBG:GetAlpha(), 1)
    eq(fill(guild, E.Widgets.ink):IsShown(), false)
    eq(fill(first, E.Widgets.surface):IsShown(), false)
    restored(first)
    restored(last)
    guild:Update()
    bank:Show()
    panel:GenerateItemSlotsForSelectedTab(8)
    restored(slots[1])
    restored(last)
    eq(s.sorts, 1)
    eq(#s.errors, 0)
end
