#!/usr/bin/env bash
# Uso: release-notes.sh vX.Y.Z
# Confere se a tag bate com package.json, mgh e CHANGELOG.md e imprime as notas da versão.
set -euo pipefail
cd "$(dirname "$0")/../.."

die() { echo "❌ $1" >&2; exit 1; }

tag="${1:-}"
[[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "Tag inválida: '$tag'. Use vX.Y.Z."
version="${tag#v}"

pkg=$(sed -n 's/^  "version": "\(.*\)",$/\1/p' package.json)
cli=$(sed -n 's/^VERSION="\(.*\)"$/\1/p' mgh)
[[ "$pkg" == "$version" ]] || die "package.json está na versão '$pkg', e a tag é $tag."
[[ "$cli" == "$version" ]] || die "mgh está na versão '$cli', e a tag é $tag."

# $(...) remove as linhas vazias do fim; o sed remove as do começo
notes=$(awk -v h="## [$version]" '/^## \[/ { inside = (index($0, h) == 1); next } inside' CHANGELOG.md | sed '/./,$!d')
[[ -n "$notes" ]] || die "CHANGELOG.md não tem notas para a versão $version."
printf '%s\n' "$notes"
