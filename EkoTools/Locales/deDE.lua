if GetLocale() ~= "deDE" then return end
local _, T = ...
local L = T.L

L.travel = "Reisen"
L.paths = "Flugrouten"
L.hint = "Zeige auf ein Ziel für die geschätzte Flugzeit. Ein Balken zeigt die Restzeit. Abgeschlossene Flüge verbessern die Schätzung."
L.placement = "Position des Flugbalkens"
L.move = "Balken verschieben"
L.moveHint = "Ziehe das Beispiel an die gewünschte Position für diesen Account. Rechtsklick setzt sie zurück."
L.sample = "Ziehen zum Verschieben · Rechtsklick zum Zurücksetzen"
L.estimate = "Geschätzte Flugzeit · %s"
L.unknown = "Flugzeit unbekannt"
L.remaining = "Noch etwa %s von %s"
L.elapsed = "%s vergangen"
L.conflict = "%s zeigt ebenfalls Flugzeiten an. Deaktiviere %s hier, um einen zweiten Timer zu vermeiden."
L.credit = "Flugzeitdaten von InFlight."
