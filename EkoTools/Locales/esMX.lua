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

L.dialogue = "Diálogos"
L.services = "Abrir servicios de PNJ"
L.servicesHint = "Abre la tienda, el banco, el instructor o el mapa de vuelo si es la única opción. Mantén Mayús para omitirlo. Se respetan la reparación y la venta automáticas."
L.serviceKeywords = "conversación vendedor mercader banquero maestro de vuelo"
L.serviceConflict = "%s también elige diálogos. Desactiva %s aquí para evitar elegir dos veces."
