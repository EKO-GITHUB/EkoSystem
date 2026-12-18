local _, B = ...
local W, V = EkoSystem.Widgets, B.View
local Grid = {}
B.BankLayout = Grid

-- All reads and writes run inside the bank adapter's protected call. Reject
-- the whole page if even one native button or its geometry is unavailable.
local function known(value)
    assert(not issecretvalue or not issecretvalue(value))
    return value
end
Grid.known = known

local function check(region, parent)
    assert(known(region) and known(region:IsForbidden()) == false)
    assert(known(region:IsProtected()) == false and known(region:IsAnchoringRestricted()) == false)
    if parent then assert(known(region:GetParent()) == parent) end
    return region
end
Grid.check = check

local function near(a, b)
    return math.abs(a-b) < 0.001
end

local function point(button)
    local from, relative, to, x, y = button:GetPoint(1)
    return { known(from), known(relative), known(to), known(x), known(y) }
end

local function matches(a, b)
    return a[1] == b[1] and a[2] == b[2] and a[3] == b[3]
        and near(a[4], b[4]) and near(a[5], b[5])
end
Grid.point, Grid.matches, Grid.near = point, matches, near

function Grid.settings(grid)
    if grid and grid.guild then return B.settings end
    return B.bankSettings
end

-- Only the character/account bank can resize. Keep the guild window,
-- its seven parent columns, permission display and log tabs in place.
function Grid.geometry(host, slots, settings, layout)
    local width, height, top, bottom
    if layout then
        width, height = layout.maxWidth, layout.maxHeight
        top, bottom = layout.tab and 116 or 88, layout.bottom
    else
        width, height = known(host:GetWidth()), known(host:GetHeight())
        top, bottom = 60, 60
    end
    width, height = width-44, height-top-bottom
    local size, columns = settings.slotSize, settings.columns
    if type(size) ~= "number" or size < V.slotSize.min or size > V.slotSize.max then size = 100 end
    local pitch, minimum = V.pitch*size/100, V.pitch*V.slotSize.min/100
    local maxColumns = math.min(V.columns.max, math.floor(width/minimum))
    -- On tiny displays the read-only window can scale as a whole. A live
    -- bank that cannot fit must still fall back to Blizzard's own layout.
    if layout and layout.saved then
        height = math.max(height, math.ceil(math.ceil(slots/maxColumns)*minimum))
    end
    local maxRows = math.floor(height/minimum)
    assert(maxRows > 0 and maxColumns >= V.columns.min and slots <= maxRows*maxColumns)
    local function fit(count)
        return math.min(pitch, width/count, height/math.ceil(slots/count))
    end
    if type(columns) ~= "number" or columns < V.columns.min or columns > V.columns.max then
        -- Find the largest usable slots. Keep the bags' automatic ten
        -- columns when equally good, even on a nearly empty page.
        columns = math.min(10, maxColumns)
        for n = V.columns.min, maxColumns do
            if fit(n) > fit(columns) or (fit(n) == fit(columns) and math.abs(n-10) < math.abs(columns-10)) then
                columns = n
            end
        end
    end
    columns = math.max(math.ceil(slots/maxRows), math.min(math.floor(columns), maxColumns))
    pitch = fit(columns)
    if layout then
        layout.width = math.max(layout.minWidth, math.ceil(columns*pitch)+44)
        width = layout.width-44
        layout.stacked = layout.tab and layout.width < 680
        if not layout.stacked then top = 88 end
        layout.height = top+bottom+math.ceil(math.ceil(slots/columns)*pitch)
    end
    local scale = pitch/V.pitch
    local left = 22 + (width-columns*pitch)/2
    local pad = (pitch-37*scale)/2
    local function position(index, factor)
        local x = left + pad + ((index-1)%columns)*pitch
        local y = top + pad + math.floor((index-1)/columns)*pitch
        return { "TOPLEFT", host, "TOPLEFT", x/factor, -y/factor }
    end
    return scale, position, layout
end

