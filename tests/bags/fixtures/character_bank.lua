-- Install the bank on demand. Other scenarios continue to exercise clients
-- without bank APIs or an available bank interaction.
return function(s, forever)
    local g = s.env
    local c, frame = g.C_Container, g.BankFrame
    local types = g.Enum.PlayerInteractionType
    types.Banker, types.CharacterBanker, types.AccountBanker, types.GuildBanker = 8, 67, 68, 10
    g.Enum.BankType = { Character = 0, Guild = 1, Account = 2 }
    g.Enum.BagIndex = { Characterbanktab = -2, Accountbanktab = -3 }
    for i = 1, 9 do
        g.Enum.BagIndex["CharacterBankTab_" .. i] = 5+i
        g.Enum.BagIndex["AccountBankTab_" .. i] = 14+i
    end
    local state = { tabs = {}, count = 0, reads = 0, foreign = 0, bags = {} }
    function state.addTab(size)
        local id = 6+state.count
        state.count = state.count+1
        state.tabs[state.count] = { ID = id, bankType = 0 }
        state.bags[state.count] = size > 0
        s.sizes[id], s.contents[id] = size, {}
        return s.contents[id]
    end
    function state.item(id, amount, name)
        return { itemID = id, itemName = name or "Item "..id, iconFileID = 10000+id,
            stackCount = amount or 1, isLocked = false, hyperlink = "item:"..id }
    end
    local baseSlots, baseFree = c.GetContainerNumSlots, c.GetContainerNumFreeSlots
    function c.GetContainerNumSlots(id)
        if id >= 6 then state.reads = state.reads+1 end
        if id >= 15 then state.foreign = state.foreign+1 end
        return baseSlots(id)
    end
    function c.GetContainerNumFreeSlots(id)
        if id < 6 then return baseFree(id) end
        local free = s.sizes[id]
        for _ in pairs(s.contents[id]) do free = free-1 end
        return free, 0
    end
    function frame:SetTab(kind) self.bankType = kind end
    function frame:GetActiveBankType() return self.bankType end
    g.C_PlayerInteractionManager.IsInteractingWithNpcOfType = function(kind)
        return state.interaction == kind
    end
    g.C_Bank = {
        CanViewBank = function(kind) return kind == 0 and not state.hidden end,
        CanUseBank = function(kind) return kind == 0 and not state.denied end,
        FetchBankLockedReason = function() return state.lock end,
        FetchNumPurchasedBankTabs = function(kind) assert(kind == 0) return state.count end,
        FetchPurchasedBankTabData = function(kind) assert(kind == 0) return state.tabs end,
        ShouldUsePlayerBagsInBank = function() return forever end,
    }
    g.ItemLocation = { CreateFromBagAndSlot = function(_, id, index)
        assert(id == -2 and index > 1)
        return { slot = index }
    end }
    g.C_Item.DoesItemExist = function(location) return state.bags[location.slot] end
    function state.open(kind, interaction)
        state.interaction = interaction or types.Banker
        frame:SetTab(kind or 0)
        frame:Show()
        s.fire("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", state.interaction)
        s.fire("BANKFRAME_OPENED")
    end
    function state.close()
        frame:Hide()
        s.fire("BANKFRAME_CLOSED")
        s.fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", state.interaction)
        state.interaction = nil
    end
    return state
end
