---
name: entregar
description: Cierra una tarea de red-de-casa - comprueba todo, pide revisión al subagente revisor, abre el PR, espera la CI, hace merge y cierra la issue con resumen e historial. Úsala al terminar cualquier cambio en este repo.
---

# Entregar

1. `./red comprobar`. Si falla, arréglalo: no se entrega en rojo.
2. Revisa tú que tenga sentido en el mundo real: cifras, frases que no se contradigan, nada «sin comprobar» presentado como hecho.
3. Lanza el subagente `revisor` con el diff (`git diff main...`). Corrige lo que encuentre o explica en el PR por qué no.
4. Commit con `#N` en el mensaje. Nunca `--no-verify`: si el guardián salta, el dato fuera.
5. `git push -u origin claude/<N>-<slug>` y `gh pr create --base main --fill`; en el cuerpo: qué ve la persona, cómo se ha probado y qué queda sin comprobar. Termina con `Closes #N`.
6. Espera a la CI (`gh pr checks --watch`). En verde, `gh pr merge --squash --delete-branch`.
7. Comenta en la issue qué cambió y qué se midió, y añade una línea a `docs/historial.md` (fecha, issue, una frase) en el mismo PR o en el siguiente.
8. Cuéntale a Martín en dos o tres líneas qué puede ver ya y qué queda pendiente.
