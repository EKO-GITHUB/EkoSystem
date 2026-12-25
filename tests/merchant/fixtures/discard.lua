local drag = dofile("tests/merchant/fixtures/drag.lua")
local guids = dofile("tests/bags/fixtures/item_guids.lua")

return function(newClient, mode, prepare)
    local s = newClient()
    local g = s.env
    drag(s)
    guids(s)
    local host = mode == "separate" and s.separateBag(0) or g.ContainerFrameCombinedBags
    s.keyring()
    s.addBag(-1, 4)
    s.addBag(0, 3, 1, host)
    s.addBag(1, 2, nil, mode == "separate" and s.separateBag(1) or host)
    s.addBag(2, 1, nil, mode == "separate" and s.separateBag(2) or host)
    s.addBag(3, 2, nil, mode == "separate" and s.separateBag(3) or host)
    if g.ContainerFrame6 then s.addBag(5, 8) end

    local serial = 0
    function s.put(bag, slot, id, count, value)
        local old = s.slots[slot]
        local item = s.item(slot, id, count, value)
        s.slots[slot] = old
        s.contents[bag][slot] = item
        serial = serial+1
        item.guid, item.itemName = "Item-" .. serial, "Gray " .. id
        return item
    end
    s.put(0, 1, 101, 2, 50)
    s.put(0, 2, 102, 1, 90)
    s.put(0, 3, 103, 1, 1).quest = true
    s.put(1, 1, 104, 1, 8)
    s.put(1, 2, 105, 1, 8)
    s.put(2, 1, 106, 1, 2)
    s.put(3, 1, 107, 1, 1)
    s.excluded[2] = true
    s.families = { [3] = 4 }
    g.C_Container.GetContainerNumFreeSlots = function(bag)
        local free = 0
        for slot = 1, s.sizes[bag] do
            if not s.contents[bag][slot] then free = free+1 end
        end
        return free, s.families[bag] or 0
    end
    local info = g.C_Item.GetItemInfo
    g.C_Item.GetItemInfo = function(link)
        local name = s.names and s.names[link] or "Gray " .. link:match("%d+")
        return name, select(2, info(link))
    end
    g.C_Item.CanBeRefunded = function(loc) return s.contents[loc.bag][loc.slot].refund or false end
    g.C_Container.IsBattlePayItem = function(bag, slot) return s.contents[bag][slot].store or false end
    g.StaticPopup_IsAnyDialogShown = function() return s.popup or false end
    g.IsMouseButtonDown = function(button) return button == "LeftButton" and s.down end
    g.GetMoneyString = function(value, icons)
        assert(icons == true)
        return "coins(" .. value .. ")"
    end
    s.merchant, s.combat = false, false
    s.requests = {}
    g.C_Item.DeleteItem = function(guid)
        s.requests[#s.requests+1] = guid
        if s.onRequest then s.onRequest(guid) end
    end
    g.EkoUIDB = { values = { account = { account = { EkoBags = { sort = false } } } } }
    if prepare then prepare(s, g) end
    local omit
    if mode ~= "styled" then omit = "EkoBags" end
    local E, _, M = s.load(false, omit)
    s.fire("PLAYER_LOGIN")
    g.ContainerFrame_GenerateFrame(host)
    s.tick()
    function s.preview()
        local button = M.Discard.button
        assert(button and button:IsVisible())
        button.handlers.OnClick(button, "LeftButton", false)
        return g.EkoMerchantsDiscard
    end
    function s.confirm()
        local button = g.EkoMerchantsDiscard.confirm
        s.down = true
        s.mouseDown(button)
        s.down = false
        button.handlers.OnClick(button, "LeftButton", false)
    end
    return s, g, E, M, host
end
