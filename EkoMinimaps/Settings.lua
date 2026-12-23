local _, M = ...
local E, L = EkoSystem, M.L
local read = M.read

M.guidance = L.guidance
M.options = {
    { key = "square", section = L.map, symbol = "compass", label = L.square, default = false,
        help = M.forever and L.squareHint or L.squareRetail },
    { key = "zoom", label = L.zoom, help = L.zoomHint, default = 0,
        choices = { { 0, E.L.no }, { 5, L.seconds:format(5) }, { 10, L.seconds:format(10) }, { 20, L.seconds:format(20) } } },
    { key = "buttons", section = L.addons, symbol = "sliders", label = L.addons, help = L.addonsHint, default = "show",
        choices = { { "show", L.always, help = L.addonsHint }, { "hover", L.hover, help = L.hoverHint },
            { "menu", L.menu, help = L.menuHint } } },
    { key = "header", section = L.reveal, symbol = "eye", label = L.header, help = L.headerHint, default = false },
}
if M.forever then
    table.insert(M.options, { key = "dial", label = L.dial, help = L.dialHint, default = false })
else
    table.insert(M.options, { key = "expansion", label = L.expansion, help = L.expansionHint, default = false })
end

-- Folder names of addons that change the same parts of the minimap.
local others = { "SexyMap", "BasicMinimap", "Leatrix_Plus", "HidingBar", "MinimapButtonButton", "MBB", "MinimapButtonForever",
    "ForeverSquareMinimap", "ForeverMinimap", "OpenMap_MiniMap", "EUIStandaloneMinimap", "Mappy" }

local blocked = CreateFrame("Frame")
blocked:SetScript("OnEvent", E.Diagnostics.Guard(M, "module", nil, function(_, _, source)
    if issecretvalue and issecretvalue(source) or source ~= M.name then return end
    M.blocked = true
    M:Disable()
    E.Redraw()
end))

function M:Disable()
    blocked:UnregisterAllEvents()
    for _, feature in ipairs(self.features) do
        E.Diagnostics.Call(self.name, feature.key, "Disable", feature.stop)
    end
end

function M:Apply(settings)
    if self.blocked then return self:Disable() end
    self.settings = settings
    for _, feature in ipairs(self.features) do
        if not feature.failed and not E.Diagnostics.Call(self.name, feature.key, "Apply", feature.apply, settings[feature.key]) then
            E.Diagnostics.Call(self.name, feature.key, "Disable", M.fail, feature)
        end
    end
    E.Listen(blocked, "ADDON_ACTION_BLOCKED")
    E.Listen(blocked, "ADDON_ACTION_FORBIDDEN")
end

local supported = {
    square = function() return M.shape.supported() end,
    zoom = function() return M.zoom.supported() end,
    buttons = function() return M.buttons.supported() end,
    header = function() return M.hoverSupported(M.header) end,
    dial = function() return M.hoverSupported(M.extra) end,
    expansion = function() return M.hoverSupported(M.extra) end,
}

function M:Hint()
    if self.blocked then return E.L.unavailable end
    local using, failed = false, {}
    for _, feature in ipairs(self.features) do failed[feature.key] = feature.failed end
    for _, option in ipairs(self.options) do
        if E.Profiles.option(E.db, E.context, self.name, option) ~= option.default then
            using = true
            if failed[option.key] or not supported[option.key]() then
                return option.label .. "   /   " .. E.L.unavailable
            end
        end
    end
    if self.shape.wanted then
        local owner = self.shape.conflict()
        if owner then return L.shapeConflict:format(owner == true and L.other or owner) end
        if self.shape.rotating() then return L.rotating end
    end
    local loaded = {}
    for _, name in ipairs(using and others or {}) do
        if read(C_AddOns and C_AddOns.IsAddOnLoaded, name) then loaded[#loaded+1] = name end
    end
    if #loaded > 0 then return L.conflict:format(table.concat(loaded, ", ")) end
    return self.guidance
end

E.Register(M)
