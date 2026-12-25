if GetLocale() ~= "frFR" then return end
local _, T = ...
local L = T.L

L.travel = "Voyages"
L.paths = "Trajets aériens"
L.hint = "Survolez une destination pour estimer la durée du vol. En vol, la barre indique le temps restant et la vitesse. Chaque vol terminé affine les estimations."
L.placement = "Position de la barre de vol"
L.move = "Déplacer la barre"
L.moveHint = "Faites glisser l’aperçu pour le déplacer sur ce compte. Un clic droit rétablit sa position par défaut."
L.sample = "Glisser pour déplacer · Clic droit pour réinitialiser"
L.estimate = "Durée de vol estimée · %s"
L.unknown = "Durée de vol inconnue"
L.remaining = "Il reste environ %s sur %s"
L.elapsed = "Temps écoulé · %s"
L.speed = "%d yd/s"
L.conflict = "%s affiche aussi la durée des vols. Désactivez %s ici pour éviter un second minuteur."
L.credit = "Durées de vol fournies par InFlight."

L.automation = "Automatisation"
L.services = "Accès direct aux services"
L.servicesHint = "Ouvre la boutique, la banque, le maître ou la carte de vol si c’est le seul choix. Maintenez Maj pour passer. Les réglages de réparation et vente auto s’appliquent."
L.serviceKeywords = "PNJ discussion marchand vendeur banquier maître de vol"
L.serviceConflict = "%s choisit aussi les dialogues. Désactivez %s ici pour éviter une double sélection."

L.ranks = "Améliorer les rangs des sorts"
L.ranksHint = "Passe les boutons de sort et les raccourcis de clic au plus haut rang que vous connaissez, hors combat. Pour garder un rang inférieur, utilisez une macro."
L.ranksMoved = "Passage au rang le plus élevé : %s."
L.rankKeywords = "barre d’action boutons incantation au clic maître nouveau rang"
L.ranksConflict = "%s améliore aussi les rangs des sorts. Désactivez %s ici pour n’en utiliser qu’un."

L.warnings = "Alertes"
L.breath = "Alerte de souffle faible"
L.breathHint = "Joue un son et fait clignoter une alerte près de la barre de souffle quand elle tombe à 25 % sous l’eau. L’alerte cesse à la surface."
L.breathAlert = "Souffle faible"
L.breathKeywords = "sous l’eau noyade plonger nager respiration"
L.breathConflict = "%s peut aussi signaler un souffle faible. Désactivez %s ici pour éviter deux alertes."
