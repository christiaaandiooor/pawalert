#!/usr/bin/env bash
# Publica el servidor local en internet con un túnel gratuito de Cloudflare
# (no necesita cuenta). Así funciona con teléfonos en otras redes o con
# datos móviles. Deja iniciar_servidor.sh corriendo en otra terminal.
#
# OJO: mientras esté abierto, cualquiera con la dirección puede llegar a tu
# servidor (igual necesita una cuenta para ver datos). Ciérralo con Ctrl+C.
set -euo pipefail

if ! command -v cloudflared >/dev/null 2>&1; then
  echo "Falta cloudflared. Instálalo con:"
  echo "  Arch:          sudo pacman -S cloudflared"
  echo "  Ubuntu/Debian: https://pkg.cloudflare.com (paquete cloudflared)"
  echo "  macOS:         brew install cloudflared"
  echo "  Windows:       winget install Cloudflare.cloudflared"
  exit 1
fi

echo "Busca abajo una dirección https://....trycloudflare.com"
echo "y escríbela en la app (Entrar > Servidor) en todos los teléfonos."
echo "La dirección cambia cada vez que corres este script."
exec cloudflared tunnel --url http://127.0.0.1:8090
