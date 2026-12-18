local _, B = ...
local W, Grid = EkoSystem.Widgets, B.BankLayout
local known, check, fade = Grid.known, Grid.check, Grid.fade
local Style = {}
B.BankStyle = Style

-- Cache only our visuals. Every new native page gets a fresh snapshot of
-- control geometry, text, socket membership and decoration.
local visuals, faces, searches = {}, {}, {}
local function visual(state, parent, key, create, ...)
    visuals[parent] = visuals[parent] or {}
    local region = visuals[parent][key]
    if not region then
        region = create(parent, ...)
        region:Hide()
        visuals[parent][key] = region
    end
    state.fills[#state.fills+1] = check(region, parent)
    return region
end

local function divider(state, frame, y)
    local rule = visual(state, frame, y, W.Block, 16, 0, 1, 1, W.raised)
    rule:ClearAllPoints()
    rule:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 16, y)
    rule:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -16, y)
end

-- Replace only the original corner. Never clear a native anchor, even
-- briefly. Keep Blizzard's dynamic money width and relative coin anchors.
local function control(state, parent, region, width, height)
    check(region, parent)
    local saved = { parent = parent, width = width, height = height }
    if width then
        saved.w, saved.h = known(region:GetWidth()), known(region:GetHeight())
    end
    state.controls[region] = saved
    return saved
end

local function move(saved, region, corner, relative, to, x, y)
    assert(known(region:GetNumPoints()) == 1)
    saved.point = Grid.point(region)
    assert(saved.point[1] == corner)
    check(saved.point[2])
    saved.target = { corner, relative, to, x, y }
end

local function action(state, parent, button, symbol, width)
    local saved = control(state, parent, button, width, symbol and 32 or 28)
    if symbol then
        fade(state, button, button:GetNormalTexture())
        fade(state, button, button:GetPushedTexture())
        if symbol == "close" then fade(state, button, button:GetDisabledTexture()) end
    else
        for _, key in ipairs({ "Left", "Middle", "Right", "Text" }) do fade(state, button, button[key]) end
        saved.text = known(button.Text:GetText())
        assert(type(saved.text) == "string" and saved.text ~= "")
    end
    fade(state, button, button:GetHighlightTexture())
    faces[button] = faces[button] or W.ButtonSkin(button, symbol)
    saved.face = check(faces[button], button)
    return saved
end

function Style.settings(frame)
    return B.View.headerAction(frame, frame.CloseButton or frame.close, "general", B.L.bankLayout, function(self)
        if self:IsVisible() and B.active and not InCombatLockdown() then
            EkoSystem.OpenModule(B, B.subpage)
        end
    end)
end

local function header(grid, state, frame, panel)
    fade(state, frame, frame.PortraitContainer)
    fade(state, frame, frame.TitleContainer)
    visual(state, frame, "icon", W.Glyph, 16, 10, 24, "bank")
    local title = visual(state, frame, "title", W.Label, 50, 6, 1, 32, W.font.title)
    -- RequestTitleRefresh runs *after* item generation. Use the same
    -- localized string as Blizzard so a tab switch never shows the old title.
    local account = known(panel:GetActiveBankType()) == Enum.BankType.Account
    title:SetText(account and ACCOUNT_BANK_PANEL_TITLE or BANK)
    title:SetWordWrap(false)
    local width = state.layout.width
    local space = width-144
    if known(panel.Header) then
        local tab = panel.Header
        -- Retail opens its native tab editor to the right of the bank.
        -- Keep it reachable after a drag without owning its anchor.
        local menu = known(panel.TabSettingsMenu)
        if menu and known(check(menu, panel):IsClampedToScreen()) == false then
            control(state, panel, menu).clamp = true
        end
        if state.layout.stacked then
            move(control(state, panel, tab), tab, "TOP", panel, "TOP", 0, -86)
        else
            move(control(state, panel, tab), tab, "TOP", panel, "TOPRIGHT", -244, -12)
            space = space-310
        end
    end
    assert(space > 0)
    title:SetSize(space, 32)
    local close = frame.CloseButton
    move(action(state, frame, close, "close", 32), close, "TOPRIGHT", frame, "TOPRIGHT", -16, -6)
    local gear = visual(state, frame, "settings", Style.settings)
    visual(state, frame, "drag", B.BankWindow.header, grid, title, gear)

    local box = frame.BankItemSearchBox
    local search = control(state, frame, box, width-92, 32)
    move(search, box, "TOPRIGHT", frame, "TOPRIGHT", -56, -46)
    check(box.Instructions, box)
    for _, key in ipairs({ "Left", "Middle", "Right", "searchIcon" }) do fade(state, box, box[key]) end
    searches[box] = searches[box] or W.SearchSkin(box)
    search.skin = searches[box]
    local sort = panel.AutoSortButton
    move(action(state, panel, sort, "order", 32), sort, "LEFT", box, "RIGHT", 8, 0)
end

