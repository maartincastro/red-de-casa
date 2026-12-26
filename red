#!/bin/bash
# La navaja del proyecto. Todo lo que se hace a menudo, en una palabra.
#
#   ./red preparar     instala el guardián de privacidad y crea tu lista privada
#   ./red estado       rama, cambios, último resultado de las pruebas e issues abiertas
#   ./red tareas       issues abiertas, por prioridad
#   ./red test         pruebas de la lógica (rápidas, sin red)
#   ./red e2e          pruebas de punta a punta: abre la app en modo demo y la usa
#   ./red privacidad   el guardián revisa todo el repo
#   ./red comprobar    todo lo anterior junto (lo que pide el hook antes de entregar)
#   ./red demo         abre la app con la casa inventada
#   ./red abrir        abre la app con tu red de verdad
#   ./red generar      regenera el proyecto de Xcode desde project.yml
set -euo pipefail
cd "$(dirname "$0")"

DD=.build/dd
APP="$DD/Build/Products/Debug/Red de casa.app"

generar() { command -v xcodegen >/dev/null || { echo "Falta xcodegen: brew install xcodegen" >&2; exit 1; }; xcodegen generate -q; }

compilar() {
  [ -d RedDeCasa.xcodeproj ] || generar
  xcodebuild -project RedDeCasa.xcodeproj -scheme RedDeCasa -destination 'platform=macOS' -derivedDataPath "$DD" -quiet build
}

case "${1:-ayuda}" in
  preparar)
    git config core.hooksPath .githooks
    mkdir -p ~/.config/red-de-casa
    if [ ! -f ~/.config/red-de-casa/privado.txt ]; then
      umask 077
      printf '# Datos de tu red que nunca pueden entrar en el repo: nombre del Wi-Fi, clave, n.º de serie, nombres de tus aparatos…\n# Una cadena por línea.\n' > ~/.config/red-de-casa/privado.txt
      echo "Creada ~/.config/red-de-casa/privado.txt: añade ahí los datos de tu red."
    fi
    scripts/guardian-privacidad.sh --probar
    ;;
  estado)
    echo "Rama: $(git branch --show-current)  ·  cambios sin commit: $(git status --porcelain | wc -l | tr -d ' ')"
    [ -f .git/comprobado-ok ] && [ "$(cat .git/comprobado-ok)" = "$(scripts/comprobar.sh --huella)" ] \
      && echo "Pruebas: pasaron con el código actual" || echo "Pruebas: sin pasar con el código actual (./red comprobar)"
    command -v gh >/dev/null && gh issue list --limit 5 --state open 2>/dev/null || true
    ;;
  tareas) gh issue list --state open --limit 50 ;;
  test) (cd Paquetes/RedKit && swift test --quiet) ;;
  e2e)
    [ -d RedDeCasa.xcodeproj ] || generar
    xcodebuild -project RedDeCasa.xcodeproj -scheme RedDeCasa -destination 'platform=macOS' -derivedDataPath "$DD" -quiet test
    ;;
  privacidad) scripts/guardian-privacidad.sh --probar >/dev/null && scripts/guardian-privacidad.sh --todo && echo "Privacidad: OK" ;;
  comprobar) scripts/comprobar.sh --forzar ;;
  demo) compilar; open -n "$APP" --args --demo ;;
  abrir) compilar; open -n "$APP" ;;
  generar) generar ;;
  *) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//' ;;
esac
