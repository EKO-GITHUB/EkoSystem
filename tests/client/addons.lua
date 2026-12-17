-- Each installed TOC receives its own private table, with a shared global environment.
local root = os.getenv("EKOSYSTEM_ADDONS_DIR")

return function(s)
    local env = s.env
    s.loaded = {}

    local versions = {}
    local function loadAddon(name)
        local dir = root and (root .. "/" .. name) or (name == "EkoSystem" and "." or name)
        local ns = {}
        for path in io.lines(dir .. "/" .. name .. ".toc") do
            path = path:gsub("\r", ""):gsub("\\", "/")
            versions[name] = versions[name] or path:match("^## Version: (.+)")
            if path:match("%.lua$") then
                local chunk = assert(loadfile(dir .. "/" .. path))
                setfenv(chunk, env)(name, ns)
            end
        end
        s.loaded[name] = true
        s.fire("ADDON_LOADED", name)
        return ns
    end

    function s.load(coreOnly, omit)
        local core = loadAddon("EkoSystem")
        if coreOnly then return core end
        local bags, merchant
        if omit ~= "EkoBags" then bags = loadAddon("EkoBags") end
        if omit ~= "EkoMerchant" then merchant = loadAddon("EkoMerchant") end
        return core, bags, merchant
    end

    env.C_AddOns = {
        DoesAddOnExist = function(name) return name == "EkoBags" or name == "EkoMerchant" end,
        IsAddOnLoaded = function(name) return s.loaded[name] end,
        GetAddOnMetadata = function(name, key) assert(key == "Version") return versions[name] end,
    }
end
