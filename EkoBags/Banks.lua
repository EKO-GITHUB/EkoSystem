local addon, B = ...
local E, Grid, V = EkoSystem, B.BankLayout, B.View
local known, check = Grid.known, Grid.check
local events = CreateFrame("Frame")
local bank, guild = {}, { guild = true }
local enabled, updating
B.Banks = {}

-- EnumerateValidItems returns the active pool in unspecified order. Forever
-- can span several bank bags on one page. Retail can regenerate a single
-- tab after its slots arrive. Never enumerate unselected storage ourselves.
local function bankButtons(grid)
    local panel = check(grid.host, grid.frame)
    if not known(panel:IsVisible()) or known(check(panel.LockPrompt, panel):IsShown())
        or known(check(panel.PurchasePrompt, panel):IsShown()) then return end
    local kind = known(panel:GetActiveBankType())
    if not kind or not known(C_Bank.CanViewBank(kind)) or known(C_Bank.FetchBankLockedReason(kind)) then return end
    local entries, buttons = {}, {}
    for button in panel:EnumerateValidItems() do
        check(button, panel)
        local tab, slot = known(button:GetBankTabID()), known(button:GetContainerSlotID())
        assert(type(tab) == "number" and tab > E.LastBag() and type(slot) == "number" and slot > 0)
        entries[#entries+1] = { button = button, tab = tab, slot = slot }
    end
    table.sort(entries, function(a, b)
        if a.tab == b.tab then return a.slot < b.slot end
        return a.tab < b.tab
    end)
    for i, entry in ipairs(entries) do buttons[i] = entry.button end
    return buttons
end

-- The guild window keeps seven parent frames and reuses their buttons
-- across tabs. Leave Blizzard's original desaturation on locked tabs.
local function guildButtons(grid)
    local frame = grid.frame
    if known(frame.mode) ~= "bank" or known(frame.noViewableTabs) then return end
    local tab = known(GetCurrentGuildBankTab())
    local _, _, view, deposit, withdrawals = GetGuildBankTabInfo(tab)
    if not known(view) or (not known(deposit) and (not known(withdrawals) or withdrawals == 0)) then return end
    local buttons = {}
    local columns = known(frame.Columns)
    assert(#columns == 7)
    for _, column in ipairs(columns) do
        if not known(check(column, frame):IsVisible()) then return end
        assert(#known(column.Buttons) == 14)
        for _, button in ipairs(column.Buttons) do
            local id = known(check(button, column):GetID())
            assert(id == #buttons+1)
            buttons[id] = button
        end
    end
    return buttons
end

local function draw(grid)
    if not known(check(grid.frame):IsVisible()) or not V.available() then return end
    local buttons
    if grid.guild then buttons = guildButtons(grid) else buttons = bankButtons(grid) end
    if not buttons or #buttons == 0 then return end
    Grid.draw(grid, buttons)
    return true
end

local function refresh(grid, retired)
    if updating or (not enabled and not grid.active) then return end
    updating = grid
    -- A pool reset clears anchors and visibility but leaves scales intact.
    -- Restore those before taking a snapshot of the newly generated page.
    if grid.active and (retired or grid.active.releasing) then Grid.release(grid, retired) end
    local ok, applied
    if enabled and not grid.blocked and grid.host and not B.failed and not InCombatLockdown()
        and not (grid.active and grid.active.releasing) then
        ok, applied = pcall(draw, grid)
    end
    if not ok or not applied or grid.blocked then Grid.release(grid) end
    updating = nil
end

-- Native methods and scripts stay Blizzard's. Install once per live frame,
-- including the on-demand guild UI, and leave the hooks inert on disable.
local function attach(grid, frame)
    if not known(frame) then return end
    check(frame)
    local host = grid.guild and frame or check(frame.BankPanel, frame)
    if grid.host == host then return end
    if grid.active then Grid.release(grid) end
    if grid.active then return end
    local function update()
        if enabled and grid.host == host then refresh(grid) end
    end
    if grid.guild then
        hooksecurefunc(frame, "Update", update)
    else
        assert(host.GenerateItemSlotsForSelectedTab and host.SetItemDisplayEnabled and host.RefreshAllItemsForSelectedTab)
        -- The UI panel manager can replace the bank anchor even after
        -- OnShow or when an unrelated panel opens. Observe only this frame.
        local function reposition()
            if updating or not enabled or grid.host ~= host or not grid.active or grid.active.releasing
                or InCombatLockdown() or grid.blocked then return end
            updating = grid
            local ok = pcall(B.BankWindow.place, grid)
            if not ok or grid.blocked then Grid.release(grid) end
            updating = nil
        end
        grid.reposition = reposition
        hooksecurefunc(frame, "SetPoint", reposition)
        hooksecurefunc(host, "GenerateItemSlotsForSelectedTab", function()
            if enabled and grid.host == host then refresh(grid, true) end
        end)
        hooksecurefunc(host, "SetItemDisplayEnabled", function(_, value)
            if enabled and grid.host == host and not (issecretvalue and issecretvalue(value)) and not value then
                refresh(grid, true)
            end
        end)
        hooksecurefunc(host, "RefreshAllItemsForSelectedTab", update)
    end
    frame:HookScript("OnShow", function()
        if enabled then V.cancelSort() end
        update()
    end)
    frame:HookScript("OnHide", update)
    grid.frame, grid.host = frame, host
end

local function discover()
    if not InCombatLockdown() and hooksecurefunc then
        if not bank.blocked then pcall(attach, bank, BankFrame) end
        if not guild.blocked then pcall(attach, guild, GuildBankFrame) end
    end
    refresh(bank)
    refresh(guild)
end

local writes = { SetPoint = true, SetSize = true, SetScale = true, SetShown = true, SetAlpha = true, SetClampedToScreen = true,
    CreateTexture = true, SetColorTexture = true, SetFont = true, SetTextColor = true, SetShadowOffset = true }

events:SetScript("OnEvent", function(_, event, source, action)
    if event == "ADDON_ACTION_BLOCKED" or event == "ADDON_ACTION_FORBIDDEN" then
        if (issecretvalue and issecretvalue(source)) or source ~= addon then return end
        if updating then
            updating.blocked = true
        elseif not (issecretvalue and issecretvalue(action)) and type(action) == "string"
            and writes[action:match("([%w_]+)%(")] then
            -- The client can report a blocked write after the hook returns.
            if bank.active then bank.blocked = true refresh(bank) end
            if guild.active then guild.blocked = true refresh(guild) end
        end
    elseif event == "ADDON_LOADED" then
        if not (issecretvalue and issecretvalue(source)) and source == "Blizzard_GuildBankUI" then discover() end
    elseif event == "BANKFRAME_OPENED" or event == "GUILDBANKFRAME_OPENED" then
        V.cancelSort()
        discover()
    elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
        if issecretvalue and issecretvalue(source) then V.cancelSort() return end
        local types = Enum and Enum.PlayerInteractionType
        if source and types and (source == types.Banker or source == types.GuildBanker
            or source == types.AccountBanker or source == types.CharacterBanker) then V.cancelSort() end
    elseif event == "PLAYER_REGEN_ENABLED" or event == "GAME_PAD_ACTIVE_CHANGED" then
        discover()
    elseif event == "DISPLAY_SIZE_CHANGED" or event == "UI_SCALE_CHANGED" then
        refresh(bank)
    elseif event == "ITEM_LOCK_CHANGED" then
        if bank.active and B.bankSettings.empty ~= "slots" then refresh(bank) end
    elseif bank.active or guild.active then
        if bank.active and (event ~= "CURSOR_CHANGED" or Grid.compact(bank) ~= bank.active.compact) then refresh(bank) end
        if guild.active and (event ~= "CURSOR_CHANGED" or Grid.compact(guild) ~= guild.active.compact) then refresh(guild) end
    end
end)

function B.Banks.watch(wanted)
    if enabled ~= wanted then
        enabled = wanted
        events:UnregisterAllEvents()
        if enabled then
            for _, event in ipairs({ "ADDON_LOADED", "BANKFRAME_OPENED", "GUILDBANKFRAME_OPENED",
                "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "CURSOR_CHANGED", "ITEM_LOCK_CHANGED",
                "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED",
                "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
                "GAME_PAD_ACTIVE_CHANGED", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
                E.Listen(events, event)
            end
        end
    end
    if enabled then discover() else refresh(bank) refresh(guild) end
end