local surfaces, tiles, summaries = {}, {}, {}
local function surface(host, index, color, x, y, bottom)
    surfaces[host] = surfaces[host] or {}
    local cached = surfaces[host]
    if not cached[index] then
        local t = W.Underlay(host, color, index-9)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", host, "TOPLEFT", x, -y)
        t:SetPoint(bottom and "BOTTOMRIGHT" or "TOPRIGHT", host, bottom and "BOTTOMRIGHT" or "TOPRIGHT",
            -x, bottom or -y-1)
        cached[index] = t
    end
    return check(cached[index], host)
end

local function fade(state, parent, region)
    check(region, parent)
    local alpha = known(region:GetAlpha())
    assert(type(alpha) == "number")
    state.art[region] = { parent = parent, alpha = alpha }
end
Grid.fade = fade

-- Camelot can replace the inherited normal texture with its own atlas.
-- Leave IconBorder, DisabledOverlay, cooldowns and search shading alone.
function Grid.slotArt(state, button)
    if known(button.Background) then fade(state, button, button.Background) end
    if known(button.NormalTexture) then fade(state, button, button.NormalTexture) end
    local normal = known(button:GetNormalTexture())
    if normal and normal ~= button.NormalTexture then fade(state, button, normal) end
end

function Grid.tile(button, show)
    if tiles[button] then tiles[button](show)
    elseif show then tiles[button] = W.Slot(button) end
end

local function prepare(grid, state)
    local host, frame = grid.host, grid.frame
    state.fills[1] = surface(frame, 1, W.ink, 0, 0, 0)
    if grid.guild then
        fade(state, frame, frame.RedMarbleBG)
        fade(state, frame, frame.BlackBG)
        for _, column in ipairs(frame.Columns) do fade(state, column, column.Background) end
        state.fills[2] = surface(host, 2, W.panel, 16, 58, 58)
        state.fills[3] = surface(frame, 3, W.accent, 20, 25)
    else
        B.BankStyle.prepare(grid, state)
    end
end

local function snapshot(button, parent)
    check(button, parent)
    assert(known(button:IsShown()) and known(button:GetNumPoints()) == 1)
    local original = point(button)
    -- Replace only the existing corner. A denied SetPoint must never leave
    -- a native item without an anchor.
    assert(original[1] == "TOPLEFT")
    check(original[2])
    assert(original[2] == parent or known(original[2]:GetParent()) == parent)
    local count = check(button.Count, button)
    return { parent = parent, point = original, scale = known(button:GetScale()),
        count = count, text = known(count:GetScale()) }
end

local function paint(grid, state)
    if state.controls then B.BankStyle.apply(grid, state) end
    for region in pairs(state.art) do
        assert(not grid.blocked)
        region:SetAlpha(0)
        assert(known(region:GetAlpha()) == 0)
    end
    for _, texture in ipairs(state.fills) do
        assert(not grid.blocked)
        texture:Show()
    end
end

local function place(grid, button, saved, target, scale)
    local text = saved.text * saved.scale / scale
    if not near(known(button:GetScale()), scale) then button:SetScale(scale) end
    assert(not grid.blocked and near(known(button:GetScale()), scale))
    if not near(known(saved.count:GetScale()), text) then saved.count:SetScale(text) end
    assert(not grid.blocked and near(known(saved.count:GetScale()), text))
    if not matches(point(button), target) then
        button:SetPoint(unpack(target))
        -- A rejected redraw may leave our previous anchor in place. Keep
        -- its ownership until the new position has actually taken effect.
        assert(matches(point(button), target))
        saved.target = target
        assert(not grid.blocked)
    end
    if not saved.tiled then
        Grid.tile(button, true)
        saved.tiled = true
    end
end

function Grid.compact(grid)
    local mode = Grid.settings(grid).empty
    if mode ~= "none" and mode ~= "summary" or not GetCursorInfo then return false end
    local ok, kind = pcall(GetCursorInfo)
    return ok and not (issecretvalue and issecretvalue(kind)) and kind == nil
end

