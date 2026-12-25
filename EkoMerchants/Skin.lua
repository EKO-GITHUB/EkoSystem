local addon, B = ...
local E = EkoSystem
local W = E.Widgets
local skin = CreateFrame("Frame")
B.Skin = skin

local enabled, active, blocked, updating
local surfaces = {}

local function secret(value)
    return issecretvalue and issecretvalue(value)
end

-- Only touch the reviewed hierarchy. Stop before indexing a forbidden object
-- or comparing a restricted return, including when another addon reparents it.
local function check(region, parent)
    assert(not secret(region) and region)
    local forbidden = region:IsForbidden()
    assert(not secret(forbidden) and not forbidden)
    local protected = region:IsProtected()
    assert(not secret(protected) and not protected)
    local restricted = region:IsAnchoringRestricted()
    assert(not secret(restricted) and not restricted)
    if parent then
        local owner = region:GetParent()
        assert(not secret(owner) and owner == parent)
    end
    return region
end
skin.check = check

-- Collect the entire window before changing any visible art. In particular,
-- the name and price anchors are BACKGROUND regions in MerchantItemTemplate.
local function prepare(frame)
    local plan = { frame = frame, art = {}, fills = {} }
    local function fade(parent, region, factor)
        check(region, parent)
        local alpha = region:GetAlpha()
        assert(not secret(alpha) and type(alpha) == "number")
        plan.art[#plan.art+1] = { region = region, original = alpha, target = alpha * (factor or 0) }
    end
    local function fill(host, color, level, x, y)
        local texture = surfaces[host]
        if not texture then
            texture = W.Underlay(host, color, level, x, y)
            assert(not blocked)
            surfaces[host] = texture
        end
        plan.fills[#plan.fills+1] = check(texture, host)
        return texture
    end
    local function inset(host, color)
        check(host, frame)
        fade(host, host.Bg)
        fade(host, host.NineSlice)
        fill(host, color, -7)
    end

    fade(frame, frame.NineSlice)
    fade(frame, frame.Bg)
    fade(frame, frame.TopTileStreaks)
    fade(frame, MerchantFrameBottomLeftBorder)
    fade(frame, BuybackBG)
    fill(frame, W.ink, -8)
    inset(frame.Inset, W.panel)
    inset(MerchantMoneyInset, W.surface)
    inset(MerchantExtraCurrencyInset, W.surface)
    fade(frame, MerchantMoneyBg)
    fade(frame, MerchantExtraCurrencyBg)

    local title = check(frame.TitleContainer, frame)
    local rule = fill(title, W.accent, -7)
    rule:ClearAllPoints()
    rule:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -2)
    rule:SetPoint("BOTTOMRIGHT", title, "BOTTOMRIGHT", 0, -3)
    local filter = check(frame.FilterDropdown, frame)
    fade(filter, filter.Background)
    fill(filter, W.surface, -7)

    -- Blizzard switches the active pieces, highlight and label on tab changes.
    -- The two native tab buttons overlap by 16 units.
    for i = 1, 2 do
        local tab = check(_G["MerchantFrameTab"..i], frame)
        fade(tab, tab.Left)
        fade(tab, tab.Middle)
        fade(tab, tab.Right)
        fill(tab, W.surface, -7, 9, 1)
    end

    -- Ten offers, twelve buyback rows and the separate last-sale shortcut.
    -- Retain the native stock and usability tints over each midnight tile.
    for i = 1, 12 do
        local name = "MerchantItem"..i
        local row = check(_G[name], frame)
        fade(row, row.SlotTexture, 0.5)
        fade(row, _G[name.."NameFrame"], 0.5)
        fill(row, W.surface, -7, -2, -1)
    end
    local last = check(MerchantBuyBackItem, frame)
    fade(last, last.SlotTexture, 0.5)
    fill(last, W.surface, -7, -2, -1)
    return plan
end

local function restore(entry)
    local region = check(entry.region)
    local current = region:GetAlpha()
    assert(not secret(current))
    -- Leave subsequent changes by other addons alone.
    if current == entry.applied then region:SetAlpha(entry.original) end
    entry.applied = nil
end

local function hide(texture)
    check(texture):Hide()
end

local function release()
    if not active then return end
    -- If protection changed mid-visit, retain the original values until a
    -- later safe refresh. Never take a second snapshot over a partial one.
    active.releasing = true
    if not pcall(check, active.frame) then return end
    local done = true
    for _, texture in ipairs(active.fills) do
        if not pcall(hide, texture) then done = false end
    end
    for _, entry in ipairs(active.art) do
        if entry.applied and not pcall(restore, entry) then done = false end
    end
    if done then active = nil end
end

local function apply(opening)
    local frame = check(MerchantFrame)
    local shown = frame:IsShown()
    assert(not secret(shown))
    if not opening and not shown then release() return end
    if active and active.frame == frame and not active.releasing then return end
    release()
    if active then return end
    active = prepare(frame)
    for _, entry in ipairs(active.art) do
        assert(not blocked)
        entry.applied = entry.target
        entry.region:SetAlpha(entry.target)
        local alpha = entry.region:GetAlpha()
        assert(not secret(alpha) and math.abs(alpha - entry.target) <= 1/255)
        entry.applied = alpha
    end
    for _, texture in ipairs(active.fills) do
        assert(not blocked)
        texture:Show()
    end
end

local function refresh(event)
    if updating or (not enabled and not active) then return end
    if InCombatLockdown() then
        E.Listen(skin, "PLAYER_REGEN_ENABLED")
        return
    end
    updating = true
    skin:UnregisterEvent("PLAYER_REGEN_ENABLED")
    local ok = enabled and not blocked and event ~= "MERCHANT_CLOSED"
        and pcall(apply, event == "MERCHANT_SHOW")
    if not ok or blocked then release() end
    skin.unavailable = enabled and (blocked or (not ok and event ~= "MERCHANT_CLOSED"))
    updating = nil
end

skin:SetScript("OnEvent", function(_, event, source, action)
    if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        if secret(source) or secret(action) or source ~= addon or type(action) ~= "string" then return end
        if not (action:find("SetAlpha", 1, true) or action:find("CreateTexture", 1, true)
            or action:find("SetColorTexture", 1, true) or action:find("SetPoint", 1, true)) then return end
        blocked = true
        skin:UnregisterAllEvents()
    end
    refresh(event)
end)

function skin.Apply(wanted)
    if enabled ~= wanted then
        enabled = wanted
        skin.unavailable = nil
        skin:UnregisterAllEvents()
        if enabled and not blocked then
            for _, event in ipairs({ "MERCHANT_SHOW", "MERCHANT_CLOSED", "ADDON_ACTION_BLOCKED",
                "ADDON_ACTION_FORBIDDEN" }) do E.Listen(skin, event) end
        end
    end
    refresh()
end
