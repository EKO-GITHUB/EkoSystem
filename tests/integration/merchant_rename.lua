-- EkoMerchant became EkoMerchants in 0.44.0. The core moves its saved rows.
return function(newClient, eq)
    local function rows()
        return {
            account = { account = {
                EkoBags = { junk = true, sort = false },
                EkoMerchant = { quick = true, repair = false, limit = 2, skin = false, junkKey = "J" },
            } },
            character = {
                ["Player-1"] = { EkoMerchant = { quick = false, junkKey = "CTRL-J" } },
                alt = { EkoMerchant = { limit = 3 }, EkoMerchants = { gear = false } },
                text = "PRIVATE", number = 7, list = { EkoMerchant = 7 }, off = { EkoMerchant = false },
            },
            build = { old = { EkoMerchant = { quick = true } } },
            spec = false,
        }
    end
    local function unmoved(row)
        eq(row.EkoMerchants, nil)
        return row.EkoMerchant
    end

    -- Migrate for a character that never loads the module.
    local s = newClient()
    local g = s.env
    local values = rows()
    local account, character = values.account.account, values.character["Player-1"]
    local shared, personal, kept = account.EkoMerchant, character.EkoMerchant, values.character.alt.EkoMerchants
    local db = { values = values, roles = { ["Player-1"] = { EkoMerchant = "TANK", EkoBags = "HEALER" }, alt = 7,
        both = { EkoMerchant = "TANK", EkoMerchants = "HEALER" } } }
    g.EkoUIDB = db
    g.EkoBagsDB = { version = 1, keep = { [30] = "item:30" }, sell = { [40] = "item:40" }, junkVisits = { [50] = 4 } }
    local E = s.load(true)
    s.fire("PLAYER_LOGIN")
    local function check()
        eq(g.EkoUIDB, db)
        eq(account.EkoMerchants, shared)
        eq(account.EkoMerchant, nil)
        eq(account.EkoBags.sort, false)
        eq(shared.quick, true)
        eq(shared.repair, false)
        eq(shared.limit, 2)
        eq(shared.skin, false)
        eq(shared.junkKey, "J")
        eq(character.EkoMerchants, personal)
        eq(character.EkoMerchant, nil)
        eq(personal.quick, false)
        eq(personal.junkKey, "CTRL-J")
        eq(values.character.alt.EkoMerchants, kept)
        eq(kept.gear, false)
        eq(kept.limit, nil)
        eq(values.character.alt.EkoMerchant.limit, 3)
        eq(values.character.text, "PRIVATE")
        eq(values.character.number, 7)
        eq(unmoved(values.character.list), 7)
        eq(unmoved(values.character.off), false)
        eq(values.build.old.EkoMerchants.quick, true)
        eq(values.spec, false)
        eq(db.roles["Player-1"].EkoMerchants, "TANK")
        eq(db.roles["Player-1"].EkoMerchant, nil)
        eq(db.roles["Player-1"].EkoBags, "HEALER")
        eq(db.roles.alt, 7)
        eq(db.roles.both.EkoMerchants, "HEALER")
        eq(db.roles.both.EkoMerchant, "TANK")
        eq(g.EkoBagsDB.keep[30], "item:30")
        eq(g.EkoBagsDB.sell[40], "item:40")
        eq(g.EkoBagsDB.junkVisits[50], 4)
    end
    check()
    eq(E.Profiles.new(db), db)
    check()
    eq(#s.messages, 0)

    -- The import of alpha.3 review preferences leaves a moved row alone. Its
    -- choices apply, and reset and Undo cover it.
    local restored, _, M
    s = newClient()
    s.env.EkoUIDB, s.env.EkoBagsDB = db, g.EkoBagsDB
    g = s.env
    restored, _, M = s.load(false, "EkoBags")
    s.fire("PLAYER_LOGIN")
    check()
    eq(db.merchantImported, true)
    local function active()
        eq(M.settings.quick, false)
        eq(M.settings.repair, false)
        eq(M.settings.limit, 2)
        eq(M.settings.junk, false)
        eq(M.Rules.get(30), "keep")
        eq(M.Rules.get(40), "sell")
    end
    active()
    g.SlashCmdList.EKOSYSTEM("reset all")
    eq(next(g.EkoUIDB.values), nil)
    eq(g.EkoBagsDB, nil)
    eq(M.settings.repair, true)
    eq(M.settings.limit, 8)
    restored.Undo()
    check()
    active()
    eq(#s.errors, 0)

    -- Malformed roots and settings from a newer version stay as they are.
    local P = restored.Profiles
    eq(P.new({ values = 7, roles = 7 }).values, 7)
    local future = { version = 42, values = rows(), roles = { ["Player-1"] = { EkoMerchant = "TANK" } } }
    eq(P.new(future), nil)
    eq(unmoved(future.values.account.account).quick, true)
    eq(unmoved(future.values.character["Player-1"]).quick, false)
    eq(unmoved(future.roles["Player-1"]), "TANK")
end
