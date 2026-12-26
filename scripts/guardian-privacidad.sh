#!/bin/bash
# Guardián de privacidad: impide que datos reales de una red de casa acaben en este repo público.
#
#   scripts/guardian-privacidad.sh            → revisa lo que está preparado para el commit (git add)
#   scripts/guardian-privacidad.sh --todo     → revisa todos los archivos del repo (lo usa la CI)
#   scripts/guardian-privacidad.sh --probar   → comprueba que el propio guardián detecta lo que debe
#
# Qué bloquea:
#   1. Direcciones MAC reales. Solo se permiten las «inventadas»: las administradas localmente
#      (segundo dígito 2, 3, 6, 7, A, B, E o F, como 02:…) y las que acaban en 00:00:xx.
#   2. IPs de una red de casa concreta (192.168.x.y salvo la .1 del router, 10.x salvo 10.20.30.x
#      que es la red de la demo, 172.16–31.x.y) y direcciones fe80:: con identificador de aparato.
#   3. Claves y tokens con pinta de secreto.
#   4. Cualquier texto de tu lista privada, que vive FUERA del repo:
#      ~/.config/red-de-casa/privado.txt (una cadena por línea: nombres de tu Wi-Fi, clave,
#      número de serie, nombres de tus aparatos…). También vale la variable RED_PRIVADO.
#
# Sale con 1 si encuentra algo. Nunca imprime el dato entero: solo dónde está y por qué.

set -u
cd "$(git rev-parse --show-toplevel)" || exit 2

modo="${1:-staged}"
lista_privada="${RED_PRIVADO_ARCHIVO:-$HOME/.config/red-de-casa/privado.txt}"
problemas=0

enmascarar() { local s="$1"; local n=${#s}; if [ "$n" -le 4 ]; then echo "****"; else echo "${s:0:2}…${s: -2}"; fi; }

avisar() { # archivo línea motivo dato
  echo "  ✗ $1:$2 — $3 ($(enmascarar "$4"))" >&2
  problemas=$((problemas + 1))
}

mac_inventada() { # MAC en cualquier formato → 0 si está permitida
  local m; m=$(echo "$1" | tr 'a-f-' 'A-F:')
  local d=${m:1:1}
  case "$d" in 2|3|6|7|A|B|E|F) return 0 ;; esac
  case "${m:9:5}" in 00:00) return 0 ;; esac
  return 1
}

ip_permitida() {
  local ip="$1"; IFS=. read -r a b c d <<<"$ip"
  case "$a" in
    192) [ "$b" = 168 ] || return 0; [ "$d" = 1 ] && return 0; return 1 ;;
    10) [ "$b.$c" = "20.30" ] && return 0; return 1 ;;
    172) [ "$b" -ge 16 ] 2>/dev/null && [ "$b" -le 31 ] && return 1; return 0 ;;
  esac
  return 0
}

revisar_contenido() { # nombre_archivo  (contenido por stdin)
  local f="$1" n=0 linea
  while IFS= read -r linea || [ -n "$linea" ]; do
    n=$((n + 1))
    # 1. MACs
    for m in $(echo "$linea" | grep -oE '([0-9A-Fa-f]{2}[:-]){5}[0-9A-Fa-f]{2}'); do
      mac_inventada "$m" || avisar "$f" "$n" "dirección MAC real; usa una inventada (02:…) o que acabe en 00:00:xx" "$m"
    done
    # 2. IPs
    for ip in $(echo "$linea" | grep -oE '\b(10|172|192)\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\b'); do
      ip_permitida "$ip" || avisar "$f" "$n" "IP de una red de casa; usa la red de la demo 10.20.30.x" "$ip"
    done
    for ip6 in $(echo "$linea" | grep -oiE 'fe80::[0-9a-f]{1,4}(:[0-9a-f]{1,4}){1,4}'); do
      avisar "$f" "$n" "IPv6 local con identificador de aparato" "$ip6"
    done
    # 3. Secretos
    for s in $(echo "$linea" | grep -oE '(ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|sk-ant-[A-Za-z0-9_-]{10,}|AKIA[0-9A-Z]{16})'); do
      avisar "$f" "$n" "parece un token o clave de API" "$s"
    done
    if echo "$linea" | grep -qE -- '-----BEGIN [A-Z ]*PRIVATE KEY-----'; then
      avisar "$f" "$n" "clave privada" "PRIVATE KEY"
    fi
  done
}

