return function(s, forever)
    local env = s.env
    s.slots, s.prices, s.excluded, s.sold, s.sorts = {}, {}, {}, {}, 0

    s.combined, s.savedCombined = false, false
    s.setCombined, s.removeCombined = 0, 0
    local function combined(key)
        assert(key == "combinedBags")
        return s.tempCombined or s.savedCombined
    end
    -- Blizzard handles USE_COMBINED_BAGS_CHANGED before addon listeners.
    local function applyCombined(key)
        s.combined = combined(key)
        s.fire("USE_COMBINED_BAGS_CHANGED", s.combined)
    end
    env.C_CVar = {
        GetCVarBool = combined,
        GetCVarInfo = function(key)
            return combined(key) and "1" or "0", "0", false, true, false, false, false
        end,
        SetTempCVar = function(key, value)
            assert(key == "combinedBags" and value == "1" and not s.combat)
            s.setCombined, s.tempCombined = s.setCombined + 1, true
            applyCombined(key)
        end,
        RemoveTempCVar = function(key)
            assert(key == "combinedBags" and not s.combat)
            s.removeCombined, s.tempCombined = s.removeCombined + 1, nil
            applyCombined(key)
        end,
    }
    env.ContainerFrameSettingsManager = {
        IsUsingCombinedBags = function() return s.combined end,
        OnCombinedBagSettingChanged = function(_, enabled)
            s.managerWritten, s.combined = true, enabled
        end,
    }
    env.Enum.PlayerInteractionType = { Merchant = 5 }
    env.Enum.BagSlotFlags = { DisableAutoSort = 1,
        ClassEquipment = 2, ClassConsumables = 4, ClassProfessionGoods = 8, ClassJunk = 16,
        ClassQuestItems = 32, ExcludeJunkSell = 64, ClassReagents = 128, ExpansionCurrent = 256 }
    env.Enum.ItemClass = { Questitem = 12 }
    env.Constants = { InventoryConstants = { NumBagSlots = 4, NumReagentBagSlots = forever and 0 or 1 } }
    env.C_PlayerInteractionManager = { IsInteractingWithNpcOfType = function() return s.merchant end }

    s.contents, s.sizes, s.gear = { [0] = s.slots }, { [0] = 24 }, {}
    s.bagNames, s.bagIcons = {}, { [0] = "backpack", [-1] = "keyring", [5] = 505 }
    env.C_Container = {
        GetBagName = function(id) return s.bagNames[id] end,
        GetContainerNumSlots = function(bag) return s.sizes[bag] or 0 end,
        GetContainerNumFreeSlots = function() return 0 end,
        GetBackpackSellJunkDisabled = function() return s.excluded[0] or false end,
        GetBagSlotFlag = function(bag) return s.excluded[bag] or false end,
        GetContainerItemInfo = function(bag, slot) return s.contents[bag] and s.contents[bag][slot] end,
        GetContainerItemID = function(bag, slot)
            local item = s.contents[bag] and s.contents[bag][slot]
            return item and item.itemID
        end,
        GetContainerItemQuestInfo = function(bag, slot)
            return { isQuestItem = s.contents[bag][slot].quest or false, isActive = false }
        end,
        GetContainerItemPurchaseInfo = function(bag, slot, equipped)
            assert(equipped == false)
            return s.contents[bag][slot].purchase
        end,
        SortBags = function() s.sorts = s.sorts+1 end,
        UseContainerItem = function(bag, slot)
            assert(s.merchant and env.MerchantFrame:IsVisible() and not s.combat)
            s.sold[#s.sold+1] = s.contents[bag][slot].itemID
            s.contents[bag][slot] = nil
            if s.afterSale then s.afterSale() end
        end,
    }

    s.quality, s.classes = {}, {}
    env.C_Item = { GetItemIconByID = function(id) return id + 1000 end, GetItemInfo = function(link)
        if type(link) == "number" then link = "item:" .. link end
        if s.prices[link] then return link, link, s.quality[link] or 0, nil, nil, nil, nil, nil,
            s.gear[link] and "INVTYPE_HEAD" or "", nil, s.prices[link], s.classes[link] or 15 end
    end }
    function s.item(slot, id, count, value)
        local link = "item:" .. id
        s.slots[slot] = { itemID = id, stackCount = count, hyperlink = link, quality = 0,
            iconFileID = id + 1000, isLocked = false, hasNoValue = false, hasLoot = false }
        s.prices[link] = value
        return s.slots[slot]
    end
end
