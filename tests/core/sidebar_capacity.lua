-- Twelve modules fit whatever mix of loaded, unloaded and missing ones.
return function(newClient, eq)
    local shipped = { "EkoBags", "EkoMerchants", "EkoTools", "EkoMaps", "EkoSocial", "EkoMinimaps" }
    local lowest
    for active = 0, #shipped do
        for unloaded = 0, #shipped-active do
            local s = newClient()
            local E = s.load(true)
            for i = 1, active do s.loadAddon(shipped[i]) end
            s.env.C_AddOns.DoesAddOnExist = function(name)
                for i = 1, active+unloaded do if shipped[i] == name then return true end end
                return false
            end
            s.fire("PLAYER_LOGIN")
            E.Toggle()
            s.tick()
            local f = s.env.EkoSystemOptions
            eq(#f.entries, 12)
            for _, size in ipairs({ 12, 20 }) do
                E.Widgets.ApplyFont(nil, size)
                local top = select(2, f.generalTab:GetRect())
                for _, entry in ipairs(f.entries) do
                    local tab = f.tabs[entry.name]
                    local _, bottom, _, height = tab:GetRect()
                    eq(bottom+height <= top, true) -- Rows never overlap.
                    eq(tab.label:GetUnboundedStringWidth() <= tab.label:GetWidth(), true)
                    eq(tab.label:GetStringHeight() <= height, true)
                    top = bottom
                end
                local margin = top - select(2, f:GetRect())
                lowest = math.min(lowest or margin, margin)
                for i, label in pairs(f.statusLabels) do
                    eq(i <= 3 and label:GetStringHeight() <= 28, true)
                end
            end
        end
    end
    eq(lowest, 16)
end
