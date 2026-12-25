return function(newClient, settings)
    local s = newClient()
    local g = s.env
    g.EkoUIDB = { values = { account = { account = { EkoMerchants = settings or { quick = true } } } } }
    local core, _, merchant = s.load(false, "EkoBags")
    s.fire("PLAYER_LOGIN")
    s.merchant = true
    return s, g, core, merchant
end
