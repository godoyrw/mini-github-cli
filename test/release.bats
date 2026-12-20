#!/usr/bin/env bats
# .dev/publish_release.sh e release-notes.sh, em um projeto e um "origin" temporários.
# A .dev/ não vai para o Git: onde ela não existe, como no GitHub, só o release-notes.sh é testado.

setup() {
    local root="$BATS_TEST_DIRNAME/.."
    export HOME="$BATS_TEST_TMPDIR/home" GIT_CONFIG_NOSYSTEM=1
    export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
    mkdir -p "$HOME"
    cd "$BATS_TEST_TMPDIR"
    git init -q --bare -b production origin.git
    git init -q -b production work
    cd work
    git remote add origin ../origin.git
    mkdir -p .github/scripts
    if [ -f "$root/.dev/publish_release.sh" ]; then
        cp "$root/.dev/publish_release.sh" .
    elif [[ "$BATS_TEST_DESCRIPTION" != release-notes* ]]; then
        skip "requer .dev/publish_release.sh"
    fi
    echo ".packs/" >.gitignore
    cp "$root/.github/scripts/release-notes.sh" .github/scripts/
    printf '#!/usr/bin/env bash\nVERSION="1.2.3"\n' >mgh
    pacote true
    printf '# Changelog\n\n## [Unreleased]\n\n- Novidade.\n\n## [1.2.3] - 2026-01-01\n\n- Antiga.\n' >CHANGELOG.md
    salva inicio
}

# pacote COMANDO: package.json cujo "npm test" roda COMANDO
pacote() {
    printf '{\n  "name": "x",\n  "version": "1.2.3",\n  "scripts": { "test": "%s", "check:package": "true" }\n}\n' "$1" >package.json
}
salva() { git add -A; git commit -q -m "$1"; git push -q -u origin production; }
intacto() {
    [ "$(git rev-parse HEAD)" = "$1" ]
    [ "$(git ls-remote origin refs/heads/production | cut -f1)" = "$1" ]
    [ -z "$(git status --porcelain)" ]
    [ -z "$(git tag)" ]
    [ -z "$(git ls-remote --tags origin)" ]
}

@test "release atualiza as versões e envia branch e tag" {
    run ./publish_release.sh minor --yes
    [ "$status" -eq 0 ]
    grep -qx 'VERSION="1.3.0"' mgh
    grep -q '"version": "1.3.0"' package.json
    grep -q '^## \[1.3.0\] - ' CHANGELOG.md
    [ "$(bash .github/scripts/release-notes.sh v1.3.0)" = "- Novidade." ]
    [ "$(git ls-remote origin 'refs/tags/v1.3.0^{}' | cut -f1)" = "$(git rev-parse HEAD)" ]
    [ "$(git ls-remote origin refs/heads/production | cut -f1)" = "$(git rev-parse HEAD)" ]
    [ -z "$(git status --porcelain)" ]
}

@test "release calcula patch e major" {
    ./publish_release.sh --yes
    git rev-parse v1.2.4
    sed -i.bak 's/^## \[Unreleased\]$/&\n\n- Outra./' CHANGELOG.md
    rm CHANGELOG.md.bak
    salva outra
    ./publish_release.sh major --yes
    git rev-parse v2.0.0
}

@test "release com teste falhando desfaz tudo" {
    pacote false
    salva quebra
    local antes; antes=$(git rev-parse HEAD)
    run ./publish_release.sh --yes
    [ "$status" -ne 0 ]
    intacto "$antes"
}

@test "release com push recusado desfaz commit e tag" {
    local antes; antes=$(git rev-parse HEAD)
    printf '#!/bin/sh\nexit 1\n' >../origin.git/hooks/pre-receive
    chmod +x ../origin.git/hooks/pre-receive
    run ./publish_release.sh --yes
    [ "$status" -ne 0 ]
    intacto "$antes"
}

@test "release sem confirmação não publica" {
    local antes; antes=$(git rev-parse HEAD)
    run ./publish_release.sh </dev/null
    [ "$status" -eq 2 ]
    intacto "$antes"
}

@test "release recusa outra branch, alterações pendentes e changelog vazio" {
    git switch -q -c outra
    run ./publish_release.sh --yes
    [ "$status" -eq 1 ]
    git switch -q production
    echo x >solto
    run ./publish_release.sh --yes
    [ "$status" -eq 1 ]
    rm solto
    grep -v Novidade CHANGELOG.md >c && mv c CHANGELOG.md
    salva vazio
    run ./publish_release.sh --yes
    [ "$status" -eq 1 ]
    [[ "$output" == *"[Unreleased]"* ]]
}

@test "release-notes recusa versões diferentes da tag" {
    [ "$(bash .github/scripts/release-notes.sh v1.2.3)" = "- Antiga." ]
    run bash .github/scripts/release-notes.sh v9.9.9
    [ "$status" -eq 1 ]
    sed -i.bak 's/1.2.3/1.2.4/' mgh
    run bash .github/scripts/release-notes.sh v1.2.3
    [ "$status" -eq 1 ]
    [[ "$output" == *"mgh está na versão"* ]]
}
