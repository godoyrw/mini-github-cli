#!/usr/bin/env bats
# Cada teste usa um repositório e um "origin" temporários.

setup() {
    GB="${GB:-$BATS_TEST_DIRNAME/../mgh}"
    ROOT="$BATS_TEST_DIRNAME/.."
    export HOME="$BATS_TEST_TMPDIR/home" GIT_CONFIG_NOSYSTEM=1
    export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
    unset MGH_PROTECTED PREFIX ZDOTDIR
    mkdir -p "$HOME"
    cd "$BATS_TEST_TMPDIR"
    git init -q --bare -b main origin.git
    git init -q -b main work
    cd work
    git remote add origin ../origin.git
    commit base
    git push -q -u origin main
}

gb() { bash "$GB" "$@"; }
commit() { echo "${2:-$1}" >"$1"; git add "$1"; git commit -q -m "$1"; }
# nova BRANCH: branch publicada com um commit próprio; volta para main
nova() { git switch -q -c "$1" main; commit "${1//\//-}"; git push -q -u origin "$1"; git switch -q main; }
remota() { git ls-remote --exit-code --heads origin "refs/heads/$1" >/dev/null; }
# "! cmd" no meio de um teste não o faz falhar no bats; "nao cmd" faz
nao() { if "$@"; then return 1; fi; }
existe() { git show-ref --verify --quiet "refs/heads/$1"; }
sha_remoto() { git ls-remote origin "refs/heads/$1" | cut -f1; }
# no_terminal ENTRADA ARGS...: roda a CLI com um terminal simulado
no_terminal() {
    local entrada="$1"; shift
    printf "$entrada" | script -qec "bash '$GB' $*" /dev/null
}

@test "create cria e publica" {
    run gb create feat/x -y
    [ "$status" -eq 0 ]
    existe feat/x
    remota feat/x
}

@test "create troca ':' por '/' e espaços por '-'" {
    gb create "feat:digito-verificador-tse" -y
    existe feat/digito-verificador-tse
    gb cr " fix: erro no  login " -y
    existe fix/erro-no-login
    remota fix/erro-no-login
}

@test "create recusa nome inválido" {
    run gb create "a..b" -y
    [ "$status" -eq 2 ]
}

@test "create não mexe em branch que só existe em origin" {
    git push -q origin main:refs/heads/colega
    antes=$(sha_remoto colega)
    commit novo
    run gb create colega -y
    [ "$status" -eq 1 ]
    nao existe colega
    [ "$(sha_remoto colega)" = "$antes" ]
}

@test "create sem origin acessível não cria nada" {
    git remote set-url origin /nao/existe
    run gb create x -y
    [ "$status" -eq 1 ]
    nao existe x
}

@test "create sem terminal exige --yes" {
    run gb create x </dev/null
    [ "$status" -eq 2 ]
    nao existe x
}

@test "switch troca de branch, inclusive só remota" {
    nova a
    git branch -q -D a
    gb sw a
    [ "$(git branch --show-current)" = a ]
}

@test "update traz a branch principal" {
    nova a
    commit novidade
    git push -q
    git switch -q a
    gb update
    git merge-base --is-ancestor origin/main HEAD
}

@test "update --rebase mantém histórico linear" {
    nova a
    commit novidade
    git push -q
    git switch -q a
    gb up main --rebase
    git merge-base --is-ancestor origin/main HEAD
    [ -z "$(git rev-list --merges HEAD)" ]
}

@test "update recusa árvore suja" {
    echo x >solto
    run gb update
    [ "$status" -eq 1 ]
}

@test "delete remove branch integrada" {
    nova a
    git merge -q a
    git push -q
    gb delete a -y
    nao existe a
    nao remota a
}

@test "delete exige --force para commits não integrados" {
    nova a
    run gb delete a -y
    [ "$status" -eq 1 ]
    existe a
    remota a
    gb delete a -y --force
    nao existe a
    nao remota a
}

@test "delete verifica também os commits que só estão no remoto" {
    nova a
    git branch -q -f a main
    run gb delete a -y
    [ "$status" -eq 1 ]
    remota a
}

@test "delete protege branches permanentes e a atual" {
    nova development
    nova a
    run gb delete development -y --force
    [ "$status" -eq 1 ]
    remota development
    git switch -q a
    run gb delete a -y --force
    [ "$status" -eq 1 ]
    remota a
}

@test "delete não remove nada se a branch está em outro worktree" {
    nova a
    git worktree add -q ../outro a
    run gb delete a -y --force
    [ "$status" -eq 1 ]
    existe a
    remota a
}

@test "delete sem origin acessível não remove nada" {
    nova a
    git remote set-url origin /nao/existe
    run gb delete a -y --force
    [ "$status" -eq 1 ]
    existe a
}

@test "argumentos a mais são recusados" {
    nova a
    nova b
    run gb delete a b -y --force
    [ "$status" -eq 2 ]
    existe a
    existe b
}

@test "merge integra e publica só o destino" {
    nova a
    antes=$(sha_remoto a)
    gb merge a main -y
    [ "$(sha_remoto main)" = "$(git rev-parse main)" ]
    git merge-base --is-ancestor a main
    [ "$(sha_remoto a)" = "$antes" ]
}

@test "merge --ff deixa as duas no mesmo commit" {
    nova a
    commit novidade
    git push -q
    gb mg a main --ff -y
    [ "$(sha_remoto main)" = "$(sha_remoto a)" ]
    [ "$(git rev-parse main)" = "$(git rev-parse a)" ]
    [ "$(git rev-parse main)" = "$(sha_remoto main)" ]
}

