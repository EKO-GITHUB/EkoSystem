local _, T = ...
local E, L = EkoSystem, T.L
local W = E.Widgets

function T.Time(seconds)
    return ("%d:%02d"):format(math.floor(seconds / 60), seconds % 60)
end

local function position(bar)
    local saved = E.Profiles.get(E.db, E.context, T.name, "account", "barPosition")
    local x, y = 0.5, 0.82
    if type(saved) == "table" and T.number(saved.x) and T.number(saved.y) then
        x, y = saved.x, saved.y
    end
    local width, height = UIParent:GetWidth(), UIParent:GetHeight()
    x = math.max(bar:GetWidth()/2, math.min(width-bar:GetWidth()/2, width*x))
    y = math.max(bar:GetHeight(), math.min(height, height*y))
    bar:ClearAllPoints()
    bar:SetPoint("TOP", UIParent, "BOTTOMLEFT", x, y)
end

local function render(bar, title, detail, fraction, speed)
    if not bar:IsShown() or bar.last ~= detail or bar.lastSpeed ~= speed or bar.dirty then
        local value = speed and L.speed:format(speed)
        if not bar:Layout(title, detail, value) then return bar:Hide() end
        bar.last, bar.lastSpeed = detail, speed
        position(bar)
        bar.dirty = nil
    end
    bar:SetProgress(fraction)
    bar:Show()
end

function T.Display(route, elapsed, speed)
    if not T.bar then T.bar = W.ProgressBar() end
    local total = route.seconds
    local detail
    if total and elapsed < total then
        detail = L.remaining:format(T.Time(math.ceil(total-elapsed)), T.Time(total))
    else
        detail = L.elapsed:format(T.Time(math.floor(elapsed)))
    end
    render(T.bar, route.name, detail, total and elapsed / total, speed)
end

-- Only a sample opened from settings accepts input. A flight is never
-- required to place the bar and moving it cannot interact with a taxi.
local sample, dragging
function T.CancelSample()
    if not sample then return end
    if dragging then sample:StopMovingOrSizing() end
    dragging = nil
    sample:UnregisterAllEvents()
    sample:Hide()
end

local function makeSample(button)
    sample = W.ProgressBar()
    T.sample = sample
    sample:SetFrameStrata("DIALOG")
    sample:SetMovable(true)
    sample:EnableMouse(true)
    sample:RegisterForDrag("LeftButton")
    sample:SetScript("OnEvent", T.CancelSample)
    button:HookScript("OnHide", T.CancelSample)
    sample:SetScript("OnDragStart", function(self)
        if InCombatLockdown() or not self:IsVisible() then return end
        dragging = true
        self:StartMoving()
    end)
    sample:SetScript("OnDragStop", function(self)
        if not dragging then return end
        dragging = nil
        self:StopMovingOrSizing()
        local x, y = self:GetLeft(), self:GetTop()
        T.CancelSample()
        if not T.number(x) or not T.number(y) then return end
        E.Edit(T, "account", "barPosition", {
            x = (x + self:GetWidth()/2) / UIParent:GetWidth(), y = y / UIParent:GetHeight(),
        })
    end)
    sample:SetScript("OnMouseUp", function(self, buttonName)
        if buttonName == "RightButton" and self:IsVisible() and not InCombatLockdown() then
            T.CancelSample()
            E.Edit(T, "account", "barPosition", nil)
        end
    end)
end

function T.MoveBar(button)
    if T.bar and T.bar:IsShown() then
        W.Message(T.name, E.L.unavailable)
        return
    end
    if not sample then makeSample(button) end
    if sample:IsShown() then return T.CancelSample() end
    sample:SetFrameLevel(button:GetFrameLevel()+16)
    E.Listen(sample, "PLAYER_REGEN_DISABLED")
    E.Listen(sample, "UI_SCALE_CHANGED")
    E.Listen(sample, "DISPLAY_SIZE_CHANGED")
    render(sample, L.sample, L.remaining:format("1:20", "2:00"), 1/3, 30)
    if not sample:IsShown() then T.CancelSample() end
end
