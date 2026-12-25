return function(newClient, eq, forever)
    local s = newClient()
    local g = s.env
    s.realm, s.money = "Moon", 45001
    g.UnitName = function() return "Iris", "Stone" end
    local core, bags = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    local host, tip = g.ContainerFrameCombinedBags, g.GameTooltip
    local gold = host.MoneyFrame.GoldButton
    host:Show()
    s.tick()
    gold.handlers.OnEnter(gold)
    eq(tip:IsShown(), true)
    eq(s.coinEntered, gold)
    eq(tip.lines[1][1], bags.L.totalGold)
    eq(tip.lines[1][2], "45001")
    local name = forever and "Iris Stone" or "Iris"
    eq(bags.View.panel.title.text, "EkoBags - |cffffffff" .. name .. "|r")
    eq(tip.lines[2][1], "|cffffffff" .. name .. "|r – Moon")
    eq(core.db.bagMoney["Player-1"].class, "PRIEST")
    eq(tip.lines[2][2], "45001")
    eq(tip.hint, nil)
    gold.handlers.OnClick(gold)
    eq(s.coinClicked, gold)
    s.money = 0
    s.fire("PLAYER_MONEY")
    eq(tip.lines[1][2], "0")
    eq(tip.lines[2][2], "0")
    host:Hide()
    eq(tip:IsShown(), false)
    s.money = 80099
    s.fire("PLAYER_MONEY")
    eq(tip:IsShown(), false)
    eq(s.sorts, 1)

    -- Same name on another realm. Sum exact copper and keep offline snapshots.
    local alt = newClient()
    local a = alt.env
    a.EkoUIDB = core.db
    a.UnitGUID = function() return "Player-2" end
    a.UnitName = g.UnitName
    a.UnitClass = function() return "Mage", "MAGE" end
    alt.money = 1901
    local suite, mod = alt.load(false, "EkoMerchants")
    alt.fire("PLAYER_LOGIN")
    local panel = a.ContainerFrameCombinedBags
    tip = a.GameTooltip
    panel:Show()
    alt.tick()
    local silver, copper = panel.MoneyFrame.SilverButton, panel.MoneyFrame.CopperButton
    silver.handlers.OnEnter(silver)
    eq(#tip.lines, 3)
    eq(tip.hint, nil)
    eq(tip.lines[1][2], "82000")
    eq(tip.lines[2][1], "|cff3fc7eb" .. name .. "|r – Haven")
    eq(mod.View.panel.title.text, "EkoBags - |cff3fc7eb" .. name .. "|r")
    eq(tip.lines[2][2], "1901")
    eq(tip.lines[3][1], "|cffffffff" .. name .. "|r – Moon")
    eq(tip.lines[3][2], "80099")
    suite.db.bagMoney.legacy = { name = "Poppy – Vale", copper = 0 }
    silver.handlers.OnEnter(silver)
    eq(tip.lines[4][1], "Poppy – Vale")
    suite.db.bagMoney.legacy.class = "UNKNOWN"
    silver.handlers.OnEnter(silver)
    eq(tip.lines[4][1], "Poppy – Vale")
    suite.db.bagMoney.legacy = nil
    local colors = a.C_ClassColor
    a.C_ClassColor = nil
    silver.handlers.OnEnter(silver)
    eq(tip.lines[2][1], name .. " – Haven")
    eq(tip.lines[3][1], name .. " – Moon")
    a.C_ClassColor = colors
    silver.handlers.OnLeave(silver)
    eq(tip:IsShown(), false)
    copper.handlers.OnEnter(copper)
    eq(tip:IsOwned(copper), true)
    tip:SetOwner(a.Minimap)
    alt.money = 12
    alt.fire("PLAYER_MONEY")
    copper.handlers.OnLeave(copper)
    eq(tip:IsOwned(a.Minimap), true)
    eq(tip:IsShown(), true)
    tip:Hide()
    a.UnitName = function() return "Rose" end
    alt.fire("PLAYER_ENTERING_WORLD")
    alt.tick()
    copper.handlers.OnEnter(copper)
    eq(#tip.lines, 3)
    eq(tip.lines[2][1], "|cff3fc7ebRose|r – Haven")
    eq(mod.View.panel.title.text, "EkoBags - |cff3fc7ebRose|r")
    eq(tip.lines[1][2], "80111")
    a.issecretvalue = function(value) return value == 12345 end
    alt.money = 12345
    alt.fire("PLAYER_MONEY")
    eq(tip:IsShown(), false)
    eq(suite.db.bagMoney["Player-2"].copper, 12)
    a.issecretvalue = nil
    a.GetMoney = nil
    copper.handlers.OnEnter(copper)
    eq(tip:IsShown(), false)
    eq(mod.active, true)
    a.GetMoney = function() return alt.money end
    copper.handlers.OnEnter(copper)
    eq(tip.lines[1][2], "92444")
    mod:Disable()
    eq(tip:IsShown(), false)
    alt.money = 100
    alt.fire("PLAYER_MONEY")
    eq(suite.db.bagMoney["Player-2"].copper, 12)
    copper.handlers.OnEnter(copper)
    eq(tip:IsShown(), false)
    suite.Refresh()
    alt.tick()
    copper.handlers.OnEnter(copper)
    eq(tip.lines[1][2], "80199")
    eq(#s.errors + #alt.errors, 0)

    local absent = newClient()
    local parent = absent.load(false, "EkoBags")
    absent.fire("PLAYER_LOGIN")
    absent.fire("PLAYER_MONEY")
    eq(parent.db.bagMoney, nil)

    local restricted = newClient()
    restricted.env.issecretvalue = function(value) return value == "Player-1" end
    local account = restricted.load(false, "EkoMerchants")
    restricted.fire("PLAYER_LOGIN")
    eq(account.context.keys.character, nil)
    eq(account.db.bagMoney, nil)
    eq(#restricted.errors, 0)

    local anonymous = newClient()
    anonymous.env.UnitName = function() return nil end
    local _, fallback = anonymous.load(false, "EkoMerchants")
    anonymous.fire("PLAYER_LOGIN")
    eq(fallback.View.panel.title.text, "EkoBags")
end
