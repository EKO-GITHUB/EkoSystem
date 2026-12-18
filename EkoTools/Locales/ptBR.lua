if GetLocale() ~= "ptBR" then return end
local _, T = ...
local L = T.L

L.travel = "Viagens"
L.paths = "Rotas de voo"
L.hint = "Passe o cursor sobre um destino para ver a duração estimada. Em voo, a barra mostra o tempo restante e a velocidade. Voos concluídos melhoram a estimativa."
L.placement = "Posição da barra de voo"
L.move = "Mover barra"
L.moveHint = "Arraste a prévia para mover a barra nesta conta. Clique com o botão direito para restaurar a posição."
L.sample = "Arraste para mover · Botão direito para restaurar"
L.estimate = "Duração estimada do voo · %s"
L.unknown = "Duração do voo desconhecida"
L.remaining = "Restam cerca de %s de %s"
L.elapsed = "Tempo decorrido · %s"
L.speed = "%d yd/s"
L.conflict = "%s também mostra a duração dos voos. Desative %s aqui para evitar um segundo cronômetro."
L.credit = "Dados de duração dos voos fornecidos pelo InFlight."
