local _, M = ...
local E = EkoSystem
local W, read, available = E.Widgets, M.read, M.available
local S = M.feature("square")
M.shape = S

-- Forever sets this mask atlas itself. Retail's Lua and XML never name the
-- default, so use the round mask of Blizzard's own hybrid minimap.
local portrait = [[Interface\CharacterFrame\TempPortraitAlphaMask]]
local round = M.forever and "ui-hud-minimap-frame-generic-mask" or portrait
local rings = { "MinimapCompassTexture", "MinimapCompassTextureUnderlay" }

-- LibDBIcon and other addons ask this global function for the shape.
local function square() return "SQUARE" end

local function maskable()
    return available(Minimap) and type(Minimap.SetMaskTexture) == "function"
end

function S.rotating()
    return read(C_CVar and C_CVar.GetCVarBool, "rotateMinimap")
end

function S.supported()
    return maskable() and S.rotating() ~= nil
end

-- Return the addon that already describes the shape, or true if unknown.
function S.conflict()
    if S.taken then return true end
    local current = GetMinimapShape
    if current == nil or current == square then return end
    local _, by = read(issecurevariable, _G, "GetMinimapShape")
    return type(by) == "string" and by ~= "" and by or true
end

local function setMask(asset)
    S.writing = true
    local ok, err = pcall(Minimap.SetMaskTexture, Minimap, asset)
    S.writing = nil
    if not ok then error(err, 0) end
end

-- Loaded on demand for areas drawn from the world map. Blizzard's setter
-- reapplies the mask to its map tiles.
local function hybrid(on)
    local map = HybridMinimap
    if S.hybrid == on or not available(map) or not available(map.CircleMask) or not available(map.MapCanvas) then return end
    if not on and not S.hybrid then return end
    map.MapCanvas:SetUseMaskTexture(false)
    W.SetMask(map.CircleMask, on and W.solid or portrait, on and "CLAMP" or "CLAMPTOBLACKADDITIVE")
    map.MapCanvas:SetUseMaskTexture(true)
    S.hybrid = on
end

-- One silver unit touches the map with one ink unit outside it.
local function edge()
    local frame = CreateFrame("Frame", nil, Minimap)
    frame:SetAllPoints()
    frame:EnableMouse(false)
    for i, color in ipairs({ W.accent, W.ink }) do
        local function line(from, first, x1, y1, to, second, x2, y2)
            local part = W.Block(frame, 0, 0, 1, 1, color)
            part:ClearAllPoints()
            part:SetPoint(from, frame, first, x1, y1)
            part:SetPoint(to, frame, second, x2, y2)
        end
        line("BOTTOMLEFT", "TOPLEFT", -i, i-1, "BOTTOMRIGHT", "TOPRIGHT", i, i-1)
        line("TOPLEFT", "BOTTOMLEFT", -i, 1-i, "TOPRIGHT", "BOTTOMRIGHT", i, 1-i)
        line("TOPRIGHT", "TOPLEFT", 1-i, i-1, "BOTTOMRIGHT", "BOTTOMLEFT", 1-i, 1-i)
        line("TOPLEFT", "TOPRIGHT", i-1, i-1, "BOTTOMLEFT", "BOTTOMRIGHT", i-1, 1-i)
    end
    return frame
end

local function release()
    if not S.on then return end
    S.on = false
    if GetMinimapShape == square then _G.GetMinimapShape = nil end
    -- Another addon's newer mask stays.
    if not S.taken and maskable() then setMask(round) end
    for _, name in ipairs(rings) do M.release(_G[name]) end
    if S.edge then S.edge:Hide() end
    hybrid(false)
    M.placeButtons()
end

-- Blizzard puts its round mask back whenever rotation changes on Forever.
-- Any other mask after ours means another addon draws the shape now.
local function masked(_, asset)
    if S.writing or not S.on then return end
    if issecretvalue and issecretvalue(asset) or type(asset) ~= "string" or asset:lower() ~= round:lower() then
        S.taken = true
        release()
        E.Redraw()
        return
    end
    S.update()
    if S.on then setMask(W.solid) end
end

function S.update()
    if not S.wanted or not S.supported() or S.conflict() or S.rotating() then return release() end
    if not S.hooked then
        S.hooked = true
        hooksecurefunc(Minimap, "SetMaskTexture", M.guard(S, "SetMaskTexture", masked))
    end
    if not S.on then
        S.on = true
        _G.GetMinimapShape = square
        setMask(W.solid)
        S.edge = S.edge or edge()
        S.edge:Show()
        M.placeButtons()
    end
    for _, name in ipairs(rings) do M.hide(_G[name]) end
    hybrid(true)
end

function S.apply(on)
    if on ~= true then return S.stop() end
    S.wanted = true
    M.listen(S, { "ADDON_LOADED", "PLAYER_ENTERING_WORLD", "LOADING_SCREEN_DISABLED", "CVAR_UPDATE" }, function(_, event, name)
        if event == "CVAR_UPDATE" and (issecretvalue and issecretvalue(name) or name ~= "rotateMinimap") then return end
        local on = S.on
        S.update()
        if S.on ~= on then E.Redraw() end
    end)
    S.update()
end

function S.stop()
    S.wanted = nil
    if S.events then S.events:UnregisterAllEvents() end
    release()
    S.taken = nil
end
