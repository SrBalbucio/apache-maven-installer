# Estrutura do repositório

```
installer/maven.iss            script do Inno Setup (instalador em si)
scripts/get-latest-maven.ps1   descobre a última versão estável
scripts/build-installer.ps1    baixa, valida o hash, extrai e compila (local)
scripts/ci-prepare.sh          mesma preparação, em shell (CI)
scripts/ci-tag-new-releases.sh cria as tags no cron
.woodpecker.yml                pipeline
docs/                          esta documentação
```

## Como as peças se conectam

```
get-latest-maven.ps1 ──┐
                       ├─> build-installer.ps1 ──> maven.iss ──> dist\*.exe
zip oficial do Apache ┘        (build\payload)

.woodpecker.yml ──> ci-prepare.sh ──> (build\payload) ──> iscc ──> release
                └──> ci-tag-new-releases.sh ──> tags vX.Y.Z
```

- **`get-latest-maven.ps1`** é a fonte da versão no fluxo local. O CI não usa o
  script PowerShell: ele repete a mesma lógica em `ci-prepare.sh` para rodar em
  Alpine com `sh`/`curl`.
- **`build-installer.ps1`** é o orquestrador local — resolve versão, baixa,
  confere hash, extrai o payload e chama o ISCC.
- **`ci-prepare.sh`** produz as mesmas saídas que o CI precisa
  (`build/version.txt`, `build/minjava.txt`, `build/payload/`).
- **`maven.iss`** é declarativo: recebe versão, payload, saída e JDK mínimo via
  `/D` e não assume caminhos absolutos. Toda a lógica de `PATH`, detecção de
  Java e limpeza no upgrade/desinstalação vive no bloco `[Code]`.
- **`ci-tag-new-releases.sh`** só existe para criar as tags que disparam o
  release (ver [ci.md](ci.md)).

## Convenções

- O `AppId` do Inno Setup é fixo — não troque, ou instalações existentes deixam
  de ser reconhecidas como upgrade.
- `conf\` é sempre preservado em upgrades; `bin\`, `boot\` e `lib\` são
  recriados.
- O payload nunca inclui o marcador `.maven-version`, que é só do build.
- Os binários do Maven não são modificados; `LICENSE` e `NOTICE` do Apache vão
  junto e o `LICENSE` é exibido no wizard.
