---
name: nueva-issue
description: Abre una issue de GitHub en red-de-casa para cualquier petición de Martín, antes de tocar código, con el plan como comentario. Úsala siempre que empiece una tarea nueva en este repo, por pequeña que sea.
---

# Nueva issue

1. Mira si ya existe: `gh issue list --search "<palabras clave>" --state all`. Si existe, trabaja en esa.
2. Ábrela con la plantilla `tarea` (`.github/ISSUE_TEMPLATE/tarea.md`), en español y para cualquiera:
   ```bash
   gh issue create --title "<Área>: <qué cambia, en palabras normales>" --label "<área>" --body-file <archivo>
   ```
   Áreas (etiquetas): `aparatos`, `seguridad`, `velocidad`, `wifi`, `router`, `interfaz`, `harness`, `privacidad`.
3. Cuerpo: **Para quién y por qué** (la pregunta normal que responde), **Qué se ve al terminar**, **Cómo se comprueba** (qué prueba nueva, unitaria o e2e) y **Datos sin comprobar** (lo que se deduce y no se ha visto en un router real).
4. Comenta el plan (`gh issue comment N --body-file …`): archivos que tocas, pruebas que añades y riesgos de privacidad. Si cambia el producto, la privacidad o cuesta dinero, pregunta a Martín antes de seguir; si no, sigue.
5. Crea la rama `claude/<N>-<slug>`.

Nunca pongas en una issue datos reales de una red (MAC, IP, nombre del Wi-Fi, capturas sin limpiar): las issues son públicas y el guardián no las ve.
