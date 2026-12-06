# Compilando o instalador localmente

Você precisa de Windows com PowerShell 5.1+ e do
[Inno Setup](https://jrsoftware.org/isdl.php) 6.3+ instalado (testado com a
versão 7). O script localiza o `ISCC.exe` sozinho: procura no registro
(`Inno Setup*` em Uninstall), em `C:\Program Files\Inno Setup 7\`,
`...\Inno Setup 6\`, `... (x86)\Inno Setup 6\`, `... (x86)\Inno Setup 5\` e, por
último, no `PATH`.

## Uso básico

```powershell
# última versão estável, baixando do Maven Central
.\scripts\build-installer.ps1

# versão específica reaproveitando um zip já baixado
.\scripts\build-installer.ps1 -Version 3.10.0 -LocalZip "$HOME\Downloads\apache-maven-3.10.0-bin.zip"

# se o ISCC não estiver nos caminhos padrão
.\scripts\build-installer.ps1 -IsccPath "D:\Inno Setup 7\ISCC.exe"
```

A saída vai para `dist\` como `apache-maven-<versão>-windows-setup.exe`, e o
script imprime tamanho e `SHA-256` do arquivo gerado.

## O que o script faz

1. **Resolve a versão** — `latest` delega para `get-latest-maven.ps1`; uma
   versão explícita precisa casar com `X.Y.Z`.
2. **Obtém o zip** — tenta, nesta ordem:
   `repo1.maven.org/.../<versão>/apache-maven-<versão>-bin.zip`,
   `dlcdn.apache.org/maven/maven-3/...` e
   `archive.apache.org/dist/maven/maven-3/...`. O zip fica em
   `build\cache\` e é reaproveitado se já existir.
3. **Confere o `SHA-512`** publicado pelo Apache (o `.sha512` vem do Maven
   Central, com fallback nos mirrors). Se o hash não bater, **aborta**. Sem
   checksum publicado ele segue com aviso — não recomendado.
4. **Extrai o payload** em `build\payload\`, removendo o nível
   `apache-maven-<versão>/` que vem dentro do zip.
5. **Compila** `installer\maven.iss` com os `#define` calculados
   (`MyAppVersion`, `PayloadDir`, `OutputDir`, `MinJavaVersion`) e grava
   `build\version.txt`.

A versão mínima de Java é derivada da linha do Maven: 17 para 4.x, 8 para 3.x.

## Parâmetros

| Parâmetro | Para que serve |
| --- | --- |
| `-Version` | versão a empacotar; padrão `latest` |
| `-OutputDir` | pasta de saída; padrão `dist\` |
| `-BuildDir` | pasta de trabalho; padrão `build\` |
| `-LocalZip` | usa um zip já baixado (o hash continua sendo conferido) |
| `-IsccPath` | caminho explícito do `ISCC.exe` |
| `-KeepPayload` | reaproveita `build\payload` se o marcador `.maven-version` for da versão pedida |

## Cache e reprodutibilidade

- `build\cache\apache-maven-<versão>-bin.zip` e `.sha512` evitam downloads
  repetidos.
- `build\payload\.maven-version` guarda a versão extraída; é um marcador
  interno e é excluído do instalador.
- `build\version.txt` registra a última versão compilada.

## Descobrir a versão sem compilar

```powershell
.\scripts\get-latest-maven.ps1            # maior versão estável de qualquer linha
.\scripts\get-latest-maven.ps1 -Line 4    # restringe à linha 4.x
.\scripts\get-latest-maven.ps1 -OutFile build\version.txt
```

O script lê o `maven-metadata.xml` do Maven Central e ignora prereleases
(`alpha`, `beta`, `rc`, `M`...), porque o campo `<latest>` do Apache aponta para
versões de pré-lançamento.

## Só o payload (sem compilar)

Equivalente em shell, usado pelo CI:

```sh
sh scripts/ci-prepare.sh
```

Ele gera `build\version.txt`, `build\minjava.txt` e `build\payload\`. É útil para
depurar a preparação sem depender do Inno Setup.
