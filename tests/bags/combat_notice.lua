local packingClient = dofile("tests/bags/fixtures/packing.lua")

-- Wrap at spaces. Latin and Cyrillic letters average less than 0.6 of the font
-- size. Asian glyphs fill it. No word may be wider than the line.
local function lines(text, size, width)
    local count, used = 1, 0
    for word in text:gmatch("%S+") do
        local w = 0
        for lead in word:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
            w = w + (lead:byte() >= 227 and size or 0.6*size)
        end
        assert(w <= width, word)
        if used > 0 and used + 0.6*size + w > width then
            count, used = count+1, w
        else
            used = used > 0 and used + 0.6*size + w or w
        end
    end
    return count
end

local function layout(host, slots)
    local result = { host:GetWidth(), host:GetHeight(), host:GetScale() }
    for _, b in ipairs(slots) do
        for i = 1, 5 do result[#result+1] = tostring(b.point[i]) end
    end
    return table.concat(result, ",")
end

return function(newClient, eq, forever)
    local s = newClient()
    s.bagFilters()
    local g, host = s.env, s.env.ContainerFrameCombinedBags
    local slots = s.addBag(0, 8, 2)
    -- Blizzard creates this button at a fixed level, often after our window.
    host.AddSlotsButton:SetFrameLevel(510)
    s.addBag(1, 4)
    if not forever then s.addBag(5, 2) end
    s.item(1, 100, 1, 20)
    local E, B = s.load(false, "EkoMerchants")
    s.fire("PLAYER_LOGIN")
    E.Edit(B, "account", "columns", 6)
    E.Edit(B, "account", "mode", "separate")
    local view, L = B.View.panel, B.L
    local notice = view.notice
    local function fight(state)
        -- The event arrives just before lockdown.
        if state then s.fire("PLAYER_REGEN_DISABLED") end
        s.combat = state
        if not state then s.fire("PLAYER_REGEN_ENABLED") end
    end
    local function open() g.ContainerFrame_GenerateFrame(host) end
    local function close()
        host:Hide()
        s.tick()
    end
    -- Expect one message, or none, then clear it.
    local function expect(text)
        eq(notice:IsVisible(), text ~= nil)
        eq(notice:IsShown(), text ~= nil)
        if text then eq(notice.label.text, text) end
        notice:Hide()
    end

    -- Sort on opening, with bags opened during combat.
    fight(true)
    open()
    eq(notice:IsVisible(), true)
    eq(notice.label.text, L.sortCombat)
    s.tick()
    eq(notice:IsShown(), false)
    eq(host:GetWidth(), 284)
    host:Hide()
    open()
    expect(L.sortCombat)
    host:Hide()
    open()
    eq(notice:IsVisible(), true)
    host:Hide()
    eq(notice:IsShown(), false)
    open()
    fight(false)
    expect(nil)
    s.tick()
    eq(s.sorts, 0)
    close()

    -- Combat starts between the opening and its queued sort.
    open()
    fight(true)
    expect(L.sortCombat)
    s.tick()
    fight(false)
    s.tick()
    eq(s.sorts, 0)
    close()
    open()
    B.View.cancelSort()
    fight(true)
    expect(nil)
    fight(false)
    close()

    -- Combat after the sort has nothing to report.
    open()
    s.tick()
    eq(s.sorts, 1)
    fight(true)
    expect(nil)

    -- The strip covers the search row only and moves nothing.
    s.tick()
    local before = layout(host, slots)
    local header = view.header
    header.handlers.OnDragStart(header)
    eq(header.handlers.OnUpdate, nil)
    eq(notice:IsVisible(), true)
    eq(layout(host, slots), before)
    s.fire("BAG_CONTAINER_UPDATE")
    local timers = s.timers
    s.timers = {}
    timers[#timers]()
    eq(notice:IsVisible(), true)
    eq(layout(host, slots), before)
    eq(-notice.points.TOPLEFT[3] >= -view.close.point[3]+32, true)
    eq(notice.points.BOTTOMRIGHT[5] >= -90, true)
    for _, b in ipairs(slots) do eq(b.point[5]*b:GetScale() <= -90, true) end
    for _, under in ipairs({ g.BagItemSearchBox, g.BagItemSearchBox.clearButton, g.BagItemAutoSortButton,
        host.AddSlotsButton }) do
        eq(notice:GetFrameLevel() > under:GetFrameLevel(), true)
    end
    eq(notice:IsMouseEnabled(), false)

    -- Moving, resetting, the saved bank and assignments.
    expect(E.L.locked)
    header.handlers.OnMouseUp(header, "LeftButton")
    expect(nil)
    header.handlers.OnMouseUp(header, "RightButton")
    expect(E.L.locked)
    local assign
    for _, label in ipairs(view.labels) do assign = assign or label.assign end
    local hidden = {}
    for button, text in pairs({ [view.bank] = L.bankCombat, [assign] = E.L.locked }) do
        eq(button:IsVisible(), true)
        eq(button:IsEnabled(), false)
        s.mouseDown(button)
        expect(text)
        s.mouseDown(button, "RightButton")
        expect(nil)
        g.issecretvalue = function(value) return value == hidden end
        s.mouseDown(button, hidden)
        expect(nil)
        g.issecretvalue = nil
        button.handlers.OnClick(button)
        expect(nil)
    end
    eq(g.EkoBagsAssignments, nil)
    eq(#s.messages, 0)
    g.SlashCmdList.EKOSYSTEM("bags reset")
    expect(nil)
    eq(#s.messages, 1)
    fight(false)
    s.tick()
    for _, button in ipairs({ view.bank, assign }) do
        eq(button:IsEnabled(), true)
        s.mouseDown(button)
        expect(nil)
    end
    header.handlers.OnMouseUp(header, "RightButton")
    header.handlers.OnDragStart(header)
    header.handlers.OnDragStop(header)
    expect(nil)
    s.tick()
    close()

    -- With Sort on opening off, only the button has something to say.
    E.Edit(B, "account", "sort", false)
    fight(true)
    open()
    expect(nil)
    s.tick()
    local function sort(text, chat)
        local count = #s.messages
        s.clickButton(view.sort)
        expect(text)
        eq(#s.messages, count + (chat and 1 or 0))
        if chat then eq(s.messages[#s.messages]:find(chat, 1, true) ~= nil, true) end
        eq(s.sorts, 1)
    end
    sort(L.sortCombat)
    eq(view.sort:IsEnabled(), true)
    fight(false)
    s.tick()
    s.cursor = "item"
    sort(nil, L.busy)
    s.cursor = nil
    g.MerchantFrame:Show()
    sort(nil, L.busy)

    -- A withheld combat state is busy, but it is no reason to name combat.
    g.MerchantFrame:Hide()
    local function withhold(on)
        g.issecretvalue = on and function(value) return value == hidden end or nil
        s.combat = on and hidden or false
    end
    withhold(true)
    sort(nil, L.busy)
    header.handlers.OnDragStart(header)
    header.handlers.OnMouseUp(header, "RightButton")
    s.mouseDown(view.bank)
    s.mouseDown(assign)
    expect(nil)
    withhold(false)
    close()
    E.Edit(B, "account", "sort", true)
    eq(B.settings.sort, true)
    withhold(true)
    open()
    expect(nil)
    host:Hide()
    withhold(false)
    s.tick()

    -- Other reasons to skip the opening stay silent.
    local count = #s.messages
    for _, block in ipairs({
        function(on) s.cursor = on and "item" or nil end,
        function(on) g.MerchantFrame:SetShown(on) end,
        function(on) g.BankFrame:SetShown(on) end,
    }) do
        block(true)
        open()
        expect(nil)
        s.tick()
        close()
        block(false)
    end
    local gamepad = true
    g.InputUtil = { IsGamepadUIEnabled = function() return gamepad end }
    fight(true)
    open()
    expect(nil)
    close()
    gamepad = false
    fight(false)
    open()
    gamepad = true
    fight(true)
    expect(nil)
    host:Hide()
    gamepad = false
    fight(false)
    s.tick()
    eq(#s.messages, count)

    -- Blizzard's layout can stay in use for a restricted bag. The message
    -- must not wait for our window to come back.
    host.protected = true
    fight(true)
    open()
    eq(view:IsVisible(), false)
    eq(notice:IsVisible(), false)
    eq(notice:IsShown(), true)
    host:Hide()
    eq(notice:IsShown(), false)
    host.protected = nil
    fight(false)
    s.tick()
    open()
    eq(view:IsVisible(), true)
    expect(nil)
    close()

    -- A stopped sort has its own explanation.
    s.fire("ADDON_ACTION_BLOCKED", "EkoBags", "C_Container.SortBags()")
    eq(B.active and B.settings.sort, true)
    fight(true)
    open()
    expect(nil)
    host:Hide()
    fight(false)
    open()
    fight(true)
    expect(nil)
    header.handlers.OnDragStart(header)
    eq(notice:IsVisible(), true)
    s.combat = false
    B:Disable()
    eq(notice:IsShown(), false)
    header.handlers.OnDragStart(header)
    eq(notice:IsShown(), false)
    eq(#s.errors, 0)

    -- Combat also cancels keyring packing for the same opening.
    local ring, _, _, _, keys = packingClient(newClient, eq, { 2, 4 })
    local frame = ring.env.ContainerFrameCombinedBags
    frame:Hide()
    ring.tick()
    ring.env.ContainerFrame_GenerateFrame(frame)
    ring.fire("PLAYER_REGEN_DISABLED")
    eq(keys.View.panel.notice:IsVisible(), true)
    eq(keys.View.panel.notice.label.text, keys.L.sortCombat)

    -- Every translation fits two lines of the narrowest window at any size.
    for _, locale in ipairs({ "enUS", "deDE", "esES", "esMX", "frFR", "itIT", "koKR", "ptBR", "ptPT", "ruRU", "zhCN", "zhTW" }) do
        local other = newClient(locale)
        local core, bags = other.load(false, "EkoMerchants")
        other.fire("PLAYER_LOGIN")
        core.Widgets.ApplyFont(nil, 20)
        local strip = bags.View.panel.notice
        local label = strip.label
        local width = 284 - strip.points.TOPLEFT[2] + strip.points.BOTTOMRIGHT[4]
            - label.points.TOPLEFT[2] + label.points.BOTTOMRIGHT[2]
        for _, text in ipairs({ bags.L.sortCombat, bags.L.bankCombat, core.L.locked }) do
            eq(lines(text, label.fontSize, width) <= 2, true)
        end
    end
end
