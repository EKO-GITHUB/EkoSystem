local fixture = dofile("tests/merchant/fixtures/known.lua")

return function(newClient, eq)
    local s = newClient()
    local g = s.env
    fixture(s, eq)
    -- The tooltip uses the label of the client's language.
    g.ITEM_SPELL_KNOWN = "Déjà connu / 이미 배움"
    s.stock[1].isUsable, s.tips[1] = false, { { "|cffff2020" .. g.ITEM_SPELL_KNOWN .. "|r", "UsageRequirement" } }
    local E, _, M = s.load(false, "EkoBags")
    s.fire("PLAYER_LOGIN")
    eq(M.settings.known, false)
    s.open()
    local shop = M.Shop.view
    s.marked(shop, 1, false, true)
    E.OpenModule(M)
    E.Widgets.ApplyFont(nil, 20)
    local f = g.EkoSystemOptions
    f.search:SetText("EkoMerchants " .. M.L.known)
    eq(f.results[1].result.key, "known")
    f.search.handlers.OnEnterPressed(f.search)
    local rows = f.rows.EkoMerchants
    local row = s.settingRow(M, "known")
    eq(#rows, 11)
    eq(row.focus:IsVisible(), true)
    eq(row.section.label.text, M.L.shop)
    eq(row.section.label:GetUnboundedStringWidth() <= row.section.label:GetWidth(), true)
    eq(row.title:GetUnboundedStringWidth() <= row.title:GetWidth(), true)
    eq(f.hint.text, M.L.knownHint)
    eq(f.hint:GetStringHeight() <= f.hint:GetHeight(), true)
    -- Rows and headings stack without overlap down to the end of the page.
    local bottom = 0
    for i, setting in ipairs(rows) do
        eq(setting.section ~= nil, i > 1 and M.options[i].section ~= nil)
        if setting.section then
            eq(-setting.section.point[3] >= bottom, true)
            bottom = -setting.section.point[3]+setting.section:GetHeight()
        end
        eq(-setting.point[3] >= bottom, true)
        bottom = -setting.point[3]+setting:GetHeight()
    end
    eq(bottom, f.view.content:GetHeight())

    -- The open shop follows every edit.
    s.clickButton(row.toggle)
    eq(M.settings.known, true)
    s.marked(shop, 1, true, false)
    eq(row.reset:IsVisible(), true)
    s.click(E.L.character)
    eq(row.value, true)
    s.clickButton(row.toggle)
    eq(M.settings.known, false)
    eq(row.path:IsVisible(), true)
    s.marked(shop, 1, false, true)
    s.clickButton(row.reset)
    eq(M.settings.known, true)
    eq(row.path:IsVisible(), false)
    s.marked(shop, 1, true, false)
    E.Undo()
    eq(M.settings.known, false)
    s.marked(shop, 1, false, true)
    g.SlashCmdList.EKOSYSTEM("reset all")
    eq(M.settings.known, false)
    s.marked(shop, 1, false, true)
    E.Edit(M, "account", "known", true)
    s.marked(shop, 1, true, false)
    g.SlashCmdList.EKOSYSTEM("reset all")
    s.marked(shop, 1, false, true)
    eq(next(M.Known.events), nil)
    E.Undo()
    eq(M.settings.known, true)
    s.marked(shop, 1, true, false)
    eq(M.settings.quick, false)
    eq(#s.actionsTaken, 0)
    eq(#s.sold, 0)
    eq(#s.errors, 0)
end
