return function(newClient, eq)
    for _, combined in ipairs({ false, true }) do
        local s = newClient()
        local g, slots = s.env, s.addBag(0, 2)
        s.savedCombined, s.combined = combined, combined
        if combined then
            -- An existing native combined layout requires no override API.
            g.C_CVar.SetTempCVar, g.C_CVar.RemoveTempCVar = nil, nil
        end
        local recipe = s.item(2, 2553, 1, 0)
        local uses = 0
        local function nativeClick(self, button)
            if button == "RightButton" then g.C_Container.UseContainerItem(self:GetBagID(), self:GetID()) end
        end
        slots[2]:SetScript("OnClick", nativeClick)
        g.C_Container.UseContainerItem = function(bag, slot)
            eq(s.managerWritten, nil)
            eq(s.contents[bag][slot], recipe)
            uses = uses+1
        end
        local E, B = s.load(false, "EkoMerchants")
        s.fire("PLAYER_LOGIN")
        eq(s.managerWritten, nil)
        eq(B.active, true)
        eq(s.savedCombined, combined)
        eq(s.combined, true)
        g.ContainerFrame_GenerateFrame(g.ContainerFrameCombinedBags)
        s.tick()
        s.fire("ITEM_DATA_LOAD_RESULT", recipe.itemID, true)
        E.Edit(B, "account", "reverse", true)
        s.tick()
        eq(slots[2].handlers.OnClick, nativeClick)
        eq(uses, 0)
        s.mouseDown(slots[2], "RightButton")
        slots[2].handlers.OnClick(slots[2], "RightButton")
        eq(uses, 1)
        g.SlashCmdList.EKOSYSTEM("reset all")
        E.Undo()
        B:Disable()
        B:Disable()
        eq(s.setCombined, combined and 0 or 1)
        eq(s.removeCombined, combined and 0 or 1)
        eq(s.combined, combined)
        eq(s.savedCombined, combined)
        eq(uses, 1)
        eq(#s.errors, 0)
    end

    -- A later player choice must survive refresh, combat and disable.
    for _, combined in ipairs({ false, true }) do
        local s = newClient()
        s.savedCombined, s.combined = combined, combined
        local E, B, M = s.load()
        s.fire("PLAYER_LOGIN")
        local writes, merchantRefresh = s.setCombined, 0
        M.Apply = function() merchantRefresh = merchantRefresh+1 end
        local function native(enabled)
            s.combined, s.savedCombined, s.tempCombined = enabled, enabled, nil
            s.fire("USE_COMBINED_BAGS_CHANGED", enabled)
        end
        s.combat = true
        native(false)
        s.tick()
        eq(B.active, true)
        s.combat = false
        s.fire("PLAYER_REGEN_ENABLED")
        eq(B.active, false)
        eq(merchantRefresh, 0)
        E.Refresh()
        eq(B.active, false)
        eq(s.setCombined, writes)
        native(true)
        s.tick()
        eq(B.active, true)
        eq(merchantRefresh, 1)
        native(false)
        native(true)
        B:Disable()
        s.tick()
        eq(B.active, false)
        eq(s.removeCombined, 0)
        eq(s.savedCombined, true)
        eq(s.combined, true)
    end

    local s = newClient()
    local E, B = s.load()
    s.fire("PLAYER_LOGIN")
    B:Disable()
    E.Refresh()
    eq(s.setCombined, 2)
    s.savedCombined = true -- preference changed underneath a temporary override
    s.fire("PLAYER_LOGOUT")
    eq(s.removeCombined, 2)
    eq(s.combined, true)

    for _, reason in ipairs({ "missing", "locked", "secure", "readonly", "secret", "stale",
        "throw", "noop", "late", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
        local s = newClient()
        local c, attempts = s.env.C_CVar, 0
        if reason == "missing" then c.RemoveTempCVar = nil
        elseif reason == "stale" then s.savedCombined = true
        elseif reason == "secret" then
            local secret = {}
            s.env.issecretvalue = function(value) return value == secret end
            c.GetCVarInfo = function() return "0", "0", false, false, false, secret, false end
        else
            c.GetCVarInfo = function(key)
                return c.GetCVarBool(key) and "1" or "0", "0", false, false,
                    reason == "locked", reason == "secure", reason == "readonly"
            end
        end
        c.SetTempCVar = function()
            attempts = attempts + 1
            if reason == "throw" then error("failed") end
            if reason == "late" then s.tempCombined = true end
            if reason:match("^ADDON_") then s.fire(reason, "EkoBags", "C_CVar.SetTempCVar()") end
        end
        local E, B = s.load()
        s.fire("PLAYER_LOGIN")
        E.Refresh()
        eq(B.active, false)
        eq(s.managerWritten, nil)
        eq(s.removeCombined, reason == "late" and 1 or 0)
        local write = reason == "throw" or reason == "noop" or reason == "late" or reason:match("^ADDON_")
        eq(attempts, write and 1 or 0)
        eq(s.tempCombined, nil)
        eq(#s.errors, 0)
    end

    for _, reason in ipairs({ "throw", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }) do
        local s = newClient()
        local E, B = s.load()
        s.fire("PLAYER_LOGIN")
        s.env.C_CVar.RemoveTempCVar = function()
            s.removeCombined = s.removeCombined + 1
            if reason == "throw" then error("failed") end
            s.fire(reason, "EkoBags", "RemoveTempCVar()")
        end
        B:Disable()
        E.Refresh()
        B:Disable()
        eq(s.removeCombined, 1)
        eq(s.setCombined, 1)
        eq(s.savedCombined, false)
        eq(B.active, false)
        eq(#s.errors, 0)
    end
end
