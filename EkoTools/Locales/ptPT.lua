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

L.automation = "Automação"
L.services = "Abrir serviços de PNJs"
L.servicesHint = "Abre a loja, o banco, o instrutor ou o mapa de voo se for a única opção. Mantém Shift premido para ignorar. Mantêm-se as opções de reparação e venda automáticas."
L.serviceKeywords = "conversa comerciante vendedor banqueiro mestre de voo"
L.serviceConflict = "%s também escolhe diálogos. Desativa %s aqui para evitar uma seleção dupla."

L.ranks = "Elevar grau dos feitiços"
L.ranksHint = "Muda os botões de feitiço e os atalhos de clique para o grau mais alto que conheces, fora de combate. Para manter um grau inferior, usa uma macro."
L.ranksMoved = "Mudado para o grau mais alto: %s."
L.rankKeywords = "barra de ação botões lançar com clique instrutor novo grau"
L.ranksConflict = "%s também eleva o grau dos feitiços. Desativa %s aqui para usar apenas um."

L.warnings = "Avisos"
L.breath = "Aviso de pouco fôlego"
L.breathHint = "Reproduz um som e faz piscar um aviso junto à barra de fôlego quando desce para 25% debaixo de água. Termina quando voltas à superfície."
L.breathAlert = "Pouco fôlego"
L.breathKeywords = "debaixo de água afogamento mergulho nadar respiração"
L.breathConflict = "%s também pode avisar sobre pouco fôlego. Desativa %s aqui para evitar dois avisos."
