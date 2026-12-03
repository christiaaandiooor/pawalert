#!/usr/bin/env bash
# Arranca el servidor de PawAlert (PocketBase) en esta computadora.
# Si falta el programa, lo descarga (versión fija y checksum verificado).
# Los teléfonos conectados al MISMO WiFi usan la dirección que se muestra.
set -euo pipefail
cd "$(dirname "$0")"

PB_VERSION="0.40.6"

descargar_pocketbase() {
  local os arch zip base
  case "$(uname -s)" in
    Linux) os=linux ;;
    Darwin) os=darwin ;;
    *) echo "Sistema no soportado por este script. Descarga PocketBase v$PB_VERSION de"
       echo "https://github.com/pocketbase/pocketbase/releases/tag/v$PB_VERSION y ponlo en backend/"
       exit 1 ;;
  esac
  case "$(uname -m)" in
    x86_64|amd64) arch=amd64 ;;
    arm64|aarch64) arch=arm64 ;;
    *) echo "Arquitectura $(uname -m) no soportada por este script."; exit 1 ;;
  esac
  zip="pocketbase_${PB_VERSION}_${os}_${arch}.zip"
  base="https://github.com/pocketbase/pocketbase/releases/download/v$PB_VERSION"
  echo "Descargando PocketBase v$PB_VERSION ($os/$arch)..."
  local tmp
  tmp=$(mktemp -d)
  curl -fsSL -o "$tmp/$zip" "$base/$zip"
  curl -fsSL -o "$tmp/checksums.txt" "$base/checksums.txt"
  (cd "$tmp" && grep " $zip\$" checksums.txt | sha256sum -c - >/dev/null) \
    || { echo "El checksum no coincide; no se instala."; rm -rf "$tmp"; exit 1; }
  unzip -o -q "$tmp/$zip" pocketbase -d .
  chmod +x pocketbase
  rm -rf "$tmp"
  echo "PocketBase listo."
}

[[ -x ./pocketbase ]] || descargar_pocketbase

IP=$(hostname -I 2>/dev/null | awk '{print $1}' || true)
echo "=============================================================="
echo " Servidor de PawAlert"
echo "   En la app (pantalla Entrar > Servidor) escribe:"
echo "     Teléfono en el mismo WiFi:  http://${IP:-TU_IP}:8090"
echo "     Emulador de Android:        http://10.0.2.2:8090"
echo "   Panel de administración:      http://127.0.0.1:8090/_/"
echo "   (la primera vez crea tu cuenta de administrador con:"
echo "    ./pocketbase superuser upsert tu@correo.com unaContraseña)"
echo "   Para detenerlo: Ctrl+C"
echo "=============================================================="
exec ./pocketbase serve --http 0.0.0.0:8090
