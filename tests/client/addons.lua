-- Each installed TOC receives its own private table, with a shared global environment.
local root = os.getenv("EKOSYSTEM_ADDONS_DIR")

return function(s)
    local env = s.env
    s.loaded, s.actions = {}, {}

    -- Bindings.xml loads outside the TOC. Run the shipped Lua bodies in the
    -- client environment. The package checks validate the XML structure.
    local function loadBindings(dir)
        local path = dir .. "/Bindings.xml"
        local file = io.open(path)
        if not file then return false end
        local xml = file:read("*a")
        file:close()
        for attributes, code in xml:gmatch("<Binding%s+([^>]+)>(.-)</Binding>") do
            local name = assert(attributes:match('name="([^"]+)"'))
            local category = assert(attributes:match('category="([^"]+)"'))
            -- A leftover folder can only repeat an action of its replacement.
            local known = s.actions[name]
            assert((not known or known.code == code) and not attributes:find("default="))
            local run = assert(loadstring(code, "@" .. path))
            s.actions[name] = { category = category, code = code, run = setfenv(run, env) }
        end
        return true
    end

    local versions = {}
    -- The optional folder supplies the files of an addon installed under another name.
    local function loadAddon(name, folder)
        folder = folder or name
        local dir = root and (root .. "/" .. folder) or (folder == "EkoSystem" and "." or folder)
        local ns = {}
        for path in io.lines(dir .. "/" .. folder .. ".toc") do
            path = path:gsub("\r", ""):gsub("\\", "/")
            versions[name] = versions[name] or path:match("^## Version: (.+)")
            if path:match("%.lua$") then
                local chunk = assert(loadfile(dir .. "/" .. path))
                setfenv(chunk, env)(name, ns)
            end
        end
        s.loaded[name] = true
        s.fire("ADDON_LOADED", name, loadBindings(dir))
        return ns
    end

    s.loadAddon = loadAddon

    function s.load(coreOnly, omit)
        local core = loadAddon("EkoSystem")
        if coreOnly then return core end
        local bags, merchant
        if omit ~= "EkoBags" then bags = loadAddon("EkoBags") end
        if omit ~= "EkoMerchants" then merchant = loadAddon("EkoMerchants") end
        return core, bags, merchant
    end

    env.C_AddOns = {
        DoesAddOnExist = function(name)
            return name == "EkoBags" or name == "EkoMerchants" or name == "EkoTools" or name == "EkoMaps"
                or name == "EkoSocial" or name == "EkoMinimaps"
        end,
        IsAddOnLoaded = function(name) return s.loaded[name] end,
        GetAddOnMetadata = function(name, key) assert(key == "Version") return versions[name] end,
    }
end
