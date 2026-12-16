if GetLocale() ~= "frFR" then return end
local _, B = ...
local L = B.L

L.combined = "Inventaire EKO"
L.backpack = "Sac à dos"
L.bag = "Sac %d"
L.reagents = "Composants"
L.hint = "Les numéros modifient l’affichage. Le tri déplace les objets. Survolez un réglage pour en savoir plus."
L.sort = "Trier à l’ouverture"
L.count = "Places libres"
L.sortNow = "Trier"
L.free = "%d / %d libres"
L.busy = "Tri suspendu. Fermez les autres fenêtres et libérez le curseur."
L.unsupported = "Sac unique indisponible. Les réglages de Blizzard sont conservés."
L.conflict = "%s est chargé. Désactivez éventuellement « %s » ici pour éviter un doublon."
