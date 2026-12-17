return function(s)
    local g = s.env
    g.ItemLocation = { CreateEmpty = function()
        return {
            SetBagAndSlot = function(self, bag, slot) self.bag, self.slot = bag, slot end,
            IsValid = function(self) return g.C_Item.DoesItemExist(self) end,
        }
    end }
    g.C_Item.DoesItemExist = function(loc) return not s.invalid and s.contents[loc.bag][loc.slot] ~= nil end
    g.C_Item.GetItemGUID = function(loc)
        assert(g.C_Item.DoesItemExist(loc))
        return s.contents[loc.bag][loc.slot].guid
    end
end
