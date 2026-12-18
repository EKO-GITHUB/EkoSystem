return function(newClient, eq)
    local s = newClient()
    local E, B, M = s.load()
    s.fire("PLAYER_LOGIN")
    E.Toggle()
    local f = s.env.EkoSystemOptions
    s.click(B.name)
    local bags, bank = f.pageTabs[1], f.pageTabs[2]
    local rows = f.rows.EkoBags
    local function checkPage(onBags)
        eq(f.tabs.EkoBags.selected, true)
        eq(f.tabs.EkoBags.label:GetText(), B.name)
        eq(f.tabs.EkoBags.label:IsVisible(), true)
        eq(f.scopeLabel:IsVisible(), false)
        eq(bags:IsVisible() and bank:IsVisible(), true)
        eq(bags.selected, onBags)
        eq(bank.selected, not onBags)
        eq(bags.marker:IsVisible(), onBags)
        eq(bank.marker:IsVisible(), not onBags)
        eq(rows[1].section:IsVisible(), onBags)
        eq(rows[9]:IsVisible(), onBags)
        if f.rows[B.subpage] then
            eq(f.rows[B.subpage][1].section:IsVisible(), not onBags)
        end
    end
    checkPage(true)
    eq(#f.pageTabs, 2)
    eq(bags.label:GetText(), B.L.bags)
    eq(bank.label:GetText(), B.L.bank)
    eq(bags:GetWidth(), bank:GetWidth())
    eq(bags.point[2]+bags:GetWidth() < bank.point[2], true)
    eq(bank.point[2]+bank:GetWidth() < f.scopes[1].point[2], true)
    eq(-rows[9].point[3]+rows[9]:GetHeight() <= 634, true)
    for _, size in ipairs({ 12, 15, 20 }) do
        E.Widgets.ApplyFont(nil, size)
        local sidebar = f.tabs.EkoBags.label
        eq(sidebar:GetUnboundedStringWidth() <= sidebar:GetWidth(), true)
        for _, tab in ipairs({ bags, bank }) do
            eq(tab.variant, "tab")
            eq(tab.point[3], f.scopes[1].point[3])
            eq(tab.label.fontSize, size)
            eq(tab.label:GetUnboundedStringWidth() <= tab.label:GetWidth(), true)
            eq(tab.label:GetStringHeight() <= tab:GetHeight(), true)
        end
    end
    -- Simulate a wider custom face. Only the label that overflows should fit down.
    bags.label.GetUnboundedStringWidth = function(self) return self.fontSize*6 end
    E.Widgets.ApplyFont("wide.ttf", 20)
    eq(bags.label:GetUnboundedStringWidth() <= bags.label:GetWidth(), true)
    eq(bags.label.wordWrap, false)
    eq(bank.label.fontSize, 20)
    bags.label.GetUnboundedStringWidth = nil
    E.Undo()
    eq(bags.label.fontSize, 20)

    -- Switching pages cancels a pending display reorder without replacing Undo.
    s.click(E.L.character)
    s.click(B.L.reverse)
    local order = rows[4].controls[1]
    s.clickButton(order)
    eq(order.selected, true)
    s.click(B.L.bank)
    checkPage(false)
    eq(f.scopes[2].selected, true)
    eq(f.hint.text, B.L.bankHint)
    s.click(E.L.undo)
    eq(B.settings.reverse, false)
    s.click(B.L.bags)
    eq(order.selected, false)
    eq(f.scopes[2].selected, true)
    s.click(B.L.bank)
    s.click(B.name)
    checkPage(true)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    s.click(B.L.bank)
    eq(f.hint.text, E.L.locked)
    eq(f.rows[B.subpage][1].slider:IsEnabled(), false)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    checkPage(false)
    eq(f.hint.text, B.L.bankHint)
    s.clickButton(f.close)
    s.env.SlashCmdList.EKOSYSTEM()
    checkPage(true)

    f.search:SetText(B.L.bankLayout)
    eq(bank:IsVisible(), false)
    eq(f.results[1].result.subpage, B.subpage)
    s.clickButton(f.results[1])
    checkPage(false)
    f.search:SetText(B.L.bags .. " " .. B.L.slotSize)
    eq(f.results[1].result.key, "slotSize")
    s.clickButton(f.results[1])
    checkPage(true)
    eq(rows[3].focus:IsVisible(), true)
    s.click(B.L.bank)
    s.click(M.name)
    eq(bags:IsVisible() or bank:IsVisible(), false)
    bank.handlers.OnClick(bank)
    eq(f.scopeLabel:IsVisible(), true)
    eq(f.scopeLabel:GetText(), M.name)
    s.click(E.L.general)
    eq(bags:IsVisible() or bank:IsVisible(), false)
    s.click(B.name)
    checkPage(true)
    eq(s.sorts, 0)
    eq(#s.errors, 0)
end
