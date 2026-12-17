return function(s, forever, locale)
    local env = s.env
    s.group, s.saved, s.spec, s.build = 1, 17, 257, "AAA"

    env.WOW_PROJECT_CAMELOT = forever and 18 or nil
    env.WOW_PROJECT_ID = forever and 18 or 1
    env.GetLocale = function() return locale end
    env.GetBuildInfo = function() return forever and "1.60.1" or "12.1.7", "test", "", forever and 16001 or 120107 end
    s.messages = {}
    env.print = function(line) s.messages[#s.messages+1] = line end

    env.UnitGUID = function() return "Player-1" end
    env.UnitName = function() return "Iris" end
    env.GetRealmName = function() return s.realm or "Haven" end
    env.GetMoney = function() return s.money or 0 end
    env.UnitClass = function() return "Priest", "PRIEST" end
    local colors = { PRIEST = "ffffffff", MAGE = "ff3fc7eb" }
    env.C_ClassColor = { GetClassColor = function(class) return colors[class] end }
    env.C_ColorUtil = { WrapTextInColor = function(name, color) return "|c" .. color .. name .. "|r" end }
    env.InCombatLockdown = function() return s.combat end
    env.GetCursorInfo = function() return s.cursor end
    env.GetMoneyString = function(value) return tostring(value) end

    env.C_SpecializationInfo = {
        GetSpecialization = function() return 2 end,
        GetSpecializationInfo = function() return s.spec, "Holy", nil, nil, "HEALER" end,
        GetActiveSpecGroup = function() return s.group end,
        GetCombatConfigIDForSpecGroup = function(group) return group+10 end,
    }
    env.C_ClassTalents = {
        GetLastSelectedSavedConfigID = function() return s.saved end,
        GetActiveConfigID = function() return 100 end,
    }
    env.C_Traits = {
        GenerateImportString = function() return s.build end,
        GetConfigInfo = function() return { name = "Raid" } end,
    }
end
