#!/usr/bin/env bash
# Instala o mgh em ~/.local/bin (sem sudo)
set -euo pipefail
dir="${PREFIX:-$HOME/.local}/bin"
mkdir -p "$dir"
install -m 755 "$(dirname "$0")/mgh" "$dir/mgh"
echo "Instalado em $dir/mgh"
[[ ":$PATH:" == *":$dir:"* ]] || echo "Adicione ao seu shell: export PATH=\"$dir:\$PATH\""
