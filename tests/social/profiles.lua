local fixture = dofile("tests/social/client.lua")
return function(newClient, eq)
    local function load(account, character, other)
        local s = newClient()
        local x = fixture(s)
        s.env.EkoUIDB = { values = {
            account = { account = { EkoSocial = account } },
            character = { ["Player-1"] = { EkoSocial = character }, ["Player-2"] = { EkoSocial = other } },
        } }
        local E, S = x.load()
        eq(#E.Diagnostics.List(), 0)
        eq(#s.errors, 0)
        return E, S, x, s.env
    end

    -- A mixed account defaults to Ask. Resolve all characters before the
    -- account loses the distinction between automatic and manual responses.
    local account = { buffs = "automatic", resurrection = false, gifts = true }
    local character = { levels = "automatic", resurrection = false }
    local other = { gifts = false }
    local E, S, x, g = load(account, character, other)
    eq(S.settings.mode, "ask")
    eq(S.buffs.mode, "ask")
    eq(S.gifts.mode, "ask")
    eq(S.levels.mode, "ask")
    eq(S.resurrection.active, false)
    eq(account.buffs, true)
    eq(account.resurrection, false)
    eq(character.levels, true)
    eq(character.resurrection, false)
    eq(character.buffs, nil)
    eq(character.mode, nil)
    eq(other.gifts, false)
    eq(other.mode, "automatic")
    x.buff()
    eq(S.pending.source, S.buffs)
    eq(#x.emotes, 0)
    g.SlashCmdList.EKOSYSTEM("reset all")
    eq(S.pending, nil)
    eq(next(x.timers), nil)
    eq(S.settings.mode, "ask")
    eq(S.buffs.active, false)
    E.Undo()
    eq(S.levels.active, true)
    eq(S.pending, nil)

    -- A character adding Ask to an automatic account needs a mode override.
    -- An explicit Off alone must not break inheritance.
    account = { buffs = "automatic", resurrection = "automatic", gifts = false }
    character, other = { gifts = true }, { resurrection = false }
    E, S, x = load(account, character, other)
    eq(account.mode, "automatic")
    eq(character.mode, "ask")
    eq(other.mode, nil)
    eq(other.resurrection, false)
    eq(S.buffs.mode, "ask")
    eq(S.gifts.mode, "ask")
    x.buff()
    eq(#x.emotes, 0)
    eq(S.pending.source, S.buffs)
    E.Edit(S, "character", "mode", nil)
    eq(S.pending, nil)
    eq(S.gifts.mode, "automatic")
    E.Undo()
    eq(S.gifts.mode, "ask")
    E.Edit(S, "character", "mode", nil)
    E, S, x = load(account, character, other)
    eq(character.mode, nil)
    eq(S.gifts.mode, "automatic")
    x.buff()
    eq(#x.emotes, 1)
    E.Edit(S, "account", "mode", nil)
    E, S = load(account, character, other)
    eq(S.gifts.mode, "ask")
    eq(S.buffs.mode, "ask")
    eq(other.resurrection, false)

    -- Old character-only choices have no account row to migrate.
    character = { levels = "automatic", buffs = false }
    E, S = load(nil, character)
    eq(character.mode, "automatic")
    eq(character.levels, true)
    eq(S.levels.mode, "automatic")
    eq(S.buffs.active, false)
end
