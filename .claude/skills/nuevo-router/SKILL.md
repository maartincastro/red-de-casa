---
name: nuevo-router
description: Añade soporte para leer el panel de un modelo de router nuevo en red-de-casa, con fixtures limpiadas y pruebas. Úsala cuando haya que leer un router que aún no está en Paquetes/RedKit/Sources/RedKit/Routers.
---

# Nuevo router

El ZTE H3600 (`Routers/ZTEH3600.swift`) es el ejemplo de referencia.

1. **Mirar sin tocar.** Con la persona dentro del panel (ella pone la contraseña: tú nunca la escribes), abre el navegador integrado y apunta qué peticiones hace cada página (`read_network_requests`). Solo lectura: no pulses Guardar ni Aplicar.
2. **Capturar limpiando en el origen.** Al pedir las respuestas desde la página, sustituye ya en JavaScript MAC, IP, IPv6, nombres de red, nombres de aparatos y cualquier clave por marcadores. Lo crudo nunca se escribe a disco dentro del repo (si hace falta, `capturas-reales/`, que está en `.gitignore`).
3. **Fixtures inventadas** en `Tests/RedKitTests/Fixtures/<modelo>/`, con la misma forma que las reales y los datos de la casa de la demo (`Demo.swift`): MAC `…:00:00:xx` o `02:…`, IP `10.20.30.x`.
4. **Adaptador** en `Routers/<Modelo>.swift`: interpretación pura (respuesta → `Aparato`, `ConfiguracionRouter`) separada del cliente HTTP. Cada valor que no hayas visto en un router real lleva `// sin comprobar`.
5. **Pruebas** en `Tests/RedKitTests/<Modelo>Tests.swift`: aparatos, configuración, sesión caducada, inicio de sesión y XML o JSON roto. Añade un caso que compare con `Demo.router` cuando aplique.
6. Documenta en `CLAUDE.md` (Datos comprobados) qué firmware se vio y cuándo.
7. `./red comprobar` y `/entregar`.