@test "merge --ff recusado em uma branch não publica nenhuma" {
    nova a
    commit novidade
    git push -q
    main=$(sha_remoto main) a=$(sha_remoto a)
    printf '#!/bin/sh\n[ "$1" != refs/heads/a ]\n' >../origin.git/hooks/update
    chmod +x ../origin.git/hooks/update
    run gb merge a main --ff -y
    [ "$status" -eq 1 ]
    [ "$(sha_remoto main)" = "$main" ]
    [ "$(sha_remoto a)" = "$a" ]
    [ "$(git rev-parse main)" = "$main" ]
}

@test "merge com conflito não publica" {
    nova a
    commit a outro
    git push -q
    antes=$(sha_remoto main)
    run gb merge a main -y
    [ "$status" -eq 1 ]
    [[ "$output" == *"Conflito."* ]]
    [ "$(sha_remoto main)" = "$antes" ]
}

@test "merge que falha por hook não é chamado de conflito" {
    nova a
    printf '#!/bin/sh\nexit 1\n' >.git/hooks/pre-merge-commit
    chmod +x .git/hooks/pre-merge-commit
    run gb merge a main -y
    [ "$status" -eq 1 ]
    [[ "$output" != *"Conflito"* ]]
}

@test "merge recusa commits não publicados" {
    nova a
    commit local
    run gb merge a main -y
    [ "$status" -eq 1 ]
}

@test "clean remove só integradas com remoto apagado" {
    nova integrada
    git merge -q integrada
    git push -q
    nova pendente
    git branch nunca-publicada
    git push -q origin :integrada :pendente
    gb clean -y
    nao existe integrada
    existe pendente
    existe nunca-publicada
}

@test "sync aponta branches sem remoto e list funciona" {
    nova a
    git push -q origin :a
    run gb sync
    [ "$status" -eq 0 ]
    [[ "$output" == *"origin/a: gone]"* ]]
    run gb ls
    [ "$status" -eq 0 ]
}

@test "sem comando mostra a ajuda, dentro ou fora de um repositório" {
    run gb
    [ "$status" -eq 0 ]
    [[ "$output" == *"Uso: mgh <comando>"* ]]
    [[ "$output" != *$'\033'* ]]
    cd "$BATS_TEST_TMPDIR"
    run gb
    [ "$status" -eq 0 ]
    [ "$output" = "$(gb help)" ]
    [ "$output" = "$(gb --help)" ]
    run gb menu
    [ "$status" -eq 2 ]
}

@test "códigos de saída e completion" {
    run gb --version
    [ "$status" -eq 0 ]
    run gb inexistente
    [ "$status" -eq 2 ]
    run gb --opcao
    [ "$status" -eq 2 ]
    cd "$BATS_TEST_TMPDIR"
    run gb list
    [ "$status" -eq 1 ]
    gb completion bash | bash -n
}

@test "install e remove preservam o restante do .bashrc" {
    export PREFIX="$BATS_TEST_TMPDIR/prefixo"
    printf 'alias x=y\neval "$(mgh completion bash)"\n' >"$HOME/.bashrc"
    echo meu >"$HOME/.bashrc.bak"
    bash "$ROOT/install.sh"
    [ -x "$PREFIX/bin/mgh" ]
    bash "$ROOT/remove.sh"
    [ ! -e "$PREFIX/bin/mgh" ]
    [ "$(cat "$HOME/.bashrc")" = "alias x=y" ]
    [ "$(cat "$HOME/.bashrc.bak")" = meu ]
}

@test "create --from parte da base atualizada em origin" {
    nova a
    git clone -q ../origin.git ../colega
    (cd ../colega && commit novidade && git push -q)
    git switch -q a
    gb create b --from main -y
    [ "$(git rev-parse b)" = "$(sha_remoto main)" ]
    [ "$(git rev-parse --abbrev-ref 'b@{upstream}')" = origin/b ]
}

@test "create --from valida a base" {
    run gb create b --from nada -y
    [ "$status" -eq 1 ]
    nao existe b
    run gb create b --from
    [ "$status" -eq 2 ]
    run gb create b --from -y
    [ "$status" -eq 2 ]
    nao existe b
}

@test "create sem argumentos pergunta o nome e a base" {
    command -v script >/dev/null || skip "requer o utilitário script"
    nova a
    git switch -q a
    run no_terminal 'b\nmain\ns\n' create
    [ "$(git rev-parse b)" = "$(git rev-parse origin/main)" ]
}

@test "merge volta para a branch original" {
    nova a
    git switch -q a
    gb merge a main -y
    [ "$(git branch --show-current)" = a ]
    commit mais
    git push -q
    gb merge a main --ff -y
    [ "$(git branch --show-current)" = a ]
    [ "$(git rev-parse a)" = "$(git rev-parse main)" ]
    [ -z "$(git status --porcelain)" ]
}

@test "merge com conflito fica no destino" {
    nova a
    commit a outro
    git push -q
    git switch -q a
    run gb merge a main -y
    [ "$status" -eq 1 ]
    [ "$(git branch --show-current)" = main ]
}

@test "sem comando mostra branch e pendências" {
    commit novo
    echo x >s1
    echo x >s2
    run gb
    [ "$status" -eq 0 ]
    [[ "$output" == *"main · 2 alterações · 1 para enviar"* ]]
    git switch -q -c solta
    rm s1
    run gb
    [[ "$output" == *"solta · 1 alteração · sem remoto"* ]]
}

@test "package.json tem a mesma versão do mgh" {
    versao=$(sed -n 's/^  "version": "\(.*\)",$/\1/p' "$ROOT/package.json")
    [ -n "$versao" ]
    [ "$(gb --version)" = "mgh $versao" ]
}