revisar_lista_privada() { # nombre_archivo (contenido por stdin)
  local f="$1" contenido p
  contenido=$(cat)
  { [ -f "$lista_privada" ] && grep -v '^[[:space:]]*\(#\|$\)' "$lista_privada"; [ -n "${RED_PRIVADO:-}" ] && echo "$RED_PRIVADO" | tr ',' '\n'; } 2>/dev/null |
  while IFS= read -r p; do
    [ -z "$p" ] && continue
    printf '%s\n' "$contenido" | grep -niF -- "$p" | cut -d: -f1 | while read -r n; do
      echo "  ✗ $f:$n — aparece un dato de tu lista privada ($(enmascarar "$p"))" >&2
      echo x
    done
  done | wc -l | tr -d ' '
}

es_binario() { file --mime "$1" 2>/dev/null | grep -q 'charset=binary'; }

revisar_archivo() { # ruta  fuente(staged|todo)
  local f="$1" fuente="$2" tmp
  case "$f" in scripts/guardian-privacidad.sh) return ;; esac
  tmp=$(mktemp)
  if [ "$fuente" = staged ]; then git show ":$f" >"$tmp" 2>/dev/null; else cat "$f" >"$tmp" 2>/dev/null; fi
  if es_binario "$tmp"; then rm -f "$tmp"; return; fi
  revisar_contenido "$f" <"$tmp"
  local extra; extra=$(revisar_lista_privada "$f" <"$tmp")
  problemas=$((problemas + extra))
  rm -f "$tmp"
}

probar() {
  local dir; dir=$(mktemp -d)
  local fallos=0
  comprobar() { # esperado(0|1) contenido descripcion
    printf '%s\n' "$2" >"$dir/caso.txt"
    problemas=0
    revisar_contenido caso.txt <"$dir/caso.txt" 2>/dev/null
    local extra; extra=$(RED_PRIVADO="miwifi-secreta" revisar_lista_privada caso.txt <"$dir/caso.txt" 2>/dev/null)
    problemas=$((problemas + extra))
    local obtenido=0; [ "$problemas" -gt 0 ] && obtenido=1
    if [ "$obtenido" = "$1" ]; then echo "  ✓ $3"; else echo "  ✗ $3 (esperaba $1, salió $obtenido)"; fallos=$((fallos + 1)); fi
  }
  echo "Probando el guardián:"
  comprobar 1 "mac = 98:03:8e:12:34:56" "bloquea una MAC real"
  comprobar 1 "MAC:C4-27-28-AB-CD-EF" "bloquea una MAC real con guiones"
  comprobar 0 "mac = 02:00:00:00:00:01" "deja pasar una MAC inventada (02:…)"
  comprobar 0 "mac = 98:03:8E:00:00:07" "deja pasar fabricante real con aparato inventado (…00:00:xx)"
  comprobar 1 "ip 192.168.1.148" "bloquea una IP de casa"
  comprobar 0 "router en 192.168.1.1" "deja pasar la IP típica del router"
  comprobar 0 "demo en 10.20.30.7" "deja pasar la red de la demo"
  comprobar 1 "ip 10.0.0.12" "bloquea otra red 10.x"
  comprobar 1 "fe80::9c33:de90:aaec:e796" "bloquea una IPv6 local de aparato"
  comprobar 1 "token ghp_abcdefghijklmnopqrstuvwxyz123456" "bloquea un token de GitHub"
  comprobar 1 "SSID = MiWifi-Secreta" "bloquea un dato de la lista privada (sin importar mayúsculas)"
  comprobar 0 "texto normal sin datos" "no molesta con texto normal"
  rm -rf "$dir"
  [ "$fallos" -eq 0 ] && echo "Guardián OK" && return 0
  echo "El guardián tiene $fallos fallo(s)"; return 1
}

case "$modo" in
  --probar) probar; exit $? ;;
  --todo) archivos=$(git ls-files); fuente=todo ;;
  *) archivos=$(git diff --cached --name-only --diff-filter=ACMR); fuente=staged ;;
esac

[ -f "$lista_privada" ] || [ -n "${RED_PRIVADO:-}" ] || [ "$fuente" = todo ] ||
  echo "  (aviso: no tienes lista privada en $lista_privada; créala con ./red preparar)" >&2

while IFS= read -r f; do
  [ -n "$f" ] && revisar_archivo "$f" "$fuente"
done <<<"$archivos"

if [ "$problemas" -gt 0 ]; then
  echo "Guardián de privacidad: $problemas dato(s) que no pueden salir de casa. Nada se ha subido." >&2
  exit 1
fi
exit 0
