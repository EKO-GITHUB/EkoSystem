local fixture = dofile("tests/social/client.lua")
return function(newClient, eq, forever)
    local s = newClient()
    local x, g = fixture(s), s.env
    local E, S = x.load("buffs")
    s.bindings.R = "EKOSOCIAL_RESPOND"
    E.Widgets.ApplyFont(nil, 20)

    -- A single font file loses the native family's per-alphabet faces.
    g.UnitNameFromGUID = function() return "Алёна", "Заря" end
    x.buff()
    local panel = g.EkoSocialPrompt
    local multilingual = panel.preview
    local reply = S.L.kings:format(forever and "Алёна Заря" or "Алёна")
    eq(multilingual.text, "/e " .. reply)
    eq(multilingual.fontPath, nil)
    eq(multilingual.fontTemplate, "SystemFont_Med1")
    eq(multilingual.fontSize, 20)
    eq(multilingual.wordWrap and multilingual.nonSpaceWrap, true)
    eq(multilingual:GetStringHeight() <= multilingual:GetHeight(), true)
    E.Widgets.ApplyFont("AddOns/Aurora.ttf", 16)
    eq(multilingual.fontSize, 16)
    eq(multilingual.fontPath, nil)
    eq(panel.send.label.fontPath, "AddOns/Aurora.ttf")
    s.clickButton(panel.send)
    eq(x.messages[1], reply)

    x.advance(600)
    g.UnitNameFromGUID = function() return "Aldric", "Dawn" end
    x.buff()
    local regular = panel.preview
    eq(multilingual:IsVisible(), false)
    eq(regular:IsVisible(), true)
    eq(regular.fontPath, "AddOns/Aurora.ttf")
    x.advance(600)
    g.UnitNameFromGUID = function() return "小星" end
    x.buff()
    eq(regular:IsVisible(), false)
    eq(panel.preview, multilingual)
    eq(multilingual:IsVisible(), true)
    eq(multilingual.text, "/e " .. S.L.kings:format("小星"))
    eq(multilingual.fontPath, nil)
    multilingual.truncated = true
    s.key("R")
    eq(#x.messages, 1)

    x.advance(600)
    g.UnitNameFromGUID = function() return "Éloïse" end
    x.buff()
    eq(S.pending, nil)
    eq(panel:IsVisible(), false)
    multilingual.truncated = false
    multilingual.SetFontHeight = false
    E.Widgets.ApplyFont("AddOns/Aurora.ttf", 12)
    x.buff()
    eq(multilingual:IsVisible(), true)
    eq(multilingual.fontPath, nil)
    eq(multilingual.text, "/e " .. S.L.kings:format("Éloïse"))
    eq(#E.Diagnostics.List(), 0)
    eq(#s.errors, 0)
end
