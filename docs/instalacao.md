# Instalação e desinstalação

Detalhes do que o instalador faz no Windows, onde ele escreve e o que acontece
em upgrades e na remoção.

## Onde o Maven é instalado

| Modo | Pasta | `PATH` alterado |
| --- | --- | --- |
| Per-user (padrão) | `%LOCALAPPDATA%\Programs\Apache Maven` | `HKCU\Environment\Path` |
| All-users | `C:\Program Files\Apache Maven` | `HKLM\SYSTEM\...\Environment\Path` |

O wizard pergunta o modo; per-user não pede UAC, all-users pede elevação. Em
ambos os casos o `AppId` é fixo, então uma instalação nova é tratada como
upgrade da anterior e mantém a mesma pasta.

## O que é alterado no sistema

- **`PATH`**: `bin\` do Maven é acrescentado ao final, e só se ainda não estiver
  lá (o script confere antes de gravar). Como entra no fim, um Maven já
  existente continua tendo prioridade; o instalador avisa quando encontra um
  `mvn.cmd`/`mvn.exe` em outro lugar do `PATH`.
- **Desinstalação**: a entrada de `PATH` é removida de verdade. O Inno Setup não
  faz isso sozinho, então `installer\maven.iss` percorre o valor no
  `CurUninstallStepChanged` e reescreve sem o diretório do Maven.
- **Nada em `%USERPROFILE%\.m2`** é tocado — seu repositório local e
  `settings.xml` de usuário ficam como estão.
- **`JAVA_HOME`, `MAVEN_HOME`, `M2_HOME`** não são configurados de propósito.

## Verificação de Java

Antes de copiar arquivos o instalador tenta descobrir a versão de Java
disponível, nesta ordem:

1. `JAVA_HOME` (lendo o arquivo `release` do JDK);
2. registro: `JavaSoft\JDK`, `JavaSoft\JRE`, `JavaSoft\Java Runtime Environment`,
   `Eclipse Adoptium\JDK`, `Azul Systems\Zulu` (HKLM e depois HKCU);
3. um `java.exe` encontrado no `PATH`.

Nada disso executa `java.exe`. Se não achar JDK, ou se a versão for menor que a
mínima (JDK 8 para Maven 3.x, JDK 17 para 4.x), aparece um aviso — a instalação
**continua**, mas o `mvn` só vai funcionar depois que você instalar/configurar um
JDK. Em modo silencioso o aviso vai para o log em vez de abrir caixa de diálogo
(que travaria um script).

## Upgrade

Reinstalar por cima da mesma pasta substitui `bin\`, `boot\` e `lib\` — essas
pastas são apagadas antes da cópia para não sobrar jar da versão anterior — e
recria o restante.

`conf\` é a exceção: `conf\settings.xml` e `conf\toolchains.xml` são gravados
apenas se ainda não existirem. Customizações nesses arquivos sobrevivem ao
upgrade.

## Desinstalação

Use "Aplicativos e recursos" do Windows. Além de remover os arquivos, o
desinstalador retira o `bin\` do `PATH`. Arquivos que você criou dentro da pasta
de instalação (por exemplo, configurações em `conf\`) podem permanecer — remova
a pasta manualmente se quiser limpeza total.

## Opções de linha de comando

O instalador aceita as opções padrão do Inno Setup:

```powershell
# silencioso, só para o usuário atual
.\apache-maven-3.10.0-windows-setup.exe /VERYSILENT /CURRENTUSER /NORESTART

# silencioso, para todos os usuários (precisa de admin)
.\apache-maven-3.10.0-windows-setup.exe /VERYSILENT /ALLUSERS /NORESTART

# escolher a pasta e não adicionar ao PATH
.\apache-maven-3.10.0-windows-setup.exe /VERYSILENT /DIR="D:\tools\maven" /TASKS=""
```

O wizard oferece português do Brasil e inglês; o idioma do Windows é
pré-selecionado quando corresponde a um deles.

## Limitações conhecidas

- **Não assinado digitalmente**: o SmartScreen exibe aviso na primeira execução.
  Assinatura de código (`SignTool` no Inno Setup) é um passo futuro.
- O instalador não instala nem configura o JDK; ele apenas detecta e avisa.
- `conf\settings.xml` não é apagado em upgrades (só `bin/`, `boot/` e `lib/`),
  então customizações nesse arquivo sobrevivem — inclusive alterações que você
  talvez quisesse descartar.
- A compilação no CI usa Inno Setup 6 sob Wine; o script é compatível com Inno 6
  e 7.
