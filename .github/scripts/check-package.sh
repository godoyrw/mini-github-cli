#!/usr/bin/env bash
# Gera o pacote npm, instala em uma pasta temporária e confere se o comando funciona.
set -euo pipefail
cd "$(dirname "$0")/../.."

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

npm pack --silent --pack-destination "$tmp" >/dev/null
npm install --silent --global --prefix "$tmp/npm" "$tmp"/*.tgz

version=$(sed -n 's/^  "version": "\(.*\)",$/\1/p' package.json)
output=$("$tmp/npm/bin/mgh" --version)
[[ "$output" == "mgh $version" ]] || {
    echo "❌ O pacote é $version, mas o comando respondeu '$output'." >&2
    exit 1
}
echo "✅ Pacote $version instalado e testado."
