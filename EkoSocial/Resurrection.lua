local _, S = ...
local L = S.L
local resurrection = {
    key = "resurrection", label = L.resurrection, help = L.resurrectionHint,
    events = { "RESURRECT_REQUEST", "PLAYER_ALIVE", "PLAYER_UNGHOST" },
}
S.resurrection = resurrection
local request, accepted, timer, hooked

function resurrection.reset()
    if timer then timer:Cancel() end
    request, accepted, timer = nil, nil, nil
end

local function accept()
    if not request or not resurrection.active then return end
    -- Observe Blizzard's acceptance only. A decline, release or corpse run
    -- on its own must never generate a thank-you.
    accepted = true
    timer:Cancel()
    timer = C_Timer.NewTimer(10, resurrection.reset)
end

function resurrection.available()
    if not (hooksecurefunc and AcceptResurrect and DeclineResurrect and ResurrectGetOfferer
        and ResurrectHasSickness and IsInGroup) then return false end
    if hooked == nil then
        hooked = pcall(hooksecurefunc, "AcceptResurrect", accept)
            and pcall(hooksecurefunc, "DeclineResurrect", resurrection.reset)
    end
    return hooked
end

local function inviter(name)
    if not S.text(name) or name == EkoSystem.context.labels.character or name ~= S.read(ResurrectGetOfferer)
        or S.read(ResurrectHasSickness) ~= false or S.read(UnitIsDeadOrGhost, "player") ~= true then return end
    for _, unit in ipairs({ "target", "mouseover" }) do
        local person = S.person(S.read(UnitGUID, unit), unit)
        if person and S.matches(person, name) then return person end
    end
    -- No GUID in RESURRECT_REQUEST. A matching named offer can be attributed
    -- without a unit token only when solo in both group categories.
    local person = { name = name }
    if S.outside(person) then return person end
end

function resurrection.handle(event, name)
    if event == "RESURRECT_REQUEST" then
        resurrection.reset()
        request = inviter(name)
        if request then timer = C_Timer.NewTimer(60, resurrection.reset) end
    elseif request and S.read(UnitIsDeadOrGhost, "player") == false then
        if accepted and S.outside(request) then S.offer(resurrection, request, L.resurrection, L.raised) end
        resurrection.reset()
    end
end
