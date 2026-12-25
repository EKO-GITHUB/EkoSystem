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

L.automation = "Automação"
L.services = "Abrir serviços de PNJs"
L.servicesHint = "Abre a loja, o banco, o instrutor ou o mapa de voo se for a única opção. Segure Shift para ignorar. As opções de reparo e venda automáticos continuam valendo."
L.serviceKeywords = "conversa comerciante vendedor banqueiro mestre de voo"
L.serviceConflict = "%s também escolhe diálogos. Desative %s aqui para evitar uma seleção dupla."

L.ranks = "Elevar grau dos feitiços"
L.ranksHint = "Troca os botões de feitiço e os atalhos de clique para o maior grau que você conhece, fora de combate. Para manter um grau menor, use uma macro."
L.ranksMoved = "Trocado para o maior grau: %s."
L.rankKeywords = "barra de ação botões lançar com clique instrutor novo grau"
L.ranksConflict = "%s também eleva o grau dos feitiços. Desative %s aqui para usar apenas um."

L.warnings = "Avisos"
L.breath = "Aviso de pouco fôlego"
L.breathHint = "Toca um som e pisca um aviso perto da barra de fôlego quando ela cai para 25% debaixo d’água. Termina quando você volta à superfície."
L.breathAlert = "Pouco fôlego"
L.breathKeywords = "debaixo d’água afogamento mergulho nadar respiração"
L.breathConflict = "%s também pode avisar sobre pouco fôlego. Desative %s aqui para evitar dois avisos."
