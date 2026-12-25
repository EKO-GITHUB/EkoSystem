local settings = "EKOSYSTEM_SETTINGS"
local review = "EKOMERCHANTS_REVIEW"
local junk = "EKOMERCHANTS_TOGGLE_JUNK"

return function(newClient, eq)
    local core = newClient()
    local E = core.load(true)
    local g = core.env
    eq(next(core.actions), settings)
    eq(next(core.actions, settings), nil)
    eq(g.BINDING_HEADER_EKOSYSTEM, "EkoSystem")
    eq(g.BINDING_NAME_EKOSYSTEM_SETTINGS, E.L.bindSettings)
    eq(g.BINDING_NAME_EKOMERCHANTS_REVIEW, nil)
    eq(g.BINDING_NAME_EKOMERCHANTS_TOGGLE_JUNK, nil)
    eq(next(core.bindings), nil)
    core.bindings.K, core.bindings.R = settings, review
    core.key("K")
    eq(g.EkoSystemOptions, nil)
    core.fire("PLAYER_LOGIN")
    core.key("R")
    eq(g.EkoMerchantsReview, nil)
    core.key("K")
    eq(g.EkoSystemOptions.empty:IsVisible(), true)
    core.key("K")
    eq(g.EkoSystemOptions:IsShown(), false)
    eq(#core.errors, 0)

    local s = newClient()
    g = s.env
    local writes = 0
    local function write() writes = writes+1 end
    g.SetBinding, g.SetBindingClick, g.SaveBindings, g.LoadBindings = write, write, write, write
    g.SetOverrideBinding, g.SetOverrideBindingClick, g.ClearOverrideBindings = write, write, write
    local account, character = { junkKey = "J" }, { junkKey = "CTRL-J" }
    g.EkoUIDB = { values = {
        account = { account = { EkoMerchants = account } },
        character = { ["Player-1"] = { EkoMerchants = character } },
    } }
    local button = s.addBag(0, 1)[1]
    s.item(1, 21, 1, 7)
    s.bindings.B = "OPENALLBAGS"
    local suite, _, M = s.load(false, "EkoBags")
    local labels = { [settings] = suite.L.bindSettings, [review] = M.L.bindReview, [junk] = M.L.bindJunk }
    local count = 0
    for name, action in pairs(s.actions) do
        count = count+1
        eq(action.category, "BINDING_HEADER_EKOSYSTEM")
        eq(g[action.category], "EkoSystem")
        eq(type(labels[name]), "string")
        eq(g["BINDING_NAME_" .. name], labels[name])
    end
    eq(count, 3)
    s.fire("PLAYER_LOGIN")
    g.ContainerFrameCombinedBags:Show()
    g.ContainerFrameCombinedBags:UpdateItems()
    s.mouseFocus = button
    eq(M.settings.junkKey, nil)
    for _, opt in ipairs(M.options) do eq(opt.key == "junkKey", false) end
    for _, frame in ipairs(s.frames) do
        assert(not frame.handlers.OnKeyDown and not frame.handlers.OnKeyUp, "unexpected keyboard listener")
    end
    s.key("J")
    s.key("CTRL-J")
    eq(g.EkoBagsDB, nil)
    eq(#s.messages, 0)

    -- Simulate player assignments in WoW. An override wins, and bindings
    -- continue to work after reset and Undo, independently of old profiles.
    s.bindings.K, s.bindings.R, s.bindings.J = settings, review, junk
    local function blocked()
        s.key("K")
        s.key("R")
        s.key("J")
        eq(g.EkoSystemOptions, nil)
        eq(g.EkoMerchantsReview, nil)
        eq(g.EkoBagsDB, nil)
        eq(#s.messages, 0)
    end
    s.combat = true
    blocked()
    s.combat, s.typing = false, g.BagItemSearchBox
    blocked()
    local hidden = {}
    g.issecretvalue = function(value) return value == hidden end
    s.typing = hidden
    blocked()
    s.typing, s.combat = nil, hidden
    blocked()
    s.combat = false
    local focus = g.GetCurrentKeyBoardFocus
    g.GetCurrentKeyBoardFocus = nil
    blocked()
    g.GetCurrentKeyBoardFocus = focus
    s.overrides.J = "CLICK Other"
    s.key("J")
    eq(g.EkoBagsDB, nil)
    s.overrides.J = nil
    s.key("J")
    eq(M.Rules.get(21), "keep")
    eq(#s.messages, 1)
    s.key("R")
    eq(g.EkoMerchantsReview.bags.selected, true)
    eq(M.Merchant.active, false)
    eq(M.settings.quick, false)
    eq(M.settings.junk, false)
    s.key("K")
    eq(g.EkoSystemOptions:IsShown(), true)
    g.EkoSystemOptions.search:SetText("CTRL-J")
    eq(g.EkoSystemOptions.resultTitle.text, suite.L.noResults)
    s.key("K")
    g.SlashCmdList.EKOSYSTEM("reset all")
    eq(g.EkoMerchantsReview:IsShown(), false)
    eq(s.bindings.J, junk)
    suite.Undo()
    eq(g.EkoUIDB.values.account.account.EkoMerchants.junkKey, "J")
    eq(g.EkoUIDB.values.character["Player-1"].EkoMerchants.junkKey, "CTRL-J")
    eq(M.settings.junkKey, nil)
    s.key("CTRL-J")
    eq(M.Rules.get(21), "keep")
    s.key("J")
    eq(M.Rules.get(21), "sell")
    s.bindings.J = nil
    s.key("J")
    eq(M.Rules.get(21), "sell")

    s.bindings.J = junk
    M.failed = true
    s.key("J")
    s.key("R")
    eq(M.Rules.get(21), "sell")
    eq(g.EkoMerchantsReview:IsShown(), false)
    M.failed = nil
    M:Disable()
    s.key("J")
    s.key("R")
    eq(M.Rules.get(21), "sell")
    eq(g.EkoMerchantsReview:IsShown(), false)
    s.key("K")
    eq(g.EkoSystemOptions:IsShown(), true)
    eq(s.bindings.B, "OPENALLBAGS")
    eq(writes, 0)
    eq(#s.sold, 0)
    eq(#s.errors, 0)
end
