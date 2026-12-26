-- Every shipped settings page ends above the help strip or scrolls to its end.
local setupMap = dofile("tests/maps/map.lua")
local setupSocial = dofile("tests/social/client.lua")
local setupMinimaps = dofile("tests/minimaps/client.lua")

return function(newClient, eq, forever)
    local fixtures = { EkoMaps = setupMap, EkoSocial = setupSocial,
        EkoMinimaps = function(s) setupMinimaps(s, forever) end }
    local pages, scrolling = 0, {}
    for _, name in ipairs({ "EkoBags", "EkoMerchants", "EkoTools", "EkoMaps", "EkoSocial", "EkoMinimaps" }) do
        local s = newClient()
        if fixtures[name] then fixtures[name](s) end
        local E = s.load(true)
        s.loadAddon(name)
        s.fire("PLAYER_LOGIN")
        local module = E.modules[1]
        eq(module.name, name)
        local limit = E.Profiles.allows(name, "role") and 602 or 634
        for i, page in ipairs(E.Pages(module)) do
            E.OpenModule(module, i > 1 and page or nil)
            local f = s.env.EkoSystemOptions
            local rows = f.rows[i > 1 and page or name]
            eq(#rows, #page.options)
            local function bottom()
                local _, y = rows[#rows]:GetRect()
                local _, base, _, height = f:GetRect()
                return math.floor((base+height-y)*100+0.5)/100
            end
            eq(rows[#rows]:IsVisible(), true)
            eq(f.view:IsVisible(), bottom() > limit)
            if f.view:IsVisible() then
                for _ = 1, #rows do s.wheel(rows[1], -1) end
                eq(bottom(), limit)
                scrolling[#scrolling+1] = name
            end
            pages = pages+1
        end
        eq(#s.errors, 0)
    end
    eq(pages >= 8, true)
    eq(table.concat(scrolling, " "), "EkoMerchants")
end
