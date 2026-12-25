if GetLocale() ~= "deDE" then return end
local _, T = ...
local L = T.L

L.travel = "Reisen"
L.paths = "Flugrouten"
L.hint = "Zeige auf ein Ziel für die geschätzte Flugzeit. Im Flug siehst du Restzeit und Geschwindigkeit. Jeder beendete Flug verbessert die Schätzung."
L.placement = "Position des Flugbalkens"
L.move = "Balken verschieben"
L.moveHint = "Ziehe das Beispiel an die gewünschte Position für diesen Account. Rechtsklick setzt sie zurück."
L.sample = "Ziehen zum Verschieben · Rechtsklick zum Zurücksetzen"
L.estimate = "Geschätzte Flugzeit · %s"
L.unknown = "Flugzeit unbekannt"
L.remaining = "Noch etwa %s von %s"
L.elapsed = "%s vergangen"
L.speed = "%d yd/s"
L.conflict = "%s zeigt ebenfalls Flugzeiten an. Deaktiviere %s hier, um einen zweiten Timer zu vermeiden."
L.credit = "Flugzeitdaten von InFlight."

L.automation = "Automatik"
L.services = "Dienste automatisch öffnen"
L.servicesHint = "Öffnet Händler, Bank, Lehrer oder Flugkarte als einzige Option. Zum Aussetzen Umschalt halten. Automatische Reparatur und Verkauf gelten weiter."
L.serviceKeywords = "NSC Gespräch Verkäufer Bankier Flugmeister"
L.serviceConflict = "%s wählt ebenfalls Dialogoptionen. Deaktiviere %s hier, um eine doppelte Auswahl zu vermeiden."

L.ranks = "Zauberrang automatisch erhöhen"
L.ranksHint = "Stellt Zauber auf Aktionsleisten und in Klickbelegungen außerhalb des Kampfes auf den höchsten bekannten Rang um. Um einen niedrigeren Rang zu behalten, nutze ein Makro."
L.ranksMoved = "Auf den höchsten Rang umgestellt: %s."
L.rankKeywords = "Aktionsleiste Tasten Klickzauber Lehrer neuer Rang"
L.ranksConflict = "%s erhöht ebenfalls Zauberränge. Deaktiviere %s hier, um nur eine der Funktionen zu nutzen."

L.warnings = "Warnungen"
L.breath = "Warnung bei wenig Atem"
L.breathHint = "Spielt einen Ton ab und lässt eine Warnung am Atembalken blinken, sobald er unter Wasser auf 25 % fällt. Sie endet beim Auftauchen."
L.breathAlert = "Wenig Atem"
L.breathKeywords = "unter Wasser ertrinken tauchen schwimmen Atemluft"
L.breathConflict = "%s kann ebenfalls bei wenig Atem warnen. Deaktiviere %s hier, um doppelte Warnungen zu vermeiden."
