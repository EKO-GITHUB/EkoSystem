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

L.automation = "Automazione"
L.services = "Apri servizi dei PNG"
L.servicesHint = "Apre negozio, banca, istruttore o mappa di volo se è l’unica scelta. Tieni premuto Maiusc per evitarlo. Restano valide riparazione e vendita automatiche."
L.serviceKeywords = "conversazione mercante venditore banchiere maestro di volo"
L.serviceConflict = "Anche %s sceglie i dialoghi. Disattiva %s qui per evitare una doppia selezione."

L.ranks = "Aggiorna grado incantesimi"
L.ranksHint = "Porta i pulsanti degli incantesimi e le associazioni dei clic al grado più alto che conosci, fuori dal combattimento. Per tenere un grado inferiore, usa una macro."
L.ranksMoved = "Portato al grado più alto: %s."
L.rankKeywords = "barra delle azioni pulsanti lancio con clic istruttore nuovo grado"
L.ranksConflict = "Anche %s aggiorna il grado degli incantesimi. Disattiva %s qui per usarne solo uno."

L.warnings = "Avvisi"
L.breath = "Avviso fiato in esaurimento"
L.breathHint = "Riproduce un suono e fa lampeggiare un avviso vicino alla barra del fiato quando scende al 25% sott’acqua. Termina quando riemergi."
L.breathAlert = "Poco fiato"
L.breathKeywords = "sott’acqua annegare immersione nuotare respiro"
L.breathConflict = "Anche %s può avvisare quando resta poco fiato. Disattiva %s qui per evitare due avvisi."
