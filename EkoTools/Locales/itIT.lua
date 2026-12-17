if GetLocale() ~= "itIT" then return end
local _, T = ...
local L = T.L

L.travel = "Viaggi"
L.paths = "Rotte di volo"
L.hint = "Passa il puntatore su una destinazione per una stima. Una barra mostra il tempo rimanente. I voli completati migliorano le stime."
L.placement = "Posizione barra di volo"
L.move = "Sposta barra"
L.moveHint = "Trascina l’anteprima per spostare la barra per tutto l’account. Clic destro per ripristinare la posizione."
L.sample = "Trascina per spostare · Clic destro per ripristinare"
L.estimate = "Durata stimata del volo · %s"
L.unknown = "Durata del volo sconosciuta"
L.remaining = "Restano circa %s su %s"
L.elapsed = "Tempo trascorso · %s"
L.conflict = "Anche %s mostra la durata dei voli. Disattiva %s qui per evitare un secondo timer."
L.credit = "Dati sulla durata dei voli forniti da InFlight."