function Grid.draw(grid, buttons)
    local settings = Grid.settings(grid)
    local compact = Grid.compact(grid)
    local state = grid.active or { slots = {}, art = {}, fills = {} }
    assert(not state.size or state.size == #buttons)
    state.size = #buttons
    state.compact = compact
    local free, visible = 0, {}
    for i = 1, #buttons do
        local button = buttons[settings.reverse and #buttons-i+1 or i]
        local parent = check(known(button:GetParent()))
        if not grid.guild then assert(parent == grid.host) end
        local saved = state.slots[button]
        if not saved then
            assert(not grid.active)
            saved = snapshot(button, parent)
            Grid.slotArt(state, button)
            state.slots[button] = saved
        else
            check(button, saved.parent)
            check(saved.count, button)
            assert(known(button:IsShown()) or saved.hidden)
            assert(known(button:GetNumPoints()) == 1 and matches(point(button), saved.target or saved.point))
        end
        -- Both native refreshers set icon visibility from the actual item.
        -- Search changes only the overlay. Never treat a dimmed item as free.
        saved.hide = compact and not known(check(button.icon, button):IsShown())
        if saved.hide then free = free+1 else visible[#visible+1] = button end
    end
    local summary = free > 0 and settings.empty == "summary"
    local slots = math.max(1, #visible + (summary and 1 or 0))
    local bounds = not grid.guild and B.BankWindow.bounds(grid) or nil
    local scale, position, layout = Grid.geometry(grid.host, slots, settings, bounds)
    if state.layout and (layout.width ~= state.layout.width or layout.height ~= state.layout.height
        or layout.bags ~= state.layout.bags) then
        -- Rebuild from the unstyled geometry, never from our previous size.
        Grid.release(grid)
        assert(not grid.active and not grid.blocked)
        return Grid.draw(grid, buttons)
    end
    state.layout = layout
    if not grid.active then
        prepare(grid, state)
        grid.active = state
        paint(grid, state)
    end
    if layout then B.BankWindow.place(grid) end
    for i, button in ipairs(visible) do
        assert(not grid.blocked)
        place(grid, button, state.slots[button], position(i, scale), scale)
    end
    for button, saved in pairs(state.slots) do
        assert(not grid.blocked)
        if known(button:IsShown()) == saved.hide then
            button:SetShown(not saved.hide)
            assert(known(button:IsShown()) ~= saved.hide)
            saved.hidden = saved.hide
            assert(not grid.blocked)
        end
    end
    if summary then
        local host = grid.host
        local tile = summaries[host] or W.CountSlot(host)
        summaries[host], state.tile = tile, tile
        tile:SetSize(37*scale, 37*scale)
        tile:SetCount(free, B.L.openSlots:format(free))
        tile:SetPoint(unpack(position(#visible+1, 1)))
        tile:Show()
    elseif state.tile then
        state.tile:Hide()
    end
end

local function restoreSlot(button, saved)
    check(saved.parent)
    check(button, saved.parent)
    check(saved.count, button)
    Grid.tile(button, false)
    if not near(known(button:GetScale()), saved.scale) then button:SetScale(saved.scale) end
    if not near(known(saved.count:GetScale()), saved.text) then saved.count:SetScale(saved.text) end
    -- A released pool button has no anchors. A reacquired one already has
    -- new native anchors and visibility. Never resurrect its previous page.
    if saved.retired or known(button:GetNumPoints()) == 0 then return end
    if saved.target and matches(point(button), saved.target) then
        check(saved.point[2])
        button:SetPoint(unpack(saved.point))
    end
    if saved.hidden and not known(button:IsShown()) then button:Show() end
end

local function restoreArt(region, saved)
    check(saved.parent)
    if known(check(region, saved.parent):GetAlpha()) == 0 then region:SetAlpha(saved.alpha) end
end

function Grid.release(grid, retired)
    local state = grid.active
    if not state then return end
    state.releasing = true
    if state.layout then B.BankWindow.stop(grid) end
    if retired then
        for _, saved in pairs(state.slots) do saved.retired = true end
    end
    if not pcall(check, grid.frame) or not pcall(check, grid.host) then return end
    if state.tile then state.tile:Hide() end
    for _, texture in ipairs(state.fills) do texture:Hide() end
    if state.controls then B.BankStyle.release(state) end
    if state.anchor then pcall(B.BankWindow.restore, grid, state) end
    for button, saved in pairs(state.slots) do
        if pcall(restoreSlot, button, saved) then state.slots[button] = nil end
    end
    for region, saved in pairs(state.art) do
        if pcall(restoreArt, region, saved) then state.art[region] = nil end
    end
    if not next(state.slots) and not next(state.art) and not state.controls and not state.anchor then grid.active = nil end
end
