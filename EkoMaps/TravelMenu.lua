local _, M = ...
local E, L = EkoSystem, M.L
local W = E.Widgets

-- Each category can have its own explicit Character choice, including Off.
local function choice(option)
    local value, source = E.Profiles.option(E.db, E.context, M.name, option)
    return value == true, source == "character" and source or "account"
end

function M.travelMenu(root, gear)
    local options = M.subpage.options
    -- Keep menu text at the player's UI scale even on a shrunken map.
    local menu = CreateFrame("Frame", "EkoMapsTravelMenu", UIParent)
    menu:Hide()
    menu:SetFrameStrata("DIALOG")
    menu:SetClampedToScreen(true)
    menu:EnableMouse(true)
    W.Fill(menu, W.ink)
    table.insert(UISpecialFrames, "EkoMapsTravelMenu")

    local button = W.Action(root, 0, 0, 40, 24, "compass", nil, function(self)
        if not M.editable() then return end
        W.HideTooltip(self)
        menu:SetShown(not menu:IsShown())
    end, "ghost")
    button:ClearAllPoints()
    button:SetPoint("TOPRIGHT", gear, "TOPLEFT", -2, 0)
    button.glyph:ClearAllPoints()
    button.glyph:SetPoint("TOPLEFT", 3, -2)
    button.arrow = W.Glyph(button, 23, 5, 14, "down")
    button.menu, button.nav = menu, true
    button:HookScript("OnEnter", function(self)
        if not menu:IsVisible() then W.ShowTooltip(self, L.worldIcons, L.travelHint) end
    end)
    button:HookScript("OnLeave", W.HideTooltip)
    button:HookScript("OnHide", function(self)
        W.HideTooltip(self)
        menu:Hide()
    end)
    menu:SetPoint("TOPRIGHT", button, "BOTTOMRIGHT", 0, -2)

    menu.rows = {}
    local inside = { [menu] = true, [button] = true }
    local y = 6
    for i, option in ipairs(options) do
        if option.section then
            if i > 1 then y = y+6 end
            W.Section(menu, 14, y, 300, option.symbol, option.section)
            y = y+36
        end
        local indent = option.parent and 20 or 0
        local row = W.Action(menu, 6+indent, y, 316-indent, 36, option.rowSymbol, option.label, function()
            if not M.editable() or (option.parent and not choice(option.parent)) then return end
            local enabled, scope = choice(option)
            E.Edit(M, scope, option.key, not enabled)
        end, "item", W.accent)
        row.nav = true
        row.label:ClearAllPoints()
        row.label:SetPoint("TOPLEFT", 40, 0)
        row.label:SetSize(240-indent, 36)
        row.label:SetJustifyH("LEFT")
        W.SetFittedText(row.label, option.label)
        row.check = W.Glyph(row, 286-indent, 8, 20, "check")
        row:HookScript("OnEnter", function(self)
            local _, scope = choice(option)
            W.ShowTooltip(self, option.label, E.L[scope])
        end)
        row:HookScript("OnLeave", W.HideTooltip)
        row:HookScript("OnHide", W.HideTooltip)
        menu.rows[i], inside[row] = row, true
        y = y+38
    end
    menu:SetSize(328, y+4)

    function button:Refresh()
        if not menu:IsVisible() then return end
        for i, row in ipairs(menu.rows) do
            local enabled = choice(options[i])
            local parent = options[i].parent
            row:SetState(enabled, not parent or choice(parent))
            row.check:SetShown(enabled)
        end
    end
    menu:SetScript("OnShow", function(self)
        button:SetState(true)
        W.SetGlyph(button.arrow, "up")
        button:Refresh()
        E.Listen(self, "GLOBAL_MOUSE_DOWN")
    end)
    menu:SetScript("OnEvent", function(self)
        local foci = M.read(GetMouseFoci)
        if not M.table(foci) or M.secret(foci[1]) or not inside[foci[1]] then self:Hide() end
    end)
    menu:SetScript("OnHide", function(self)
        self:UnregisterAllEvents()
        button:SetState(false)
        W.SetGlyph(button.arrow, "down")
        if not M.worldEnabled and not InCombatLockdown() then M.refresh() end
    end)
    return button
end
