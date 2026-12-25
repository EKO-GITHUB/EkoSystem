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

L.automation = "Automatización"
L.services = "Abrir servicios de PNJ"
L.servicesHint = "Abre la tienda, el banco, el instructor o el mapa de vuelo si es la única opción. Mantén Mayús para omitirlo. Se respetan la reparación y la venta automáticas."
L.serviceKeywords = "conversación vendedor mercader banquero maestro de vuelo"
L.serviceConflict = "%s también elige diálogos. Desactiva %s aquí para evitar elegir dos veces."

L.ranks = "Subir rango de hechizos"
L.ranksHint = "Cambia los botones de hechizo y las asignaciones de clic al rango más alto que conoces, fuera de combate. Para conservar un rango inferior, usa una macro."
L.ranksMoved = "Cambiado al rango más alto: %s."
L.rankKeywords = "barra de acción botones lanzar con clic instructor nuevo rango"
L.ranksConflict = "%s también sube el rango de los hechizos. Desactiva %s aquí para usar solo uno."

L.warnings = "Avisos"
L.breath = "Aviso de poco aliento"
L.breathHint = "Reproduce un sonido y muestra un aviso parpadeante junto a la barra de aliento cuando baja al 25% bajo el agua. Termina al salir a la superficie."
L.breathAlert = "Poco aliento"
L.breathKeywords = "bajo el agua ahogarse bucear nadar respiración"
L.breathConflict = "%s también puede avisar de que queda poco aliento. Desactiva %s aquí para evitar dos avisos."
