# Apache Maven — instalador Windows

Instalador `.exe` (Inno Setup) para o [Apache Maven](https://maven.apache.org/download.cgi),
feito para quem não quer baixar o zip, extrair na mão e editar o `PATH`.

O instalador:

- extrai a distribuição oficial do Maven em `%LOCALAPPDATA%\Programs\Apache Maven`
  (ou `C:\Program Files\Apache Maven` se você escolher "todos os usuários");
- adiciona `bin\` ao `PATH` — do usuário por padrão, do sistema no modo all-users;
- **remove a entrada do `PATH` na desinstalação** (o Inno Setup não faz isso sozinho);
- confere se existe um JDK compatível e avisa caso não exista (não bloqueia);
- avisa se já existe outro `mvn` no `PATH`, para você não ser surpreendido;
- nunca toca em `%USERPROFILE%\.m2` — seu repositório local fica intacto.

Os binários do Maven são os oficiais, sem modificação. Este projeto é **não-oficial**
e não é publicado nem endossado pela Apache Software Foundation. O Maven é
distribuído sob a [Apache License 2.0](https://www.apache.org/licenses/LICENSE-2.0)
(arquivos `LICENSE` e `NOTICE` vão junto na instalação).

## Requisitos

- Windows 10/11 (x64)
- JDK 8+ para Maven 3.x, JDK 17+ para Maven 4.x — o instalador apenas avisa,
  não instala Java. Sugestão: [Adoptium](https://adoptium.net/)
- Para compilar o instalador: [Inno Setup](https://jrsoftware.org/isdl.php) 6.3+ (testado com 7)

## Instalação

Via release: baixe `apache-maven-<versão>-windows-setup.exe` em
[Releases](https://github.com/SrBalbucio/apache-maven-installer/releases) e execute.

Instalação silenciosa (útil em scripts):

```powershell
.\apache-maven-3.10.0-windows-setup.exe /VERYSILENT /CURRENTUSER /NORESTART
# all-users (precisa de admin):
# .\apache-maven-3.10.0-windows-setup.exe /VERYSILENT /ALLUSERS /NORESTART
```

Depois de instalar, abra um terminal **novo** (o `PATH` só é recarregado em
processos novos) e rode:

```powershell
mvn -v
```

## Compilando localmente

```powershell
# última versão estável, baixando do Maven Central
.\scripts\build-installer.ps1

# versão específica reaproveitando um zip já baixado
.\scripts\build-installer.ps1 -Version 3.10.0 -LocalZip "$HOME\Downloads\apache-maven-3.10.0-bin.zip"

# se o ISCC não estiver nos caminhos padrão
.\scripts\build-installer.ps1 -IsccPath "D:\Inno Setup 7\ISCC.exe"
```

Saída em `dist\`. O script confere o `SHA-512` publicado pelo Apache antes de
extrair — se o hash não bater, ele aborta.

Só a versão: `.\scripts\get-latest-maven.ps1` (ou `-Line 4` para a linha 4.x).

## Pipeline (Woodpecker)

`.woodpecker.yml` tem três gatilhos:

| Evento | O que roda |
| --- | --- |
| `cron` | procura versões estáveis novas e cria as tags `vX.Y.Z` |
| `tag` | empacota aquela versão e publica no GitHub Releases |
| `push` na `main` | só compila o `.exe` (smoke test, sem release) |

O cron não publica direto porque o `woodpeckerci/plugin-release` só aceita
evento `tag`: ele cria a tag, e o pipeline de tag faz build + release. Isso
mantém o release amarrado a um commit e torna tudo idempotente — tag/release
que já existem são ignorados (`file-exists: skip`).

Configuração no Woodpecker:

1. Habilite o repositório.
2. Em **Settings → Secrets**, crie `github_token` com permissão de escrita em
   *Contents* (fine-grained) ou escopo `repo` (clássico). O mesmo token é usado
   para fazer push das tags.
3. Em **Settings → Crons**, crie `maven-nightly` (ex.: `0 6 * * *`).

Linhas acompanhadas: `MAVEN_LINES` em `.woodpecker.yml` (padrão `3 4`). Quando
o Maven 4.0.0 estável sair, ele passa a ser publicado automaticamente; se quiser
parar de publicar 3.x, basta remover o `3` da lista.

Para (re)publicar uma versão específica sem esperar o cron:

```powershell
git tag v3.9.16
git push origin v3.9.16
```

## Limitações conhecidas

- **Não assinado digitalmente**: o SmartScreen vai exibir aviso na primeira
  execução. Assinatura de código (`SignTool` no Inno Setup) é um passo futuro.
- O instalador não configura `JAVA_HOME` nem `MAVEN_HOME`/`M2_HOME` — o Maven
  3.9+ não precisa deles e mexer nisso costuma quebrar outras ferramentas.
- `conf\settings.xml` não é apagado em upgrades (só `bin/`, `boot/` e `lib/`),
  então customizações nesse arquivo sobrevivem.
- A compilação no CI usa Inno Setup 6 sob Wine; o script é compatível com Inno 6 e 7.

## Estrutura

```
installer/maven.iss            script do Inno Setup
scripts/get-latest-maven.ps1   descobre a última versão estável
scripts/build-installer.ps1    baixa, valida o hash, extrai e compila
scripts/ci-prepare.sh          mesma preparação, em shell (CI)
scripts/ci-tag-new-releases.sh cria as tags no cron
.woodpecker.yml                pipeline
```
