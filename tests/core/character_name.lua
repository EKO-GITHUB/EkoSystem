return function(newClient, eq, forever)
    local s = newClient()
    local g = s.env
    g.UnitName = function() return "Bank", "Auctions" end
    local core = s.load(true)
    s.fire("PLAYER_LOGIN")
    local expected = forever and "Bank Auctions" or "Bank"
    eq(core.context.labels.character, expected)
    g.NameUtil = { GetFullNameWithoutRealm = function(first, second) return first .. " " .. second end }
    eq(core.Profiles.capture().labels.character, expected)
    core.Toggle()
    eq(g.EkoSystemOptions.client.text:find(expected, 1, true) ~= nil, true)
    eq(core.context.keys.character, "Player-1")
    g.issecretvalue = function(value) return value == "Auctions" end
    eq(core.Profiles.capture().labels.character, nil)
end
