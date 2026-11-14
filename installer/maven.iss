; ============================================================================
;  Instalador Windows do Apache Maven  (projeto NAO-OFICIAL)
;
;  Este script empacota uma distribuicao binaria oficial do Apache Maven
;  (https://maven.apache.org/download.cgi) e automatiza o que normalmente
;  seria feito a mao: extrair o zip, copiar para uma pasta e ajustar o PATH.
;
;  O Maven em si continua licenciado sob Apache License 2.0 (ver LICENSE e
;  NOTICE distribuidos junto com o payload).
;
;  Compile com:
;    iscc /DMyAppVersion=3.10.0 /DPayloadDir=..\build\payload ^
;         /DOutputDir=..\dist installer\maven.iss
; ============================================================================

#define MyAppName "Apache Maven"
#define MyAppPublisher "Apache Maven (instalador nao-oficial)"
#define MyAppUrl "https://maven.apache.org/"
#define MyRepoUrl "https://github.com/SrBalbucio/apache-maven-installer"

#ifndef MyAppVersion
  #define MyAppVersion "0.0.0"
#endif

; Pasta que contem bin/, boot/, conf/, lib/, LICENSE, NOTICE (ja sem o
; diretorio apache-maven-<versao> que vem dentro do zip oficial).
#ifndef PayloadDir
  #define PayloadDir "..\build\payload"
#endif

#ifndef OutputDir
  #define OutputDir "..\dist"
#endif

; JDK minimo exigido pela linha do Maven (8 para 3.x, 17 para 4.x).
#ifndef MinJavaVersion
  #define MinJavaVersion "8"
#endif

[Setup]
; AppId fixo: mantem upgrades e desinstalacao funcionando entre versoes.
AppId={{0D9C6A2B-7E51-4B3F-9A8C-2F4D6E1B7C33}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppUrl}
AppSupportURL={#MyRepoUrl}/issues
AppUpdatesURL={#MyRepoUrl}/releases
VersionInfoVersion={#MyAppVersion}
VersionInfoDescription=Instalador Windows do Apache Maven {#MyAppVersion} (nao-oficial)
VersionInfoProductName={#MyAppName}
VersionInfoProductVersion={#MyAppVersion}

; Per-user por padrao (sem UAC). O usuario pode escolher "todos os usuarios"
; no wizard, o que eleva e instala em Program Files com PATH de sistema.
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog

DefaultDirName={autopf}\Apache Maven
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
UsePreviousAppDir=yes

LicenseFile={#PayloadDir}\LICENSE
OutputDir={#OutputDir}
OutputBaseFilename=apache-maven-{#MyAppVersion}-windows-setup
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
ChangesEnvironment=yes
SetupLogging=yes
UninstallDisplayName={#MyAppName} {#MyAppVersion}

; x64compatible so existe a partir do Inno Setup 6.3; em compiladores mais
; antigos (ex.: imagens Wine com 6.2) caimos no valor antigo equivalente.
#if VER >= EncodeVer(6,3,0)
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
#else
ArchitecturesAllowed=x64
ArchitecturesInstallIn64BitMode=x64
#endif

[Languages]
Name: "brazilianportuguese"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[CustomMessages]
brazilianportuguese.IntegrationGroup=Integracao com o sistema
brazilianportuguese.AddToPath=Adicionar o Maven ao PATH (recomendado)
brazilianportuguese.OpenConsole=Abrir um terminal e verificar a instalacao (mvn -v)
brazilianportuguese.JavaMissing=Nenhum Java Development Kit (JDK) compativel foi encontrado.%n%nO Maven {#MyAppVersion} precisa de um JDK %1 ou superior para executar. A instalacao vai continuar, mas o comando "mvn" so funcionara depois que voce instalar um JDK e configura-lo no JAVA_HOME ou no PATH.%n%nDownload sugerido: https://adoptium.net/
brazilianportuguese.JavaOutdated=Foi encontrado um Java %1, mas o Maven {#MyAppVersion} precisa do JDK %2 ou superior.%n%nA instalacao vai continuar, mas o comando "mvn" pode falhar ao executar.%n%nDownload sugerido: https://adoptium.net/
brazilianportuguese.ExistingMaven=Ja existe um Maven no PATH:%n%n%1%n%nO novo foi adicionado ao final do PATH, portanto o Maven existente continua tendo prioridade. Se quiser usar o novo, remova ou reordene a entrada antiga em Variaveis de Ambiente.
english.IntegrationGroup=System integration
english.AddToPath=Add Maven to the PATH (recommended)
english.OpenConsole=Open a terminal and verify the installation (mvn -v)
english.JavaMissing=No compatible Java Development Kit (JDK) was found.%n%nApache Maven {#MyAppVersion} requires JDK %1 or newer to run. Setup will continue, but the "mvn" command will only work after you install a JDK and set it in JAVA_HOME or the PATH.%n%nSuggested download: https://adoptium.net/
english.JavaOutdated=Java %1 was found, but Apache Maven {#MyAppVersion} requires JDK %2 or newer.%n%nSetup will continue, but the "mvn" command may fail to run.%n%nSuggested download: https://adoptium.net/
english.ExistingMaven=A Maven installation is already in the PATH:%n%n%1%n%nThe new one was appended to the end of the PATH, so the existing Maven keeps precedence. Remove or reorder the old entry in Environment Variables if you want to use the new one.

[Tasks]
Name: "addtopath"; Description: "{cm:AddToPath}"; GroupDescription: "{cm:IntegrationGroup}"

[Files]
; .maven-version e um marcador interno do build, nao faz parte da distribuicao.
; conf\ e tratado a parte logo abaixo para nao sobrescrever configuracoes.
Source: "{#PayloadDir}\*"; DestDir: "{app}"; Excludes: ".maven-version,\conf\*"; Flags: ignoreversion recursesubdirs createallsubdirs

; conf\settings.xml e conf\toolchains.xml costumam ser editados pelo usuario:
; so criamos se ainda nao existirem, preservando customizacoes em upgrades.
Source: "{#PayloadDir}\conf\*"; DestDir: "{app}\conf"; Flags: onlyifdoesntexist recursesubdirs createallsubdirs

; Em upgrades o diretorio e o mesmo ({autopf}\Apache Maven), entao limpamos as
; pastas versionadas antes de copiar para nao deixar jars da versao anterior.
; conf/ fica de fora de proposito: pode conter settings.xml editado pelo usuario.
[InstallDelete]
Type: filesandordirs; Name: "{app}\bin"
Type: filesandordirs; Name: "{app}\boot"
Type: filesandordirs; Name: "{app}\lib"

[Registry]
; HKA = HKCU quando per-user, HKLM quando all-users. Check evita duplicar a
; entrada; ChangesEnvironment avisa o Windows para recarregar o ambiente.
Root: HKA; Subkey: "Environment"; ValueType: expandsz; ValueName: "Path"; ValueData: "{olddata};{app}\bin"; Tasks: addtopath; Check: NeedsAddPath('{app}\bin')

[Run]
Filename: "{cmd}"; Parameters: "/k ""{app}\bin\mvn.cmd -v"""; WorkingDir: "{app}"; Description: "{cm:OpenConsole}"; Flags: postinstall shellexec nowait skipifsilent unchecked

[Code]
const
  EnvironmentKey = 'Environment';

function RootKey(): Integer;
begin
  if IsAdminInstallMode then
    Result := HKEY_LOCAL_MACHINE
  else
    Result := HKEY_CURRENT_USER;
end;

{ --------------------------------------------------------------------------
  PATH: evitar duplicata na instalacao e remover a entrada na desinstalacao.
  O Inno Setup nao remove valores de PATH automaticamente.
  -------------------------------------------------------------------------- }

function NeedsAddPath(Param: string): Boolean;
var
  OrigPath, Dir: string;
begin
  { O Inno nem sempre entrega o parametro de Check com as constantes
    expandidas; ExpandConstant e no-op quando ja veio expandido. }
  Dir := ExpandConstant(Param);

  if not RegQueryStringValue(RootKey(), EnvironmentKey, 'Path', OrigPath) then
  begin
    Result := True;
    Exit;
  end;
  Result := Pos(';' + Uppercase(Dir) + ';', ';' + Uppercase(OrigPath) + ';') = 0;
end;

procedure RemoveFromPath(const Dir: String);
var
  OrigPath, NewPath, Part, Rest: String;
  P: Integer;
begin
  if not RegQueryStringValue(RootKey(), EnvironmentKey, 'Path', OrigPath) then
    Exit;

  NewPath := '';
  Rest := OrigPath;
  while Rest <> '' do
  begin
    P := Pos(';', Rest);
    if P = 0 then
    begin
      Part := Rest;
      Rest := '';
    end
    else
    begin
      Part := Copy(Rest, 1, P - 1);
      Rest := Copy(Rest, P + 1, Length(Rest) - P);
    end;

    if (Part <> '') and (CompareText(Part, Dir) <> 0) then
    begin
      if NewPath <> '' then
        NewPath := NewPath + ';';
      NewPath := NewPath + Part;
    end;
  end;

  if CompareText(NewPath, OrigPath) <> 0 then
    RegWriteExpandStringValue(RootKey(), EnvironmentKey, 'Path', NewPath);
end;

{ Procura um executavel nas pastas do PATH. Nao usamos o comando "where"
  porque depender de shell aqui seria fragil. }
function FindInPath(const FileName: String): String;
var
  Rest, Dir: String;
  P: Integer;
begin
  Result := '';
  Rest := GetEnv('PATH');
  while Rest <> '' do
  begin
    P := Pos(';', Rest);
    if P = 0 then
    begin
      Dir := Rest;
      Rest := '';
    end
    else
    begin
      Dir := Copy(Rest, 1, P - 1);
      Rest := Copy(Rest, P + 1, Length(Rest) - P);
    end;

    Dir := RemoveQuotes(Trim(Dir));
    if (Dir <> '') and FileExists(AddBackslash(Dir) + FileName) then
    begin
      Result := AddBackslash(Dir) + FileName;
      Exit;
    end;
  end;
end;

{ --------------------------------------------------------------------------
  Deteccao de Java (apenas avisa, nunca bloqueia).

  A versao vem do arquivo "release" que acompanha qualquer JDK moderno
  (JAVA_VERSION="21.0.13"). Para JDK 8, que nao possui esse arquivo, usamos
  lib\tools.jar como indicativo. Nada aqui executa java.exe.
  -------------------------------------------------------------------------- }

{ "21.0.13" -> 21 ; "1.8.0_402" -> 8 }
function MajorFromVersionText(const Ver: String): Integer;
var
  Part: String;
  P: Integer;
begin
  Result := 0;
  if Ver = '' then
    Exit;

  P := Pos('.', Ver);
  if P > 0 then
    Part := Copy(Ver, 1, P - 1)
  else
    Part := Ver;

  if Part = '1' then
  begin
    Ver := Copy(Ver, P + 1, Length(Ver));
    P := Pos('.', Ver);
    if P > 0 then
      Part := Copy(Ver, 1, P - 1)
    else
      Part := Ver;
  end;

  Result := StrToIntDef(Part, 0);
end;

function JavaMajorFromHome(const Home: String): Integer;
var
  Releases: TArrayOfString;
  ReleaseFile, Line, Value: String;
  I, Q, Q2: Integer;
begin
  Result := 0;
  if Home = '' then
    Exit;

  Home := AddBackslash(RemoveQuotes(Trim(Home)));
  ReleaseFile := Home + 'release';

  if FileExists(ReleaseFile) and LoadStringsFromFile(ReleaseFile, Releases) then
    for I := 0 to GetArrayLength(Releases) - 1 do
    begin
      Line := Releases[I];
      if Pos('JAVA_VERSION=', Line) = 1 then
      begin
        Value := Line;
        Q := Pos('"', Value);
        if Q > 0 then
        begin
          Value := Copy(Value, Q + 1, Length(Value));
          Q2 := Pos('"', Value);
          if Q2 > 0 then
            Value := Copy(Value, 1, Q2 - 1);
          Result := MajorFromVersionText(Value);
          Exit;
        end;
      end;
    end;

  if (Result = 0) and FileExists(Home + 'lib\tools.jar') then
    Result := 8;
end;

function JavaMajorFromRegistry(const Root: Integer): Integer;
var
  Bases: TArrayOfString;
  Names: TArrayOfString;
  I, J, V, Best: Integer;
  JavaHome: String;
begin
  Best := 0;
  SetArrayLength(Bases, 5);
  Bases[0] := 'SOFTWARE\JavaSoft\JDK';
  Bases[1] := 'SOFTWARE\JavaSoft\JRE';
  Bases[2] := 'SOFTWARE\JavaSoft\Java Runtime Environment';
  Bases[3] := 'SOFTWARE\Eclipse Adoptium\JDK';
  Bases[4] := 'SOFTWARE\Azul Systems\Zulu';

  for I := 0 to GetArrayLength(Bases) - 1 do
  begin
    if RegGetSubkeyNames(Root, Bases[I], Names) then
      for J := 0 to GetArrayLength(Names) - 1 do
        if RegQueryStringValue(Root, Bases[I] + '\' + Names[J], 'JavaHome', JavaHome) then
        begin
          V := JavaMajorFromHome(JavaHome);
          if V > Best then
            Best := V;
        end;
  end;

  Result := Best;
end;

function GetBestJavaMajor: Integer;
var
  JavaExe: String;
begin
  Result := JavaMajorFromHome(GetEnv('JAVA_HOME'));
  if Result > 0 then
    Exit;

  Result := JavaMajorFromRegistry(HKEY_LOCAL_MACHINE);
  if Result = 0 then
    Result := JavaMajorFromRegistry(HKEY_CURRENT_USER);
  if Result > 0 then
    Exit;

  JavaExe := FindInPath('java.exe');
  if JavaExe <> '' then
    Result := JavaMajorFromHome(ExtractFileDir(ExtractFileDir(JavaExe)));
end;

function InitializeSetup: Boolean;
var
  MinJava, FoundJava: Integer;
  ExistingMaven: String;
begin
  Result := True;

  MinJava := StrToIntDef('{#MinJavaVersion}', 8);
  FoundJava := GetBestJavaMajor;

  { Em instalacoes silenciosas (CI, scripts) apenas registramos no log: um
    MsgBox bloquearia o processo esperando interacao. }
  if FoundJava = 0 then
  begin
    if WizardSilent then
      Log('Aviso: nenhum JDK encontrado; Maven {#MyAppVersion} exige JDK ' + IntToStr(MinJava) + '+.')
    else
      MsgBox(ExpandConstant('{cm:JavaMissing,' + IntToStr(MinJava) + '}'), mbInformation, MB_OK);
  end
  else if FoundJava < MinJava then
  begin
    if WizardSilent then
      Log('Aviso: Java ' + IntToStr(FoundJava) + ' encontrado; Maven exige JDK ' + IntToStr(MinJava) + '+.')
    else
      MsgBox(ExpandConstant('{cm:JavaOutdated,' + IntToStr(FoundJava) + ',' + IntToStr(MinJava) + '}'),
             mbInformation, MB_OK);
  end;

  ExistingMaven := FindInPath('mvn.cmd');
  if ExistingMaven = '' then
    ExistingMaven := FindInPath('mvn.exe');

  if ExistingMaven <> '' then
  begin
    if Pos(Lowercase('\Apache Maven\bin'), Lowercase(ExistingMaven)) = 0 then
    begin
      if WizardSilent then
        Log('Aviso: outro Maven no PATH: ' + ExistingMaven)
      else
        MsgBox(ExpandConstant('{cm:ExistingMaven,' + ExistingMaven + '}'), mbInformation, MB_OK);
    end;
  end;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usPostUninstall then
    RemoveFromPath(ExpandConstant('{app}\bin'));
end;
