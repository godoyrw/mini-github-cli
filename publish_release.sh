#!/usr/bin/env bash
# Prepara uma versão e envia a production e a tag para o GitHub.
# A tag dispara o workflow release, que publica no npm e cria a release.
# Se algo falhar antes do envio, tudo volta ao estado anterior.
# Autor: Roberto Wanderley Godoy | Licença: MIT
set -euo pipefail
cd "$(dirname "$0")"

usage() {
    cat <<'HELP'
Uso: ./publish_release.sh [patch|minor|major] [--yes]

  patch   1.2.3 → 1.2.4  correção (padrão)
  minor   1.2.3 → 1.3.0  nova funcionalidade
  major   1.2.3 → 2.0.0  mudança que quebra compatibilidade

  -y, --yes   Não pede confirmação
  -h, --help  Ajuda
HELP
}

die() { echo "❌ $1" >&2; exit "${2:-1}"; }

BUMP="patch"
ASSUME_YES=0
for arg in "$@"; do
    case "$arg" in
        patch | minor | major) BUMP="$arg" ;;
        -y | --yes) ASSUME_YES=1 ;;
        -h | --help) usage; exit 0 ;;
        *) usage >&2; die "Opção inválida: $arg" 2 ;;
    esac
done

for c in git npm shellcheck bats; do
    command -v "$c" >/dev/null || die "Dependência não encontrada: $c"
done

# --- Verificações: nada é alterado até aqui terminar ---

BRANCH=production
FILES=(package.json mgh CHANGELOG.md)

[[ "$(git branch --show-current)" == "$BRANCH" ]] || die "Releases partem da $BRANCH. Rode: mgh switch $BRANCH"
[[ -z "$(git status --porcelain)" ]] || die "Há alterações sem commit."
git fetch --quiet origin || die "Não foi possível consultar origin."
git merge-base --is-ancestor "origin/$BRANCH" HEAD || die "Sua $BRANCH está atrás de origin. Rode: mgh update"

# As mudanças ficam em [Unreleased] e viram as notas da release
awk '/^## \[/ { inside = ($0 ~ /^## \[Unreleased\]/); next }
     inside && /^- / { found = 1 }
     END { exit !found }' CHANGELOG.md || die "Descreva as mudanças em [Unreleased], no CHANGELOG.md."

OLD=$(sed -n 's/^  "version": "\(.*\)",$/\1/p' package.json)
[[ "$OLD" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)$ ]] || die "Versão inválida no package.json: '$OLD'"
major="${BASH_REMATCH[1]}" minor="${BASH_REMATCH[2]}" patch="${BASH_REMATCH[3]}"
grep -qx "VERSION=\"$OLD\"" mgh || die "mgh e package.json estão em versões diferentes."

case "$BUMP" in
    patch) NEW="$major.$minor.$((patch + 1))" ;;
    minor) NEW="$major.$((minor + 1)).0" ;;
    major) NEW="$((major + 1)).0.0" ;;
esac
TAG="v$NEW"

# O npm não aceita republicar uma versão, então a tag nunca é recriada
! git show-ref --verify --quiet "refs/tags/$TAG" || die "A tag $TAG já existe localmente."
remote_tag=$(git ls-remote --tags origin "refs/tags/$TAG") || die "Não foi possível consultar origin."
[[ -z "$remote_tag" ]] || die "A tag $TAG já existe em origin."

# --- Alterações: desfeitas se algo falhar ---

START=$(git rev-parse HEAD)
TAGGED=0
undo() {
    local status=$?
    trap - EXIT
    if ((status)); then
        ((TAGGED == 0)) || git tag -d "$TAG" >/dev/null
        git restore --staged --worktree -- "${FILES[@]}"
        git reset --quiet --keep "$START"
        echo "↩️  Release interrompida. Nada foi publicado, e os arquivos voltaram ao estado anterior." >&2
    fi
    exit "$status"
}
trap undo EXIT
trap 'exit 130' INT TERM

# -i.bak funciona no sed do Linux e no do macOS
sed -i.bak "s/^  \"version\": \"$OLD\",\$/  \"version\": \"$NEW\",/" package.json
sed -i.bak "s/^VERSION=\"$OLD\"\$/VERSION=\"$NEW\"/" mgh
rm -f package.json.bak mgh.bak
awk -v titulo="## [$NEW] - $(date +%F)" '
    /^## \[Unreleased\]/ && !feito { print "## [Unreleased]\n\n" titulo; feito = 1; next }
    { print }' CHANGELOG.md >CHANGELOG.md.tmp
cat CHANGELOG.md.tmp >CHANGELOG.md
rm -f CHANGELOG.md.tmp

echo "🧪 Testando $TAG..."
npm test
npm run check:package
notes=$(bash .github/scripts/release-notes.sh "$TAG")

printf '\n📦 %s → %s\n\n%s\n\n' "$OLD" "$NEW" "$notes"
if ! ((ASSUME_YES)); then
    [[ -t 0 ]] || die "Sem terminal interativo: use --yes para confirmar." 2
    read -r -p "Publicar $TAG no npm e no GitHub? Não dá para desfazer. (s/N): " resposta
    [[ "$resposta" == [sS] ]] || die "Cancelado."
fi

git add -- "${FILES[@]}"
git commit --quiet -m "chore(release): $TAG"
git tag -a "$TAG" -m "mgh $NEW"
TAGGED=1
# --atomic: ou a branch e a tag são enviadas, ou nenhuma
git push --atomic origin "refs/heads/$BRANCH" "refs/tags/$TAG"
trap - EXIT INT TERM

cat <<FIM

✅ $TAG enviada. O GitHub vai testar, publicar no npm e criar a release.
   Acompanhe: https://github.com/godoyrw/mini-github-cli/actions
   Para alinhar a development: mgh switch development && mgh update $BRANCH && git push
FIM
