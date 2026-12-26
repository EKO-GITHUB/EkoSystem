return function(s, eq, E, B, M)
    local g, window = s.env, s.env.EkoSystemOptions
    window.search:SetText("EkoChat")
    eq(window.results[1].icon.gray, true)
    eq(window.results[1]:IsEnabled(), false)
    window.search:SetText(B.L.reverse)
    eq(window.results[1].icon.gray, false)
    eq(window.results[1].icon.coords[1], window.tabs.EkoBags.icon.coords[1])
    eq(window.results[1]:IsEnabled(), true)
    eq(window.matches:IsVisible(), true)
    eq(window.results[1].result.key, "reverse")
    window.results[1].handlers.OnClick(window.results[1])
    eq(window.content:IsVisible(), true)
    eq(window.roles:IsVisible(), false)
    eq(window.rows.EkoBags[5].focus:IsVisible(), true)

    window.search:SetText("EkoBags " .. B.L.columns .. " 20")
    eq(window.results[1].result.key, "columns")
    window.search:SetText("EkoBags " .. B.L.columns .. " " .. E.L.auto)
    eq(window.results[1].result.key, "columns")
    window.search:SetText("EkoBags " .. B.L.slotSize .. " 125%")
    eq(window.results[1].result.key, "slotSize")
    window.search:SetText("EkoMerchants " .. M.L.limit)
    eq(window.results[1].result.key, "limit")
    eq(M.L.appearance, nil)
    eq(M.L.skin, nil)
    eq(M.L.skinHint, nil)
    eq(type(M.L.styleUnavailable), "string")
    window.search:SetText("EkoMerchants Style merchant window")
    eq(window.resultTitle.text, E.L.noResults)
    window.search:SetText("EkoMerchants " .. M.L.learn)
    eq(window.results[1].result.key, "learn")
    window.search:SetText("a_nonexistent_string[")
    eq(window.resultTitle.text, E.L.noResults)
    window.search.handlers.OnEscapePressed(window.search)
    window.search:SetText("EkoBags " .. B.L.organization)
    eq(window.results[1].result.module, B)
    window.search:SetText(B.L.upgradeOffer)
    eq(window.results[1].result.key, "hideUpgrade")
    window.search:SetText(B.L.assign)
    eq(window.results[1].result.key, "mode")
    window.search:SetText("")

    local rows = window.rows.EkoBags
    local byBag = rows[1].controls[3]
    byBag.handlers.OnEnter(byBag)
    eq(window.hint.text, B.L.assignHint)
    byBag.handlers.OnLeave(byBag)
    local bottom = 110
    for i, setting in ipairs(rows) do
        if setting.section then
            eq(-setting.section.point[3] >= bottom, true)
            bottom = -setting.section.point[3]+setting.section:GetHeight()
        end
        eq(-setting.point[3] >= bottom, true)
        bottom = -setting.point[3]+setting:GetHeight()
    end
    eq(bottom <= 634, true)
    eq(rows[4].section.label.text, B.L.organization)
    rows[4].handlers.OnEnter(rows[4])
    eq(window.hint.text, B.L.orderHint)
    eq(g.GameTooltip:IsShown(), false)
    rows[4].handlers.OnLeave(rows[4])

    s.click(M.name)
    eq(rows[1].section:IsVisible(), false)
    -- The first heading stays fixed above the scrolling rows.
    eq(window.pinned.label.text, M.L.trash)
    local headings = { repair = M.L.repairs, known = M.L.shop, restock = M.L.restockPage }
    for i, opt in ipairs(M.options) do
        eq(opt.key == "skin", false)
        local section = window.rows.EkoMerchants[i].section
        eq(section and section.label.text, headings[opt.key])
    end
    s.click(B.name)
end
