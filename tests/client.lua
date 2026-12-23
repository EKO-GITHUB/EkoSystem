local installFrames = dofile("tests/client/frames.lua")
local installEvents = dofile("tests/client/events.lua")
local installInput = dofile("tests/client/input.lua")
local installAddOns = dofile("tests/client/addons.lua")
local installInterface = dofile("tests/client/interface.lua")
local installPlayer = dofile("tests/client/player.lua")
local installInventory = dofile("tests/client/inventory.lua")
local installChat = dofile("tests/client/chat.lua")
local installContainers = dofile("tests/client/containers.lua")
local installSlots = dofile("tests/client/slots.lua")
local installFilters = dofile("tests/client/filters.lua")
local installBindings = dofile("tests/client/bindings.lua")

local function newClient(forever, locale)
    local env = setmetatable({ Enum = {} }, { __index = _G })
    env._G = env
    local s = { env = env }

    installFrames(s)
    installEvents(s)
    installInput(s)
    installAddOns(s)
    installInterface(s)
    installPlayer(s, forever, locale)
    installInventory(s, forever)
    installChat(s)
    installContainers(s, forever)
    installSlots(s)
    installFilters(s)
    installBindings(s)
    return s
end

return newClient
