local _, B = ...
local E, S = EkoSystem, B.Stock
local read = S.read
local K = CreateFrame("Frame")
B.Known = K

-- Learning, unlearning and a pet swap can change every answer. A grimoire
-- counts as known only for the demon that is out.
local changes = { "NEW_RECIPE_LEARNED", "NEW_MOUNT_ADDED", "NEW_PET_ADDED", "NEW_TOY_ADDED", "TOYS_UPDATED",
    "HEIRLOOMS_UPDATED", "SPELLS_CHANGED", "TRANSMOG_COLLECTION_UPDATED", "SKILL_LINES_CHANGED", "UNIT_PET" }
local cache, on, view, queued, failed = {}

-- Look up by ID, never by name or icon. A client can lack any of these, and
-- none of them can rule an item out. The tooltip has the last word.
local collections = {
    function(item) return item.spell and read(C_SpellBook.IsSpellKnown(item.spell)) end,
    function(item)
        local mount = item.id and read(C_MountJournal.GetMountFromItem(item.id))
        return mount and read((select(11, C_MountJournal.GetMountInfoByID(mount))))
    end,
    function(item) return item.id and read(PlayerHasToy(item.id)) end,
    function(item)
        -- A few other items return pet data without a species.
        local species = item.id and read((select(13, C_PetJournal.GetPetInfoByItemID(item.id))))
        return type(species) == "number" and S.expect(C_PetJournal.GetNumCollectedInfo(species), "number") > 0
    end,
    function(item) return item.id and read(C_Heirloom.PlayerHasHeirloom(item.id)) end,
    -- Ordinary gear stays out, whether or not its appearance is collected.
    function(item)
        return item.link and read(C_Item.IsCosmeticItem(item.link)) == true
            and read(C_TransmogCollection.PlayerHasTransmogByItemInfo(item.link))
    end,
}

local function open(value)
    assert(type(read(value)) == "table" and not (issecrettable and issecrettable(value)))
    return value
end

-- Some lines only have text on the right.
local function plain(text)
    if type(text) ~= "string" then return "" end
    return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[%w_]+:", ""):gsub("|r", ""):lower())
end

local function matches(text, label)
    return type(label) == "string" and label ~= "" and text == label:lower()
end

-- Return true, false or, without a complete tooltip, nothing. A recipe holds
-- the tooltip of its product between the nested block and its own teaching
-- line. The product can be known without the recipe, and it can teach
-- something itself, so only the last teaching line ends that part.
local function labeled(lines)
    local kinds = Enum.TooltipDataLineType
    local nested, above, own, known, waiting = false, false, false, false, #lines == 0
    for i, line in ipairs(lines) do
        local kind, text = read(open(line).type), plain(read(line.leftText))
        if i > 1 and (matches(text, ITEM_SPELL_KNOWN) or matches(text, ERR_COSMETIC_KNOWN)) then
            if not nested then return true end
            known = own
        elseif matches(text, RETRIEVING_ITEM_INFO) then
            waiting = true
        elseif kind == kinds.ItemSpellTriggerLearn then
            if nested then own, known = not above, false else above = true end
        elseif kind == kinds.NestedBlock or i > 1 and kind == kinds.ItemName then
            nested = true
        end
    end
    if known or not waiting then return known end
end

-- The slot can already hold another offer. The tooltip call also throws for
-- a slot outside the stock.
local function current(item)
    local index = item.index
    if index < 1 or index > S.expect(GetMerchantNumItems(), "number") then return false end
    if item.link then return read(GetMerchantItemLink(index)) == item.link end
    return read(open(C_MerchantFrame.GetItemInfo(index)).spellID) == item.spell
end

local function check(item)
    for _, collected in ipairs(collections) do
        local ok, known = pcall(collected, item)
        if ok and known == true then return true end
    end
    if not current(item) then return end
    local data = C_TooltipInfo.GetMerchantItem(item.index)
    if read(data) == nil then return end
    return labeled(open(open(data).lines)), read(data.dataInstanceID)
end

-- Keep this out of the offer itself. Learning an item must not look like a
-- changed offer between a press and its release. Only an answer from a
-- complete tooltip or a collection is remembered.
function K.has(item)
    local key = on and not failed and (item.link or item.spell)
    if not key then return false end
    local entry = cache[key]
    if not entry or entry.missing then
        local ok, known, instance = pcall(check, item)
        entry = { known = ok and known == true, missing = not ok or known == nil, instance = ok and instance or nil }
        cache[key] = entry
    end
    return entry.known
end

function K.release()
    K:UnregisterAllEvents()
    cache, view = {}, nil
end

local function fail()
    failed = true
    local list = view
    K.release()
    if list then pcall(list.Mark, list) end
end

local draw = E.Diagnostics.Guard(B, "known", "After", function()
    queued = nil
    if view then view:Mark() end
end, fail)

-- One update on the next frame covers every event of this one.
local function queue()
    if queued then return end
    queued = true
    C_Timer.After(0, draw)
end

K:SetScript("OnEvent", E.Diagnostics.Guard(B, "known", nil, function(_, event, id)
    if issecretvalue and issecretvalue(id) then id = false end
    if event == "UNIT_PET" and id ~= "player" then return end
    if event ~= "TOOLTIP_DATA_UPDATE" then
        cache = {}
        return queue()
    end
    for key, entry in pairs(cache) do
        if not entry.known and (entry.missing or id == nil or entry.instance == id) then
            cache[key] = nil
            queue()
        end
    end
end, fail))

function K.watch(list)
    if not on or failed or view then return end
    view = list
    for _, event in ipairs(changes) do E.Listen(K, event) end
    E.Listen(K, "TOOLTIP_DATA_UPDATE")
end

function K.Apply(wanted)
    on = wanted
    if not on then K.release() end
end
