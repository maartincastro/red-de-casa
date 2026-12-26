# Red de casa

**Lo que pasa por tu router, explicado para cualquiera.** Una app para Mac que mira tu red y te lo cuenta en palabras normales:

- **¿Quién está en casa?** Cada aparato con un nombre que se entiende («Cámara TP-Link», «PlayStation»), no con números raros.
- **¿Estoy seguro?** Una nota del 1 al 10 y qué hacer para mejorarla: cifrado del Wi-Fi, puertas abiertas hacia Internet, cortafuegos.
- **¿Me dan lo que pago?** Una prueba de velocidad comparada con tu tarifa, sin culpar a tu compañía cuando el freno es el Wi-Fi.
- **¿Qué tal me llega el Wi-Fi?** Señal, canal y banda, con cada palabra técnica explicada.

Todo se queda en tu Mac. La contraseña del router, si la das, va al llavero de macOS y solo se envía a tu router.

> Estado: primera versión. Lee cualquier red desde el Mac y, además, el panel del **ZTE H3600** (el router de Digi). Solo lee: no cambia nada en el router.

## Probarla

Necesitas macOS 14 o superior, Xcode 16 o superior y `xcodegen` (`brew install xcodegen`).

```bash
./red demo     # una casa inventada, sin tocar tu red
./red abrir    # tu red de verdad
```

## Cómo está hecha

| | |
|---|---|
| `Paquetes/RedKit` | Toda la lógica, sin red: diagnóstico en frases, nota de seguridad, fabricantes, lectores de `networkQuality` y `arp`, y un adaptador por router. |
| `App/` | SwiftUI. Una `FuenteDatos` para la demo y otra para el Mac real (CoreWLAN, `networkQuality`, `arp`, panel del router). |
| `UITests/` | Pruebas de punta a punta: abren la app en modo demo y la usan como una persona. |
| `scripts/guardian-privacidad.sh` | Impide que una MAC, una IP de casa o el nombre de un Wi-Fi reales lleguen al repo. Corre en cada commit y en la CI. |

### El harness (cómo se desarrolla con Claude Code)

El proyecto está montado para que un agente trabaje rápido sin romper nada ni filtrar datos:

- **`CLAUDE.md`**: las reglas del proyecto y las lecciones aprendidas. Cada corrección se convierte en regla y, si se puede, en prueba.
- **`./red`**: una palabra para cada cosa (`estado`, `tareas`, `test`, `e2e`, `privacidad`, `comprobar`).
- **Hook Stop**: antes de dar algo por terminado se pasan privacidad, lógica y punta a punta. Si falla, no se entrega.
- **Skills** en `.claude/skills/`: `/nueva-issue` (todo empieza en una issue con su plan), `/entregar` (comprobar, revisar, PR, CI, merge, historial) y `/nuevo-router` (cómo añadir un modelo capturando datos sin que salga nada real).
- **Subagente `revisor`** en `.claude/agents/`: revisa privacidad, lenguaje, coherencia de los textos y pruebas antes de cada PR.
- **Fixtures limpiadas**: respuestas con la forma exacta del router real y datos inventados, para probarlo todo sin tener el router delante.

```bash
./red comprobar   # lo mismo que la CI
```

## Licencia

MIT.
