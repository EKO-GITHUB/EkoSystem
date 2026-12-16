if GetLocale() ~= "ptBR" then return end
local _, B = ...
local L = B.L

L.combined = "Bolsa única e busca"
L.sort = "Ordenar ao abrir"
L.count = "Espaços livres"
L.sortNow = "Ordenar"
L.free = "%d / %d livres"
L.busy = "Ordenação suspensa. Feche outras janelas e libere o cursor."
L.unsupported = "Bolsa única indisponível. Os ajustes da Blizzard foram mantidos."
L.conflict = "%s está ativo. Considere desativar “%s” aqui para evitar duplicação."
L.hint = "Os números mudam a exibição. Ordenar move os itens. Passe o mouse para ver detalhes."
