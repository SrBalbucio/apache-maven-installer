# Pipeline (Woodpecker)

O arquivo `.woodpecker.yml` automatiza descoberta de versão, build e release.

## Eventos

| Evento | Steps | O que faz |
| --- | --- | --- |
| `cron` | `tag-new-releases` | procura versões estáveis novas e cria as tags `vX.Y.Z` |
| `tag` | `prepare` → `build-installer` → `release` | empacota aquela versão e publica no GitHub Releases |
| `push` | `prepare` → `build-installer` | compila o `.exe` como smoke test, sem release |

## Por que o cron não publica direto

O `woodpeckerci/plugin-release` só aceita o evento `tag`. Então o cron apenas
**cria e envia a tag**; o pipeline de tag é quem faz build + release. Isso
mantém o release amarrado a um commit e torna o processo idempotente — tag ou
release que já existem são ignorados (`file-exists: skip`).

## Configuração no Woodpecker

1. Habilite o repositório.
2. Em **Settings → Secrets**, crie `github_token` com permissão de escrita em
   *Contents* (fine-grained) ou escopo `repo` (clássico). O mesmo token é usado
   para o push das tags e para o release.
3. Em **Settings → Crons**, crie `maven-nightly` (ex.: `0 6 * * *`, em UTC).

## Preparação (`prepare`)

Roda `scripts/ci-prepare.sh`, que:

- em evento `tag`, empacota exatamente a versão da tag (`v3.9.16` → `3.9.16`) —
  é o que permite republicar uma versão antiga;
- nos demais eventos, empacota a maior versão estável do momento;
- baixa o zip dos mesmos três mirrors do build local, confere o `SHA-512`
  oficial e extrai o payload;
- grava `build/version.txt` e `build/minjava.txt` (JDK mínimo da linha).

## Build (`build-installer`)

Usa a imagem `amake/innosetup`, que roda o Inno Setup sob Wine. A imagem é
fixada por **digest** para o pipeline não mudar de comportamento sem aviso — ao
atualizar, troque o digest e teste.

```
iscc "/DMyAppVersion=$(cat build/version.txt)" "/DMinJavaVersion=$(cat build/minjava.txt)" installer/maven.iss
```

**Cuidado com caminhos:** não passe caminhos POSIX absolutos (ex.:
`/woodpecker/...`) nos `/D`. Sob Wine o ISCC interpreta isso como caminho
relativo ao diretório do `.iss` e monta um caminho inválido. O `maven.iss` já
tem defaults relativos (`..\build\payload`, `..\dist`) que funcionam tanto no
Windows quanto no Wine.

## Release

Sobe `dist/*.exe` no GitHub Releases com checksum `sha256` e release notes
geradas automaticamente. `file-exists: skip` evita erro quando o release daquela
tag já existe.

## Tags manuais e linhas acompanhadas

`scripts/ci-tag-new-releases.sh` percorre as linhas em `MAVEN_LINES`
(padrão `3 4`). Quando o Maven 4.0.0 estável sair, ele passa a ser publicado
automaticamente; para parar de publicar 3.x, remova o `3` da lista.

Para (re)publicar uma versão específica sem esperar o cron:

```powershell
git tag v3.9.16
git push origin v3.9.16
```
