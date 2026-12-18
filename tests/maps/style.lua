local setup = dofile("tests/maps/map.lua")

return function(newClient, eq)
    local s = newClient()
    local map = setup(s)
    local g = s.env
    local function child(parent, name, kind)
        local f = g.CreateFrame(kind or "Frame", nil, parent)
        parent[name] = f
        return f
    end
    local cluster = g.CreateFrame("Frame", "MinimapCluster", g.UIParent)
    local mini = child(child(cluster, "MinimapContainer"), "PlayerCoords")
    mini:SetAlpha(0.7)
    local border = child(map, "BorderFrame")
    local title = child(border, "TitleContainer")
    local text = child(title, "TitleText", "FontString")
    text:SetText("Cursor: 268.5 X, 106.4 Y  |  Player: 78.0 X, 44.7 Y")
    child(map, "TitleCanvasSpacerFrame")
    local nine = child(border, "NineSlice")
    nine:SetAlpha(0.6)
    child(border, "PortraitContainer")
    border.Bg = map:CreateTexture()
    local close = child(border, "CloseButton", "Button")
    local zoom = child(border, "MaximizeMinimizeFrame")
    child(zoom, "MaximizeButton", "Button")
    child(zoom, "MinimizeButton", "Button")
    local nav = child(map, "NavBar")
    local button = child(nav, "homeButton", "Button")
    local part = child(nav, "Zone", "Button")
    nav.navList = { button, part }
    child(button, "text", "FontString"):SetText("World")
    local name = child(part, "text", "FontString")
    name:SetText("Duskwood")
    part:SetSize(135, 30)
    child(part, "MenuArrowButton", "Button")
    part:SetEnabled(false)
    local log = child(child(child(map, "QuestLog"), "QuestsFrame"), "ScrollFrame")
    log.Background = log:CreateTexture()
    local search = child(log, "SearchBox", "EditBox")
    search.Left = search:CreateTexture()
    local coords = child(map, "Coords")
    map.overlayFrames = { coords }
    for _, key in ipairs({ "PlayerCoords", "CursorCoords", "CrosshairCoords" }) do child(coords, key) end
    child(map, "WorldMapTrackingOptionsButton", "Button")
    local nativeClicks = 0
    close:SetScript("OnClick", function() nativeClicks = nativeClicks+1 end)
    local handler = close.handlers.OnClick

    -- The stock fader overwrites alpha on *every* frame, even with its CVar off.
    local registered, predicate
    g.PlayerMovementFrameFader = {
        RemoveFrame = function(frame) assert(frame == map) registered = nil end,
        AddDeferredFrame = function(frame, low, high, duration, check)
            assert(frame == map and low == 0.5 and high == 1 and duration == 0.5)
            registered, predicate = true, check
        end,
    }
    map:SetScript("OnShow", function()
        map:OnMapChanged()
        registered = true
    end)
    map:SetScript("OnHide", function() registered = nil end)
    local E = s.load(true)
    local M = s.loadAddon("EkoMaps")
    s.loaded.Questie = true
    s.fire("PLAYER_LOGIN")
    local function change(name, value) E.Edit(M, "account", name, value) end
    change("minimap", true)
    eq(M.view, nil)
    eq(mini:GetAlpha(), 0)
    eq(M.mini:IsMouseEnabled(), false)
    change("coords", true)
    change("fade", true)
    eq(nine:GetAlpha(), 0.6)
    map:Show()
    local view = M.view
    eq(view.styled, true)
    eq(view.button:IsVisible(), true)
    eq(view.gear:IsVisible(), true)
    eq(view.eye:IsVisible(), true)
    eq(view.eye.point[5] > view.button.point[5], true)
    eq(view.title:GetText(), M.L.world)
    eq(view.numbers.here:GetText(), "10.0, 20.0")
    eq(view.numbers.there:GetText(), "12.5, 25.0")
    eq(view.info:IsVisible(), false)
    eq(view.headerCoords, true)
    eq(title:GetAlpha(), 0)
    eq(border.Bg:GetAlpha(), 0)
    eq(coords.PlayerCoords:GetAlpha(), 0)
    eq(coords.CursorCoords:GetAlpha(), 0)
    eq(coords.CrosshairCoords:GetAlpha(), 1)
    eq(log.Background:GetAlpha(), 0)
    eq(search.Left:GetAlpha(), 0)
    eq(close.handlers.OnClick, handler)
    eq(view.skin.faces[close]:IsMouseEnabled(), false)
    close.handlers.OnClick(close)
    eq(nativeClicks, 1)
    local face = view.skin.faces[part]
    eq(face.rule:IsShown(), true)
    eq(face.label:GetText(), "Duskwood")
    name:SetText("Elwynn Forest")
    map:OnMapChanged()
    eq(view.skin.faces[part], face)
    eq(face.label:GetText(), "Elwynn Forest")
    local frames = #s.frames
    E.Refresh()
    eq(#s.frames, frames)
    for i = 1, 3 do
        s.moving = true
        s.fire("PLAYER_STARTED_MOVING")
        if registered then map:SetAlpha(1) end
        eq(map:GetAlpha(), 0.45)
        s.moving = false
        s.fire("PLAYER_STOPPED_MOVING")
        eq(map:GetAlpha(), 1)
    end
    map.full = true
    map:SetSize(1280, 720)
    eq(registered, true)
    eq(type(predicate), "function")
    map.full = false
    map:SetSize(702, 534)
    eq(registered, nil)
    map:Hide()
    eq(registered, nil)
    eq(nine:GetAlpha(), 0.6)
    eq(coords.PlayerCoords:GetAlpha(), 1)
    map:Show()
    eq(registered, nil)
    change("fade", false)
    eq(registered, true)
    change("coords", false)
    eq(title:GetAlpha(), 1)
    eq(coords.CursorCoords:GetAlpha(), 1)
    eq(face:IsShown(), false)
    eq(search.Left:GetAlpha(), 1)
    eq(close.handlers.OnClick, handler)
    change("minimap", false)
    eq(mini:GetAlpha(), 0.7)
    border.protected = true
    change("coords", true)
    eq(view.styled, false)
    eq(nine:GetAlpha(), 0.6)
    border.protected = false
    E.Refresh()
    eq(nine:GetAlpha(), 0)
    nine:SetAlpha(0.4)
    M:Disable()
    eq(nine:GetAlpha(), 0.4)
    eq(coords.PlayerCoords:GetAlpha(), 1)
    eq(next(M.events.events), nil)
    eq(#E.Diagnostics.List(), 0)
end
