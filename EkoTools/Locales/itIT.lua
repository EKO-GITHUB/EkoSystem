if GetLocale() ~= "itIT" then return end
local _, T = ...
local L = T.L

L.travel = "Viaggi"
L.paths = "Rotte di volo"
L.hint = "Passa il puntatore su una destinazione per una stima. In volo la barra mostra il tempo rimanente e la velocità. I voli completati migliorano le stime."
L.placement = "Posizione barra di volo"
L.move = "Sposta barra"
L.moveHint = "Trascina l’anteprima per spostare la barra per tutto l’account. Clic destro per ripristinare la posizione."
L.sample = "Trascina per spostare · Clic destro per ripristinare"
L.estimate = "Durata stimata del volo · %s"
L.unknown = "Durata del volo sconosciuta"
L.remaining = "Restano circa %s su %s"
L.elapsed = "Tempo trascorso · %s"
L.speed = "%d yd/s"
L.conflict = "Anche %s mostra la durata dei voli. Disattiva %s qui per evitare un secondo timer."
L.credit = "Dati sulla durata dei voli forniti da InFlight."

L.dialogue = "Dialoghi"
L.services = "Apri servizi dei PNG"
L.servicesHint = "Apre negozio, banca, istruttore o mappa di volo se è l’unica scelta. Tieni premuto Maiusc per evitarlo. Restano valide riparazione e vendita automatiche."
L.serviceKeywords = "conversazione mercante venditore banchiere maestro di volo"
L.serviceConflict = "Anche %s sceglie i dialoghi. Disattiva %s qui per evitare una doppia selezione."
