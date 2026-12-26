#!/bin/bash
# Lo ejecuta el hook Stop de Claude Code antes de dar una tarea por terminada, y ./red comprobar.
# Privacidad + pruebas de la lógica + compilación + pruebas de punta a punta.
# Si algo falla sale con 2 y Claude no puede entregar. Solo trabaja si el código cambió desde la
# última vez que todo pasó (--forzar lo ejecuta igualmente).
cd "$(dirname "$0")/.." || exit 0

huella() { { git rev-parse HEAD 2>/dev/null; git diff HEAD 2>/dev/null; git ls-files --others --exclude-standard | grep -v '^\.build/' | xargs -I{} shasum "{}" 2>/dev/null; } | shasum | cut -c1-40; }
[ "${1:-}" = "--huella" ] && { huella; exit 0; }

sello=.git/comprobado-ok
actual=$(huella)
if [ "${1:-}" != "--forzar" ] && [ -f "$sello" ] && [ "$(cat "$sello")" = "$actual" ]; then exit 0; fi

salida=$(mktemp)
trap 'rm -f "$salida"' EXIT

paso() { # nombre comando...
  local nombre="$1"; shift
  if ! "$@" >"$salida" 2>&1; then
    { echo "red-de-casa: falla «$nombre». Arréglalo antes de entregar:"; grep -E "✘|error:|failed|✗|Error" "$salida" | head -25; } >&2
    exit 2
  fi
  echo "  ✓ $nombre"
}

paso "guardián de privacidad (autoprueba)" scripts/guardian-privacidad.sh --probar
paso "guardián de privacidad (todo el repo)" scripts/guardian-privacidad.sh --todo
paso "pruebas de la lógica" bash -c "cd Paquetes/RedKit && swift test"
paso "pruebas de punta a punta" ./red e2e

echo "$actual" > "$sello"
exit 0
