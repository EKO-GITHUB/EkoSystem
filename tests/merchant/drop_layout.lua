local drag = dofile("tests/merchant/fixtures/drag.lua")

return function(newClient, eq, forever)
    local s = newClient()
    drag(s)
    local g = s.env
    local host = g.ContainerFrameCombinedBags
    local ring = s.keyring()
    local bag = s.separateBag(1)
    s.addBag(0, 10)
    s.addBag(1, 2, nil, bag)
    if not forever then
        s.addBag(5, 2)
        s.contents[5][1], s.slots[1] = s.item(1, 901, 3, 10), nil
    end
    s.item(2, 902, 1, 10)
    g.EkoUIDB = { values = { account = { account = {
        EkoBags = { sort = false, empty = "summary" }, EkoMerchant = { quick = true },
    } } } }
    local E, B, M = s.load()
    s.fire("PLAYER_LOGIN")
    g.UIParent:SetSize(1280, 720)
    g.ContainerFrame_GenerateFrame(host)
    s.tick()
    local sell, keep = s.button(M.L.dropJunk), s.button(M.L.dropKeep)
    local panel = sell:GetParent()
    local reset = s.button(M.L.reset)
    local function lower(frame, onRight)
        local factor = frame:GetEffectiveScale() / g.UIParent:GetEffectiveScale()
        eq(reset:IsVisible(), true)
        eq(reset.point[5]-reset:GetHeight(), frame:GetBottom()*factor)
        if onRight then
            eq(reset.point[4], frame:GetRight()*factor+4)
        else
            eq(reset.point[4]+reset:GetWidth()+4, frame:GetLeft()*factor)
        end
    end
    lower(host)
    eq(panel.point[4]+panel:GetWidth()+4, host:GetLeft())
    eq(panel.point[5], host:GetTop())
    if not forever then
        s.pick(5, 1)
        s.tick()
        keep.handlers.OnReceiveDrag(keep)
        eq(s.held, nil)
        eq(M.Rules.get(901), "keep")
        s.tick()
    end
    s.pick(0, 2)
    s.tick()
    sell.handlers.OnReceiveDrag(sell)
    eq(M.Rules.get(902), "sell")
    s.tick()
    s.pick(0, 2)
    s.tick()
    reset.handlers.OnReceiveDrag(reset)
    eq(M.Rules.get(902), nil)
    s.tick()
    -- Follow a real EkoBags header drag without a permanent OnUpdate.
    local header = B.View.panel.header
    local x, y = host:GetLeft()+10, host:GetTop()-10
    g.GetCursorPosition = function() return x*0.75, y*0.75 end
    header.handlers.OnDragStart(header)
    x, y = 10, 620
    header.handlers.OnUpdate(header)
    eq(panel.point[4], host:GetRight()+4)
    eq(panel.point[5], 630)
    lower(host, true)
    header.handlers.OnDragStop(header)
    s.tick()
    eq(panel.handlers.OnUpdate, nil)
    E.Edit(B, "account", "columns", 12)
    s.tick()
    eq(panel.point[4], host:GetRight()+4)
    lower(host, true)
    eq(s.sorts, 0)
    g.CloseAllBags()
    s.tick()
    eq(panel:IsVisible(), false)
    eq(reset:IsVisible(), false)
    B:Disable()

    -- A lone keyring cannot activate the buttons. With several windows open
    -- the pair stays clear of the entire native stack and is reused on close.
    ring:SetSize(160, 240)
    ring:Show()
    eq(panel:IsVisible(), false)
    ring:Hide()
    g.ContainerFrame_GenerateFrame(host)
    bag:SetPoint("TOPLEFT", g.UIParent, "TOPLEFT", 620, -40)
    bag:SetSize(200, 320)
    bag:Show()
    eq(s.button(M.L.dropJunk), sell)
    eq(panel.point[4]+panel:GetWidth()+4, 620)
    eq(panel.point[5], 680)
    lower(host)
    bag:SetPoint("TOPLEFT", g.UIParent, "TOPLEFT", 620, -540)
    bag:SetSize(200, 120)
    eq(panel.point[4]+panel:GetWidth()+4, host:GetLeft())
    eq(panel.point[5], host:GetTop())
    lower(bag)
    bag:SetPoint("TOPLEFT", g.UIParent, "TOPLEFT", 540, -540)
    lower(bag)
    bag:Hide()
    lower(host)
    eq(panel.point[4]+panel:GetWidth()+4, host:GetLeft())
    host:SetScale(0.75)
    eq(panel.point[4]+panel:GetWidth()+4, host:GetLeft()*0.75)
    lower(host)
    host:SetScale(1)
    host:SetSize(1240, 380)
    host:SetPoint("TOPLEFT", g.UIParent, "TOPLEFT", 20, -120)
    eq(panel.point[5]-panel:GetHeight(), host:GetTop()+4)
    eq(reset.point[5], host:GetBottom()-4)
    host:SetPoint("TOPLEFT", g.UIParent, "TOPLEFT", 20, 0)
    eq(panel.point[5], host:GetBottom()-4)
    eq(reset.point[5], host:GetBottom()-4)
    eq(reset.point[4], panel.point[4]+panel:GetWidth()+4)
    host:SetSize(1240, 710)
    eq(panel:IsVisible(), false)
    eq(reset:IsVisible(), false)
    -- If the bag is too short to fit all three down one side, the two
    -- independent controls must leave a gap even at a screen corner.
    host:SetSize(430, 80)
    host:SetPoint("TOPLEFT", g.UIParent, "TOPLEFT", 840, -640)
    eq(reset:IsVisible(), true)
    eq(reset.point[5]-reset:GetHeight(), host:GetTop()+4)
    host:SetSize(430, 200)
    g.UpdateContainerFrameAnchors()
    eq(panel:IsVisible(), true)
    host.restricted = true
    s.fire("UI_SCALE_CHANGED")
    eq(panel:IsVisible(), false)
    eq(reset:IsVisible(), false)
    host.restricted = false
    g.UIParent:SetSize(1920, 1080)
    s.fire("DISPLAY_SIZE_CHANGED")
    eq(s.button(M.L.dropKeep), keep)
    lower(host)
    eq(panel.point[4]+panel:GetWidth()+4, host:GetLeft())
    eq(#s.errors, 0)
    eq(#s.sold, 0)
end
