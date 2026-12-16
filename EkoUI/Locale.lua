local _, E = ...
_G.EkoUI = E
E.L = {}
local german = GetLocale() == "deDE"

function E.Text(key, english, deutsch)
    E.L[key] = german and deutsch or english
end

local text = E.Text
text("title", "EkoSystem", "EkoSystem")
text("empty", "Install a feature module such as EkoBags to begin.", "Installiere zuerst ein Modul wie EkoBags.")
text("edit", "Edit settings for", "Einstellungen für")
text("account", "Account", "Account")
text("role", "Role", "Rolle")
text("class", "Class", "Klasse")
text("spec", "Specialization", "Spezialisierung")
text("character", "Character", "Charakter")
text("slot", "Talent slot", "Talentgruppe")
text("loadout", "Saved loadout", "Talentvorlage")
text("build", "Exact build", "Exakte Talente")
text("default", "Default", "Standard")
text("inherit", "Inherit", "Erben")
text("yes", "On", "An")
text("no", "Off", "Aus")
text("auto", "Automatic", "Automatisch")
text("TANK", "Tank", "Tank")
text("HEALER", "Healer", "Heilung")
text("DAMAGER", "Damage", "Schaden")
text("preset", "Role for this module", "Rolle für dieses Modul")
text("preview", "Preview", "Vorschau")
text("apply", "Apply", "Übernehmen")
text("undo", "Undo", "Rückgängig")
text("back", "Cancel", "Abbrechen")
text("active", "Active", "Aktiv")
text("source", "Active value  /  source", "Aktiver Wert  /  Quelle")
text("unavailable", "Unavailable in this context", "Hier nicht verfügbar")
text("priority", "Lower rows take priority. Inherit removes one override.", "Untere Ebenen haben Vorrang. Erben entfernt eine Anpassung.")
text("locked", "Changes pause during combat.", "Änderungen sind im Kampf gesperrt.")
text("changed", "Context changed. Review your selection.", "Profil geändert. Bitte Auswahl prüfen.")
text("previewNote", "Preview for %s  ·  %s. Only this module will change.", "Vorschau für %s  ·  %s. Nur dieses Modul wird geändert.")
text("binding", "Applies to %s. Talent edits keep this binding.", "Gilt für %s. Talentänderungen behalten diese Zuordnung.")
text("failed", "Module unavailable. See the Lua error log.", "Modul nicht verfügbar. Siehe Lua-Fehlerprotokoll.")
text("versionError", "Newer saved settings detected. Update the addon.", "Neuere Einstellungen gefunden. Bitte aktualisieren.")
text("close", "Close", "Schließen")
text("open", "Open EkoSystem", "EkoSystem öffnen")
