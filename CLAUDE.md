# Red de casa: lo que Martín espera de este proyecto

App para Mac que explica a **cualquier persona** lo que pasa por su router: quién está conectado, si está segura y si le llega lo que paga. Repo **público** (portfolio): el código, el harness y la forma de trabajar se enseñan.

Léelo entero antes de tocar nada. Cada corrección de Martín se añade aquí como regla y, si se puede, como prueba.

## Reglas fijas
1. **Ningún dato real de una red entra en el repo.** Ni MAC, ni IP de casa, ni nombres de Wi-Fi, ni claves, ni nombres de aparatos. Para probar se usan las **fixtures limpiadas** (`Paquetes/RedKit/Tests/RedKitTests/Fixtures/`) y la casa inventada de `Demo.swift` (MAC `…:00:00:xx` o `02:…`, IP `10.20.30.x`). El guardián (`scripts/guardian-privacidad.sh`) lo vigila en cada commit y en la CI; si salta, se limpia el dato, **nunca** se desactiva ni se salta con `--no-verify`.
2. **Para cualquiera, sin jerga.** Cada pantalla responde una pregunta normal («¿Quién está en casa?», «¿Me dan lo que pago?»). Primero una frase con semáforo, luego el porqué y, si hay algo que hacer, el consejo. Las palabras técnicas llevan su explicación (`Termino` y `Glosario`). La MAC y la IP solo se ven al pedir detalles.
3. **Nunca culpar sin pruebas.** Por Wi-Fi no se puede decir que la compañía falla: solo una prueba por cable puede. Lo que no se ha comprobado con un router real se marca `// sin comprobar` en el código y se avisa en la app.
4. **Solo lee, nunca cambia el router** hasta que Martín lo decida en una issue. Cualquier cambio en un router real necesita confirmación explícita de la persona en la propia app.
5. **Solo Martín publica.** Repo sin colaboradores. Nada de releases, binarios descargables, posts ni la página del portfolio sin su orden. Commits con el correo `noreply` de GitHub (ya configurado en este repo), nunca el personal.
6. Antes de entregar, revisa que el resultado tenga sentido en el mundo real (regla general de Martín): cifras contrastadas, textos que no se contradicen, lo no comprobado marcado como tal.

## Cómo se trabaja
- **Todo pasa por una issue de GitHub** (plantilla `tarea`), en español: se abre antes de tocar código, el plan va como comentario, el commit la cita (`#N`) y al cerrar se comenta qué cambió y qué se midió, y se añade una línea a `docs/historial.md`. Skill: `/nueva-issue`.
- Rama `claude/<issue>-<slug>`, PR a `main`, CI en verde y merge. Sin pedir permiso para commits, PR o merge (regla de autonomía de Martín); sí para decisiones de producto, privacidad o dinero.
- Arranca con `./red estado` y `./red tareas`.
- Para entregar: skill `/entregar` (comprobar, revisar con el subagente `revisor`, PR, cerrar issue).
- Para un router nuevo: skill `/nuevo-router`.

## Cómo se comprueba
- `./red test`: lógica en `Paquetes/RedKit` (Swift Testing). Rápido, sin red. Cada regla de negocio tiene su prueba, con casos reales cuando los hay (p. ej. las medidas del 26/12/2026).
- `./red e2e`: XCUITest abre la app con `--demo` y la usa como una persona. Los elementos que mira llevan `accessibilityIdentifier`.
- `./red privacidad`: el guardián sobre todo el repo.
- `./red comprobar`: todo junto. **El hook Stop lo ejecuta antes de que Claude termine** y bloquea la entrega si falla (solo si el código cambió desde la última vez que pasó).
- La CI (`.github/workflows/ci.yml`) repite privacidad, lógica y punta a punta en un Mac de GitHub.

## Arquitectura
- `Paquetes/RedKit`: todo lo que se puede probar sin red. `Modelos`, `Diagnostico` (frases), `Seguridad` (nota 1–10), `Fabricantes` (MAC → «Cámara TP-Link»), `Lectores` (networkQuality, arp) y `Routers/` (un adaptador por modelo).
- `App/`: SwiftUI. `FuenteDatos` separa la demo (`FuenteDemo`) del Mac real (`FuenteMac`: CoreWLAN, `networkQuality -c`, `arp -an`, router). La contraseña del router va al llavero (`Llavero`).
- `project.yml` → `./red generar` crea el proyecto de Xcode (no se versiona).
- Sin sandbox: necesita ejecutar `networkQuality` y `arp`, que vienen con macOS.

## Datos comprobados
- 2026-12-26, ZTE H3600 V9 (`V9.0.0P4_DIGI`): formato XML de respuestas, páginas `menuView` + `menuData`, inicio de sesión con `SHA-256(contraseña + login_token)`. Cifrado visto: `11i` + `PSKAuthentication` + `AESEncryption` = WPA2. Firewall visto: `Middle`. El resto de valores están deducidos: `// sin comprobar`.
- CoreWLAN da señal, ruido, canal, ancho y velocidad del enlace **sin** permiso de ubicación; el nombre de la red (SSID) sí lo necesita y no lo usamos.
- `networkQuality -c` da `dl_throughput` y `ul_throughput` en bits/s y `base_rtt` en ms.

## Lecciones (no repetir)
- 2026-12-26: dije que el Wi-Fi limitaba a unos 350–400 Mb/s porque el enlace iba a 576 Mb/s. Diez minutos después la misma conexión dio 713 Mb/s: la velocidad del enlace cambia cada segundo y la de envío no limita la bajada. Por eso el diagnóstico de velocidad no usa la velocidad del enlace para culpar a nadie.
