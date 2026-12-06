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

## Instalação

1. Baixe `apache-maven-<versão>-windows-setup.exe` em
   [Releases](https://github.com/SrBalbucio/apache-maven-installer/releases)
   e execute.
2. Escolha se o Maven fica só para você (padrão, sem UAC) ou para todos os
   usuários (pede admin).
3. Abra um terminal **novo** — o `PATH` só é recarregado em processos novos — e
   confira:

   ```powershell
   mvn -v
   ```

Instalação silenciosa (útil em scripts):

```powershell
.\apache-maven-3.10.0-windows-setup.exe /VERYSILENT /CURRENTUSER /NORESTART
# all-users (precisa de admin):
# .\apache-maven-3.10.0-windows-setup.exe /VERYSILENT /ALLUSERS /NORESTART
```

## Avisos rápidos

- **Não assinado digitalmente**: o SmartScreen vai exibir aviso na primeira
  execução.
- O instalador não configura `JAVA_HOME` nem `MAVEN_HOME`/`M2_HOME` — o Maven
  3.9+ não precisa deles.
- Já tem outro `mvn` no `PATH`? O novo é adicionado **no fim**, então o antigo
  continua tendo prioridade.

## Documentação

| Arquivo | Conteúdo |
| --- | --- |
| [docs/instalacao.md](docs/instalacao.md) | o que o instalador altera, upgrade, desinstalação, limitações |
| [docs/compilando.md](docs/compilando.md) | compilar o `.exe` localmente, parâmetros e cache |
| [docs/ci.md](docs/ci.md) | pipeline do Woodpecker, secrets, cron e releases |
| [docs/estrutura.md](docs/estrutura.md) | layout do repositório e como as peças se conectam |

## Licença

O Maven empacotado mantém a
[Apache License 2.0](https://www.apache.org/licenses/LICENSE-2.0); `LICENSE` e
`NOTICE` do Apache vão junto na instalação e o `LICENSE` é exibido no wizard.
