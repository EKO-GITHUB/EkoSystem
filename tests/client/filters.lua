return function(s)
    local env = s.env
    function s.bagFilters()
        s.bagFlags, s.assignments, s.specialty, s.bagGUIDs = {}, {}, {}, {}
        env.BAG_FILTER_LABELS = { [2] = "Equipment", [4] = "Consumables", [8] = "Trade Goods",
            [16] = "Junk", [32] = "Quest Items", [128] = "Reagents" }
        env.ContainerFrame_CanContainerUseFilterMenu = function(id)
            assert(id >= 1 and id <= 4)
            return not s.specialty[id]
        end
        env.C_Container.ContainerIDToInventoryID = function(id) return id + 20 end
        env.ItemLocation = { CreateFromEquipmentSlot = function(_, slot)
            return { bag = slot - 20, IsValid = env.C_Item.DoesItemExist }
        end }
        env.C_Item.DoesItemExist = function(location) return (s.sizes[location.bag] or 0) > 0 end
        env.C_Item.GetItemGUID = function(location) return s.bagGUIDs[location.bag] or "Bag-" .. location.bag end
        env.C_Container.GetBagSlotFlag = function(id, flag)
            if flag == 64 then return s.excluded[id] or false end
            assert(env.BAG_FILTER_LABELS[flag] and not s.specialty[id])
            return s.bagFlags[id] and s.bagFlags[id][flag] or false
        end
        env.C_Container.SetBagSlotFlag = function(id, flag, value)
            assert(not s.combat and env.ContainerFrame_CanContainerUseFilterMenu(id))
            assert(env.BAG_FILTER_LABELS[flag] and type(value) == "boolean")
            s.assignments[#s.assignments+1] = { id, flag, value }
            if s.onAssign then return s.onAssign(id, flag, value) end
            s.bagFlags[id] = s.bagFlags[id] or {}
            s.bagFlags[id][flag] = value
            s.fire("BAG_SLOT_FLAGS_UPDATED", id)
        end
        env.ContainerFrameSettingsManager.SetFilterFlag = function(_, id, flag, value)
            assert(value == env.C_Container.GetBagSlotFlag(id, flag))
            s.lastFilter = { id, flag, value }
        end
    end
end
