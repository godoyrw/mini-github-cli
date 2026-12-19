# Política de segurança

## Versões com suporte

Só a versão mais recente recebe correções de segurança. Veja a sua com `mgh --version`.

## Como relatar uma vulnerabilidade

Não abra uma issue pública. Acesse [Security → Report a vulnerability](https://github.com/godoyrw/mini-github-cli/security/advisories/new) e envie um relato privado com:

- a versão do `mgh`, do Bash e do Git, e o sistema operacional;
- os passos para reproduzir, de preferência em um repositório de teste;
- o impacto: o que alguém conseguiria fazer.

Remova tokens, senhas e URLs privadas do relato.

## O que é considerado vulnerabilidade

- Execução de código a partir de nomes de branch, argumentos ou dados vindos do remoto.
- Remoção ou sobrescrita de branches ou commits que contorne as [proteções documentadas](README.md#proteções).
- Alteração indevida de arquivos pelo `install.sh` ou pelo `remove.sh`.

Não são vulnerabilidades do `mgh`:

- a perda de commits ao usar `delete --force`, que é o comportamento documentado;
- falhas do próprio Git, do Bash ou do servidor remoto, que devem ser relatadas aos respectivos projetos.

## Como o mgh funciona

- Não pede nem armazena credenciais: a autenticação é feita pelo Git.
- Só acessa a rede por meio do Git, nos remotos configurados no repositório.
- É instalado na pasta do usuário, sem `sudo`.
- Os hooks do repositório são executados normalmente pelo Git. Use o `mgh` apenas em repositórios em que você confia.
- As proteções de branch valem só para quem usa o `mgh`. Para garanti-las, configure também a proteção de branches no servidor.