local function bagRow(state, frame, panel)
    -- The Camelot divider has neither a name nor a parentKey.
    for _, region in ipairs({ frame:GetRegions() }) do
        check(region, frame)
        if region.GetAtlas and known(region:GetAtlas()) == "bank-divider" then fade(state, frame, region) end
    end
    fade(state, frame, frame.BagText)
    fade(state, frame, frame.BagCost)
    -- OnHide unregisters BAG_CONTAINER_UPDATE on sockets and PLAYER_MONEY
    -- on the price. Keep Blizzard's visibility, events and final purchase
    -- logic intact. Move both the artwork and hit areas beyond the screen.
    local function conceal(parent, region)
        local corner = Grid.point(check(region, parent))[1]
        assert(corner == "LEFT" or corner == "TOPLEFT")
        move(control(state, parent, region), region, corner, UIParent, "TOPRIGHT", 128, 0)
    end
    if not state.layout.bags then
        for socket in known(frame.itemButtonBagPool):EnumerateActive() do conceal(frame, socket) end
        conceal(panel, panel.MoneyDisplay)
        conceal(panel, panel.PurchaseButton)
        return
    end
    for socket in known(frame.itemButtonBagPool):EnumerateActive() do
        local saved = control(state, frame, socket)
        Grid.slotArt(state, socket)
        saved.socket = true
    end
    divider(state, frame, 112)
    local bags = visual(state, frame, "bags", W.Label, 0, 0, 126, 40, nil, W.accent)
    bags:ClearAllPoints()
    bags:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 16, 66)
    bags:SetText(known(frame.BagText:GetText()))

    -- Anchor the caption to the price so both disappear together on the
    -- final purchase. Blizzard still colors the coins for affordability.
    local price = panel.MoneyDisplay
    move(control(state, panel, price), price, "TOPLEFT", panel, "BOTTOMLEFT", 150, 58)
    local cost = visual(state, price, "cost", W.Label, 0, 0, 126, 28, nil, W.muted)
    cost:ClearAllPoints()
    cost:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 16, 38)
    cost:SetText(known(frame.BagCost:GetText()))
    local buy = panel.PurchaseButton
    move(action(state, panel, buy, nil, 152), buy, "TOPLEFT", price, "TOPRIGHT", 12, 8)
end

function Style.prepare(grid, state)
    local frame, panel = grid.frame, grid.host
    state.controls = {}
    local layout = state.layout
    control(state, UIParent, frame, layout.width, layout.height).window = true
    control(state, frame, panel, layout.width, layout.height).window = true
    for _, key in ipairs({ "Background", "Bg", "TopTileStreaks", "NineSlice" }) do fade(state, frame, frame[key]) end
    fade(state, panel, panel.NineSlice)
    fade(state, panel, panel.EdgeShadows)
    header(grid, state, frame, panel)
    divider(state, frame, 35)
    local money = panel.MoneyFrame
    move(control(state, panel, money), money, "BOTTOMRIGHT", panel, "BOTTOMRIGHT", -16, 5)
    fade(state, money, money.Border)
    action(state, money, money.WithdrawButton, nil, 105)
    action(state, money, money.DepositButton, nil, 105)
    if known(frame.BagText) then
        bagRow(state, frame, panel)
    elseif known(panel.AutoDepositFrame) then
        local deposit = check(panel.AutoDepositFrame, panel)
        -- The checkbox and its two-line label extend right of the button.
        if layout.width < 738 then
            move(control(state, panel, deposit), deposit, "BOTTOM", panel, "BOTTOMLEFT", 144, 40)
        end
        action(state, deposit, deposit.DepositButton, nil, 256)
    end
end

local function sizeIs(region, w, h)
    return Grid.near(known(region:GetWidth()), w) and Grid.near(known(region:GetHeight()), h)
end

function Style.apply(grid, state)
    for region, saved in pairs(state.controls) do
        assert(not grid.blocked)
        if saved.clamp then
            region:SetClampedToScreen(true)
            assert(not grid.blocked and known(region:IsClampedToScreen()))
        end
        if saved.target then
            region:SetPoint(unpack(saved.target))
            assert(not grid.blocked and Grid.matches(Grid.point(region), saved.target))
        end
        if saved.width then
            region:SetSize(saved.width, saved.height)
            assert(not grid.blocked and sizeIs(region, saved.width, saved.height))
        end
        if saved.skin then saved.skin(true) end
        if saved.face then saved.face:Apply(saved.text, saved.width) end
        if saved.socket then Grid.tile(region, true) end
    end
end

local function restore(region, saved)
    if saved.parent ~= UIParent then check(saved.parent) end
    check(region, saved.parent)
    if saved.face then saved.face:Hide() end
    if saved.socket then Grid.tile(region, false) end
    if saved.clamp and known(region:IsClampedToScreen()) then
        region:SetClampedToScreen(false)
        assert(known(region:IsClampedToScreen()) == false)
    end
    if saved.skin then
        check(region.Instructions, region)
        saved.skin(false)
    end
    if saved.window then
        -- Forever generates a new height but carries the old width across
        -- pages. Restore each dimension only if it still belongs to us.
        local w, h = known(region:GetWidth()), known(region:GetHeight())
        local width = Grid.near(w, saved.width) and saved.w or w
        local height = Grid.near(h, saved.height) and saved.h or h
        if width ~= w or height ~= h then region:SetSize(width, height) end
    elseif saved.width and sizeIs(region, saved.width, saved.height) then
        region:SetSize(saved.w, saved.h)
    end
    if saved.target and known(region:GetNumPoints()) == 1 and Grid.matches(Grid.point(region), saved.target) then
        check(saved.point[2])
        region:SetPoint(unpack(saved.point))
        assert(Grid.matches(Grid.point(region), saved.point))
    end
end

function Style.release(state)
    for region, saved in pairs(state.controls) do
        if pcall(restore, region, saved) then state.controls[region] = nil end
    end
    if not next(state.controls) then state.controls = nil end
end
