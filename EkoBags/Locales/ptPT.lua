if GetLocale() ~= "ptPT" then return end
local _, B = ...
local L = B.L

L.combined = "Bolsa única e pesquisa"
L.sort = "Ordenar ao abrir"
L.count = "Espaços livres"
L.sortNow = "Ordenar"
L.free = "%d / %d livres"
L.busy = "Ordenação suspensa. Fecha outras janelas e liberta o cursor."
L.unsupported = "Bolsa única indisponível. Os ajustes da Blizzard foram mantidos."
L.conflict = "%s está ativo. Considera desativar “%s” aqui para evitar duplicação."
L.hint = "Os números mudam a visualização. Ordenar move os itens. Passe o rato para ver detalhes."
