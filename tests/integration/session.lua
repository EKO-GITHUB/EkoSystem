local checkProfiles = dofile("tests/core/profiles.lua")
local openSettings = dofile("tests/core/minimap.lua")
local checkGeneral = dofile("tests/core/general.lua")
local checkSearch = dofile("tests/core/search.lua")
local checkOverrides = dofile("tests/core/overrides.lua")
local changeTalents = dofile("tests/integration/talent_changes.lua")
local checkSort = dofile("tests/bags/manual_sort.lua")
local reviewSales = dofile("tests/merchant/review.lua")
local blockActions = dofile("tests/integration/blocked_actions.lua")
local checkReload = dofile("tests/integration/reload.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local g = s.env
    local E, B, M = s.load()
    local T = s.loadAddon("EkoTools")
    eq(E.modules[3], T)
    eq(T.L == E.L, false)
    eq(s.loaded.EkoSystem, true)
    eq(s.loaded.EkoUI, nil)
    eq(s.loaded.EkoBags, true)
    eq(g.EkoSystem, E)
    eq(E == B, false)
    eq(E.modules[1], B)
    eq(B.name, "EkoBags")
    eq(E.L.title, "EkoSystem")
    eq(E.L == B.L, false)
    s.fire("PLAYER_LOGIN")
    eq(#s.errors, 0)
    eq(E.context.client, forever and "Forever" or "Retail")
    eq(E.context.role, "HEALER")
    eq(s.combined, true)
    eq(B.active, true)
    eq(B.options[1].key, "mode")
    eq(B.L.combined, nil)
    eq(s.sorts, 0)
    eq(M.Merchant.active, false)
    eq(g.EkoBagsDB, nil)

    g.SlashCmdList.EKOSYSTEM("status")
    eq(#s.messages, 4)
    for i, name in ipairs({ "EkoSystem", "EkoBags", "EkoMerchant", "EkoTools" }) do
        local plain = s.messages[i]:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub(" +", " ")
        eq(plain, name .. " " .. g.C_AddOns.GetAddOnMetadata(name, "Version"))
    end
    g.SlashCmdList.EKOSYSTEM("  Help  ")
    eq(g.EkoSystemOptions, nil)
    eq(#s.messages, 14)
    local help = table.concat(s.messages, "\n", 5)
    for _, token in ipairs({ "/eko", "/ekoui", "/eko help", "/eko status", "/eko font reset",
        "/ekomerchant", "/ekobags", E.L.helpSettings, E.L.helpCommands, E.L.helpStatus,
        "/eko bags reset", E.L.helpFont, B.L.helpReset, M.L.helpReview,
        "/eko errors", "/eko errors clear", "/eko debug", E.L.helpErrors, E.L.helpClearErrors, E.L.helpDebug,
        "/eko reset all", E.L.helpResetAll:format(E.L.undo) }) do
        eq(help:find(token, 1, true) ~= nil, true)
    end

    -- Keep the same login through the settings edits, sales and shutdown.
    -- The next login must retain the map position, sort preference and Keep rule.
    local P, ctx = E.Profiles, E.context
    local db = checkProfiles(eq, P, ctx)
    openSettings(s, eq, E)
    checkGeneral(s, eq, E)
    checkSearch(s, eq, E, B, M)
    checkOverrides(s, eq, E, B, ctx)
    changeTalents(s, eq, E, B, M, ctx)
    checkSort(s, eq, E, B)
    s.loaded.Bagnon, s.loaded.Scrap = true, true
    assert(B:Hint():find("Bagnon") and M:Hint():find("Scrap"))
    g.ContainerFrameCombinedBags:Hide()

    reviewSales(s, eq, E, M)
    blockActions(s, eq, E, B, M)
    checkReload(newClient, eq, g)

    s.saved, s.group, s.build = nil, nil, nil
    local missing = P.capture()
    eq(P.set(db, missing, "sample", "slot", "option", true), nil)
    eq(P.set(db, missing, "sample", "build", "option", true), nil)
    eq(P.get(db, missing, "sample", "account", "option"), nil)
end
