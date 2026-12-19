#!/usr/bin/env bash
# Desinstala o mgh
set -euo pipefail

dir="${PREFIX:-$HOME/.local}/bin"

if [[ -f "$dir/mgh" ]]; then
    rm -f "$dir/mgh"
    echo "Removido: $dir/mgh"
else
    echo "Nada a remover em $dir/mgh"
fi

# Remove a linha de autocomplete, guardando backup
for rc in "$HOME/.bashrc" "${ZDOTDIR:-$HOME}/.zshrc"; do
    if [[ -f "$rc" ]] && grep -q 'mgh completion' "$rc"; then
        cp "$rc" "$rc.mgh.bak"
        # cat preserva permissões e symlinks do arquivo original
        { grep -v 'mgh completion' "$rc.mgh.bak" || true; } | cat > "$rc"
        echo "Autocomplete removido de $rc (backup em $rc.mgh.bak)"
    fi
done

echo "Pronto. Abra um novo terminal."
