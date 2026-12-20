<img src="./assets/images/logo.png" alt="Mini Github CLI - mgh" width="560">

# Mini Github CLI >_mgh

CLI em Bash para gerenciar branches Git: criar, trocar, atualizar, remover, fazer merge, limpar, sincronizar e listar.

## Requisitos

- Bash (testado com 5.3) e Git 2.23 ou superior
- Um remoto chamado `origin`, para `create`, `delete` e `merge`

<div>

  [![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
  [![npm version](https://badge.fury.io/js/mini-github-cli.svg)](https://www.npmjs.com/package/mini-github-cli)
  [![npm downloads](https://img.shields.io/npm/dt/mini-github-cli.svg)](https://www.npmjs.com/package/mini-github-cli)
  [![Bash](https://img.shields.io/badge/Bash%20Script-5.3-4EAA25?logo=gnubash&logoColor=white)](https://www.gnu.org/software/bash/)
  ![Zero Dependencies](https://img.shields.io/badge/npm%20dependencies-0-2ea44f)
  [![Known Vulnerabilities](https://snyk.io/test/github/godoyrw/mini-github-cli/badge.svg)](https://snyk.io/test/github/godoyrw/mini-github-cli)
  [![Tests](https://github.com/godoyrw/mini-github-cli/actions/workflows/test.yml/badge.svg)](https://github.com/godoyrw/mini-github-cli/actions/workflows/test.yml)
  [![Release](https://github.com/godoyrw/mini-github-cli/actions/workflows/release.yml/badge.svg)](https://github.com/godoyrw/mini-github-cli/actions/workflows/release.yml)
  ![Static Badge](https://img.shields.io/badge/Godah-Code-blue?logo=github)
  [![ORCID](https://img.shields.io/badge/ORCID-0009--0003--2100--4772-green.svg)](https://orcid.org/0009-0003-2100-4772)
  [![Sponsor](https://img.shields.io/badge/Patrocinador-mgh-pink?logo=github)](https://github.com/sponsors/godoyrw)

</div>

## Instalação

### Pelo npm

```bash
npm install -g mini-github-cli
```

O comando instalado é o `mgh`. Se você já o instalou pelo `install.sh`, rode `bash remove.sh` antes, para não ficar com duas cópias.

### Pelo repositório

```bash
git clone https://github.com/godoyrw/mini-github-cli.git
cd mini-github-cli
bash install.sh
```

O executável vai para `~/.local/bin`. Para outro local, use `PREFIX=/seu/caminho bash install.sh`.

### Autocomplete (opcional)

```bash
# Bash
echo 'eval "$(mgh completion bash)"' >> ~/.bashrc

# Zsh
echo 'eval "$(mgh completion zsh)"' >> ~/.zshrc
```

Abra um novo terminal depois.

## Uso

```bash
mgh <comando> [argumentos] [opções]
```

Execute dentro de um repositório Git. Sem comando, mostra a situação da branch atual e a ajuda.

| Comando | O que faz |
|---|---|
| `cr`, `create <branch>` | Cria a branch a partir da atual e publica em `origin` |
| `dl`, `delete <branch>` | Remove a branch local e a remota |
| `mg`, `merge <origem> <destino>` | Integra a origem no destino e faz push |
| `sy`, `sync` | Executa `fetch --all --prune` e mostra branches sem remoto |
| `ls`, `list` | Lista branches locais e remotas |
| `sw`, `switch [branch]` | Troca de branch; sem nome, mostra uma lista |
| `up`, `update [base]` | Traz `origin/<base>` para a branch atual (padrão: branch principal) |
| `cl`, `clean` | Remove branches locais integradas cujo remoto não existe mais |
| `ac`, `completion <bash\|zsh>` | Imprime o script de autocomplete |
| `help` | Mostra a ajuda |

| Opção | O que faz |
|---|---|
| `-y`, `--yes` | Não pede confirmação |
| `-f`, `--force` | Em `delete`, remove mesmo com commits sem merge |
| `--from <base>` | Em `create`, parte de `origin/<base>` atualizada |
| `--ff` | Em `merge`, deixa origem e destino no mesmo commit |
| `--rebase` | Em `update`, usa rebase em vez de merge |
| `-h`, `--help` | Mostra a ajuda |
| `-v`, `--version` | Mostra a versão |

## Exemplos

Cada comando aceita a forma abreviada, como `mgh sw` no lugar de `mgh switch`.

```bash
mgh switch feature/pagamento
mgh update
mgh update development --rebase
mgh clean
mgh create feature/pagamento
mgh create feature/pagamento --from main
mgh merge development production
mgh mg development production --ff
mgh delete feature/pagamento
mgh delete experimento --force --yes
```

### Situação da branch

`mgh` sem comando mostra, antes da ajuda, a branch atual e o que está pendente, como `feat/login · 2 alterações · 1 para enviar`. A contagem de commits a receber usa a última sincronização; rode `mgh sync` para atualizá-la.

### Nomes de branch

O Git não aceita `:` nem espaços. O `create` ajusta o nome: `feat: novo login` vira `feat/novo-login`.

## Proteções

- `create` não usa um nome que já existe em `origin`.
- `delete` não remove uma branch aberta em outro worktree.
- `delete` não remove a branch atual nem as protegidas (`production`, `development`, `main`, `master` e a padrão de `origin`), mesmo com `--force`.
- `delete` exige `--force` se a branch local ou remota tiver commits que não estão em uma branch protegida de `origin`. Após um *squash merge* ou *rebase merge*, o `--force` também é necessário.
- Se `origin` não responder, `delete` não remove nada.
- Para trocar a lista de protegidas: `export MGH_PROTECTED="production staging"`.
- `merge` exige árvore de trabalho limpa.
- `merge` exige que as duas branches existam localmente e em `origin`, sem commits pendentes de push.
- Após o `merge`, você volta para a branch em que estava.
- Em caso de conflito no merge, nada é enviado e você fica no destino. Resolva e conclua o merge, ou rode `git merge --abort`.

> **Atenção:** `delete --force --yes` descarta commits sem pedir confirmação.

`update` exige árvore de trabalho limpa e não faz push. `clean` nunca remove branches protegidas, a atual, as nunca publicadas ou as com commits não integrados.

### `merge --ff`

Faz fast-forward quando possível; senão, cria o commit de merge. Depois publica o destino e a origem no mesmo commit, com push atômico. Se o remoto recusar uma das duas (por exemplo, branch que exige PR), nada é publicado. Use em branches permanentes, como `development` e `production`.

## Uso em scripts

Sem terminal interativo, informe todos os argumentos e use `--yes` nos comandos que pedem confirmação.

| Código de saída | Significado |
|---|---|
| `0` | Sucesso ou operação cancelada |
| `1` | Falha na operação |
| `2` | Uso incorreto |

Comandos do Git que falharem podem retornar o próprio código de saída.

A saída não usa cores quando redirecionada ou quando `NO_COLOR` está definida.

## Testes

Requer [bats](https://github.com/bats-core/bats-core) e ShellCheck.

```bash
npm test
```

## Publicar uma versão

1. Descreva as mudanças em `[Unreleased]`, no [CHANGELOG.md](CHANGELOG.md), e leve tudo para a `production`.
2. Na `production`, rode `./publish_release.sh patch` (ou `minor`, ou `major`).

O script atualiza os números de versão, testa e envia a tag. A partir dela, o GitHub Actions testa de novo, publica no npm e cria a release.

## Desinstalação

Se instalou pelo npm, rode `npm uninstall -g mini-github-cli` e apague a linha de autocomplete do seu `~/.bashrc` ou `~/.zshrc`, se a adicionou.

Se instalou pelo repositório:

```bash
bash remove.sh
```

Remove o executável e a linha de autocomplete, guardando backup dos arquivos alterados. Se instalou com `PREFIX`, use o mesmo valor.

## Segurança

Para relatar uma vulnerabilidade, veja [SECURITY.md](SECURITY.md).

## Autor

Desenvolvido por [Roberto Godoy](https://github.com/godoyrw)  
[![ORCID](https://img.shields.io/badge/ORCID-0009--0003--2100--4772-green.svg)](https://orcid.org/0009-0003-2100-4772)

## ❤️ Patrocinador

Se você acha este projeto útil, considere patrocinar o seu desenvolvimento.

👉 **https://github.com/sponsors/godoyrw**

[![Sponsor](https://img.shields.io/badge/Patrocinador-mgh-pink?logo=github)](https://github.com/sponsors/godoyrw)
