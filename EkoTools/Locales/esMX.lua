if GetLocale() ~= "esMX" then return end
local _, T = ...
local L = T.L

L.travel = "Viajes"
L.paths = "Rutas de vuelo"
L.hint = "Pasa el cursor sobre un destino para ver la duración estimada. En vuelo verás el tiempo restante y la velocidad. Cada vuelo completado mejora la estimación."
L.placement = "Posición de la barra de vuelo"
L.move = "Mover barra"
L.moveHint = "Arrastra la muestra para colocarla en toda la cuenta. Haz clic derecho para restablecer la posición."
L.sample = "Arrastra para mover · Clic derecho para restablecer"
L.estimate = "Duración estimada del vuelo · %s"
L.unknown = "Duración desconocida"
L.remaining = "Quedan unos %s de %s"
L.elapsed = "Tiempo transcurrido · %s"
L.speed = "%d yd/s"
L.conflict = "%s también muestra los tiempos de vuelo. Desactiva %s aquí para evitar un segundo temporizador."
L.credit = "Datos de tiempos de vuelo de InFlight."
