local native = dofile("tests/bags/fixtures/banks.lua")

return function(newClient, eq, forever)
    local s = newClient()
    local g = s.env
    local bank, panel, loadGuild = native(s, forever)
    local first, last = panel.pool[1], panel.pool[24]
    local carried = g.ContainerFrameCombinedBags
    s.addBag(0, 3)
    local E, B = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    E.Edit(B, "account", "slotSize", 120)
    local function unchanged()
        eq(bank.Background:GetAlpha(), 0.7)
        eq(first:GetScale(), 1)
        eq(first.point[4], first.native[4])
        eq(first:IsShown(), true)
    end

    -- The interaction can outlive a hidden frame or begin before a load.
    local types = g.Enum.PlayerInteractionType
    for _, kind in ipairs({ types.Banker, types.AccountBanker, types.CharacterBanker, types.GuildBanker }) do
        s.interaction = kind
        carried:Show()
        s.interaction = nil
        s.tick()
        eq(s.sorts, 0)
        carried:Hide()
        carried:Show()
        s.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", kind)
        s.tick()
        eq(s.sorts, 0)
        carried:Hide()
    end
    for _, event in ipairs({ "BANKFRAME_OPENED", "GUILDBANKFRAME_OPENED" }) do
        carried:Show()
        s.fire(event)
        s.tick()
        eq(s.sorts, 0)
        carried:Hide()
    end
    carried:Show()
    bank:Show()
    bank:Hide()
    s.tick()
    eq(s.sorts, 0)
    carried:Hide()

    s.combat = true
    bank:Show()
    unchanged()
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(first:GetScale(), 1.2)
    s.combat = true
    s.fire("PLAYER_REGEN_DISABLED")
    unchanged()
    local guild = loadGuild()
    guild:Show()
    eq(guild.RedMarbleBG:GetAlpha(), 1)
    s.combat = false
    s.fire("PLAYER_REGEN_ENABLED")
    eq(guild.RedMarbleBG:GetAlpha(), 0)
    guild:Hide()
    bank:Hide()
    unchanged()

    -- No partial skin, access to a forbidden widget or restricted lookup.
    local token = {}
    g.issecretvalue = function(value) return value == token end
    bank:Show()
    last.forbidden = true
    local probed
    last.GetBankTabID = function() probed = true error("forbidden") end
    E.Refresh()
    eq(probed, nil)
    unchanged()
    last.forbidden = false
    last.GetBankTabID = function(self) return self.tab end
    last.restricted = true
    E.Refresh()
    unchanged()
    last.restricted, last.Count.protected = false, true
    E.Refresh()
    unchanged()
    last.Count.protected = false
    last.GetPoint = function() return "TOPLEFT", panel, "TOPLEFT", token, 1 end
    E.Refresh()
    unchanged()
    last.GetPoint = nil
    last.slot = token
    E.Refresh()
    unchanged()
    last.slot = forever and 8 or 24
    panel.LockPrompt:Show()
    E.Refresh()
    unchanged()
    panel.LockPrompt:Hide()
    s.locked = 1
    E.Refresh()
    unchanged()
    s.locked, s.unavailable = nil, true
    E.Refresh()
    unchanged()
    s.unavailable = false
    local query = g.C_Bank.CanViewBank
    g.C_Bank.CanViewBank = nil
    E.Refresh()
    unchanged()
    g.C_Bank.CanViewBank = query

    -- Wait for a protected slot to become safe before reusing its snapshot.
    E.Refresh()
    eq(first:GetScale(), 1.2)
    first.protected = true
    bank:Hide()
    eq(first:GetScale(), 1.2)
    first.protected = false
    E.Refresh()
    unchanged()
    bank:Show()
    eq(first:GetScale(), 1.2)
    E.Edit(B, "account", "empty", "summary")
    eq(first:IsShown(), false)
    s.cursor = token
    s.fire("CURSOR_CHANGED")
    eq(first:IsShown(), true)
    s.cursor = nil
    s.fire("CURSOR_CHANGED")
    eq(first:IsShown(), false)
    E.Edit(B, "account", "empty", "slots")
    eq(first:IsShown(), true)
    bank:Hide()
    unchanged()

    -- Simulate a denied write that returns normally. The bank retires for
    -- this session without affecting a live guild bank or carried bags.
    bank:Show()
    eq(first:GetScale(), 1.2)
    local attempts = 0
    local setPoint = last.SetPoint
    function last:SetPoint(...)
        if attempts > 0 then return setPoint(self, ...) end
        attempts = attempts+1
        s.fire("ADDON_ACTION_BLOCKED", "EkoBags", "Frame:SetPoint()")
    end
    E.Edit(B, "account", "reverse", true)
    eq(attempts, 1)
    eq(last:GetNumPoints(), 1)
    eq(last.point[2], last.native[2])
    unchanged()
    E.Refresh()
    panel:RefreshAllItemsForSelectedTab()
    eq(attempts, 1)
    unchanged()
    bank:Hide()
    guild.view = token
    guild:Show()
    eq(guild.RedMarbleBG:GetAlpha(), 1)
    guild.view = true
    guild:Update()
    eq(guild.RedMarbleBG:GetAlpha(), 0)
    carried:Show()
    s.tick()
    eq(s.sorts, 0)
    eq(B.Inventory.sort(), false)
    carried:Hide()
    s.fire("ADDON_ACTION_FORBIDDEN", "EkoMerchants", "Frame:SetPoint()")
    eq(guild.RedMarbleBG:GetAlpha(), 0)
    s.fire("ADDON_ACTION_FORBIDDEN", "EkoBags", "Frame:SetScale()")
    guild:Update()
    eq(guild.RedMarbleBG:GetAlpha(), 1)
    guild:Hide()
    carried:Show()
    s.tick()
    eq(s.sorts, 1)
    eq(B.active, true)
    B:Disable()
    guild:Show()
    guild:Update()
    eq(guild.RedMarbleBG:GetAlpha(), 1)
    for _, f in ipairs(s.frames) do
        eq(f.events.BANKFRAME_OPENED, nil)
        eq(f.events.GUILDBANKFRAME_OPENED, nil)
    end
    eq(#s.errors, 0)
end
