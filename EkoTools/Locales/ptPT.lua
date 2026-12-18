if GetLocale() ~= "ptPT" then return end
local _, T = ...
local L = T.L

L.travel = "Viagens"
L.paths = "Rotas de voo"
L.hint = "Passa o cursor sobre um destino para ver a duração estimada. Em voo, a barra indica o tempo restante e a velocidade. Os voos concluídos melhoram a estimativa."
L.placement = "Posição da barra de voo"
L.move = "Mover barra"
L.moveHint = "Arrasta a pré-visualização para mover a barra nesta conta. Clica com o botão direito para repor a posição."
L.sample = "Arrasta para mover · Botão direito para repor"
L.estimate = "Duração estimada do voo · %s"
L.unknown = "Duração do voo desconhecida"
L.remaining = "Faltam cerca de %s de %s"
L.elapsed = "Tempo decorrido · %s"
L.speed = "%d yd/s"
L.conflict = "%s também mostra a duração dos voos. Desativa %s aqui para evitar um segundo temporizador."
L.credit = "Dados de duração dos voos fornecidos pelo InFlight."
