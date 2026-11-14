<#
.SYNOPSIS
    Gera o instalador .exe do Apache Maven para Windows.

.DESCRIPTION
    Baixa o zip binario oficial, confere o SHA-512 publicado pelo Apache,
    extrai o payload e compila installer\maven.iss com o ISCC (Inno Setup).

.PARAMETER Version
    Versao a empacotar. Use 'latest' (padrao) para a maior versao estavel.

.PARAMETER LocalZip
    Usa um zip ja baixado em vez de baixar de novo (util em conexao lenta).
    O hash continua sendo conferido contra o .sha512 publicado.

.PARAMETER IsccPath
    Caminho do ISCC.exe. Se omitido, procura no registro e nos locais padrao.

.PARAMETER KeepPayload
    Reaproveita build\payload se ele ja for da versao pedida.

.EXAMPLE
    .\build-installer.ps1

.EXAMPLE
    .\build-installer.ps1 -Version 3.10.0 -LocalZip "$HOME\Downloads\apache-maven-3.10.0-bin.zip"
#>
[CmdletBinding()]
param(
    [string]$Version = 'latest',
    [string]$OutputDir,
    [string]$BuildDir,
    [string]$LocalZip,
    [string]$IsccPath,
    [switch]$KeepPayload
)

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$ProgressPreference = 'SilentlyContinue'

$RepoRoot = Split-Path -Parent $PSScriptRoot
if (-not $OutputDir) { $OutputDir = Join-Path $RepoRoot 'dist' }
if (-not $BuildDir) { $BuildDir = Join-Path $RepoRoot 'build' }

$CacheDir = Join-Path $BuildDir 'cache'
$PayloadDir = Join-Path $BuildDir 'payload'
$VersionFile = Join-Path $BuildDir 'version.txt'

function Write-Step {
    param([string]$Message)
    Write-Host "==> $Message" -ForegroundColor Cyan
}

function Get-FileNameFromUrl {
    param([string]$Url)
    return ($Url -split '/')[-1]
}

function Resolve-MavenVersion {
    param([string]$Requested)

    if ($Requested -ne 'latest') {
        if ($Requested -notmatch '^\d+\.\d+\.\d+$') {
            throw "Versao invalida: '$Requested'. Use 'latest' ou algo como 3.10.0."
        }
        return $Requested
    }

    Write-Step 'Consultando a ultima versao estavel no Maven Central'
    $script = Join-Path $PSScriptRoot 'get-latest-maven.ps1'
    $resolved = & $script
    return "$resolved".Trim()
}

function Get-MinJavaVersion {
    param([string]$MavenVersion)
    $major = [int](($MavenVersion -split '\.')[0])
    if ($major -ge 4) { return '17' }
    return '8'
}

function Find-Iscc {
    param([string]$Explicit)

    if ($Explicit) {
        if (-not (Test-Path -LiteralPath $Explicit)) {
            throw "ISCC.exe nao encontrado em '$Explicit'."
        }
        return (Resolve-Path -LiteralPath $Explicit).Path
    }

    $candidates = @()

    $uninstallRoots = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall'
    )
    foreach ($root in $uninstallRoots) {
        Get-ChildItem -Path $root -ErrorAction SilentlyContinue | ForEach-Object {
            $props = Get-ItemProperty -Path $_.PSPath -ErrorAction SilentlyContinue
            if ($props.DisplayName -like 'Inno Setup*' -and $props.InstallLocation) {
                $candidates += Join-Path $props.InstallLocation 'ISCC.exe'
            }
        }
    }

    $candidates += @(
        'C:\Program Files\Inno Setup 7\ISCC.exe',
        'C:\Program Files\Inno Setup 6\ISCC.exe',
        'C:\Program Files (x86)\Inno Setup 6\ISCC.exe',
        'C:\Program Files (x86)\Inno Setup 5\ISCC.exe'
    )

    $command = Get-Command 'iscc.exe' -ErrorAction SilentlyContinue
    if ($command) { $candidates += $command.Source }

    $found = $candidates | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -First 1
    if (-not $found) {
        throw 'ISCC.exe nao encontrado. Instale o Inno Setup ou passe -IsccPath.'
    }
    return $found
}

function Assert-Hash {
    param([string]$FilePath, [string]$ExpectedSha512)

    Write-Step "Conferindo SHA-512 de $(Split-Path -Leaf $FilePath)"
    $actual = (Get-FileHash -LiteralPath $FilePath -Algorithm SHA512).Hash.ToUpperInvariant()
    $expected = $ExpectedSha512.Trim().ToUpperInvariant()
    if ($actual -ne $expected) {
        throw "Hash nao confere para $FilePath`n  esperado: $expected`n  obtido:   $actual"
    }
}

function Get-Text {
    param([string]$Url)
    return (Invoke-WebRequest -Uri $Url -UseBasicParsing).Content
}

function Save-Download {
    param([string]$Url, [string]$Destination)

    New-Item -ItemType Directory -Path (Split-Path -Parent $Destination) -Force | Out-Null
    Write-Step "Baixando $Url"
    Invoke-WebRequest -Uri $Url -OutFile $Destination -UseBasicParsing
}

function Expand-Payload {
    param([string]$ZipPath, [string]$Destination, [string]$ExpectedTopDir)

    if (Test-Path -LiteralPath $Destination) {
        Remove-Item -LiteralPath $Destination -Recurse -Force
    }
    New-Item -ItemType Directory -Path $Destination -Force | Out-Null

    $temp = Join-Path $BuildDir 'tmp-extract'
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
    New-Item -ItemType Directory -Path $temp -Force | Out-Null

    Write-Step "Extraindo $(Split-Path -Leaf $ZipPath)"
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [System.IO.Compression.ZipFile]::ExtractToDirectory($ZipPath, $temp)

    # O zip oficial traz tudo dentro de apache-maven-<versao>/. Removemos esse
    # nivel para o instalador ter bin/ e lib/ direto em {app}.
    $top = Join-Path $temp $ExpectedTopDir
    if (-not (Test-Path -LiteralPath $top)) {
        $dirs = @(Get-ChildItem -LiteralPath $temp -Directory)
        if ($dirs.Count -ne 1) {
            throw "Estrutura inesperada no zip: esperava a pasta '$ExpectedTopDir'."
        }
        $top = $dirs[0].FullName
    }

    Get-ChildItem -LiteralPath $top -Force | ForEach-Object {
        Move-Item -LiteralPath $_.FullName -Destination $Destination -Force
    }
    Remove-Item -LiteralPath $temp -Recurse -Force
}

# ---------------------------------------------------------------------------
# 1. Resolver versao
# ---------------------------------------------------------------------------

$MavenVersion = Resolve-MavenVersion -Requested $Version
$MinJava = Get-MinJavaVersion -MavenVersion $MavenVersion
Write-Host "    Maven: $MavenVersion (JDK minimo: $MinJava)" -ForegroundColor DarkGray

$centralBase = "https://repo1.maven.org/maven2/org/apache/maven/apache-maven/$MavenVersion"
$mirrors = @(
    "$centralBase/apache-maven-$MavenVersion-bin.zip",
    "https://dlcdn.apache.org/maven/maven-3/$MavenVersion/binaries/apache-maven-$MavenVersion-bin.zip",
    "https://archive.apache.org/dist/maven/maven-3/$MavenVersion/binaries/apache-maven-$MavenVersion-bin.zip"
)

$zipName = "apache-maven-$MavenVersion-bin.zip"
$zipPath = Join-Path $CacheDir $zipName
$shaPath = "$zipPath.sha512"

# ---------------------------------------------------------------------------
# 2. Obter o zip (local ou download) + checksum oficial
# ---------------------------------------------------------------------------

$expectedSha = $null
try {
    $expectedSha = (Get-Text "$centralBase/$zipName.sha512").Trim()
} catch {
    Write-Warning "Nao foi possivel obter o .sha512 do Maven Central: $($_.Exception.Message)"
    foreach ($mirror in $mirrors[1..2]) {
        try {
            $expectedSha = (Get-Text "$mirror.sha512").Trim()
            break
        } catch { }
    }
    if ($expectedSha) { Set-Content -LiteralPath $shaPath -Value $expectedSha -Encoding ASCII }
}

if ($LocalZip) {
    if (-not (Test-Path -LiteralPath $LocalZip)) { throw "Zip local nao encontrado: $LocalZip" }
    New-Item -ItemType Directory -Path $CacheDir -Force | Out-Null
    Copy-Item -LiteralPath $LocalZip -Destination $zipPath -Force
    Write-Step "Usando zip local $LocalZip"
} elseif (-not (Test-Path -LiteralPath $zipPath)) {
    $downloaded = $false
    foreach ($mirror in $mirrors) {
        try {
            Save-Download -Url $mirror -Destination $zipPath
            $downloaded = $true
            break
        } catch {
            Write-Warning "Falhou em $mirror : $($_.Exception.Message)"
        }
    }
    if (-not $downloaded) { throw "Nao foi possivel baixar $zipName de nenhum mirror." }
} else {
    Write-Step "Reaproveitando $zipPath"
}

if ($expectedSha) {
    Assert-Hash -FilePath $zipPath -ExpectedSha512 $expectedSha
} else {
    Write-Warning 'Sem checksum publicado: seguindo sem validar o zip (nao recomendado).'
}

# ---------------------------------------------------------------------------
# 3. Payload
# ---------------------------------------------------------------------------

$payloadMarker = Join-Path $PayloadDir '.maven-version'
if ($KeepPayload -and (Test-Path -LiteralPath $payloadMarker) -and
    ((Get-Content -LiteralPath $payloadMarker -Raw).Trim() -eq $MavenVersion)) {
    Write-Step "Reaproveitando payload existente ($MavenVersion)"
} else {
    Expand-Payload -ZipPath $zipPath -Destination $PayloadDir -ExpectedTopDir "apache-maven-$MavenVersion"
    Set-Content -LiteralPath $payloadMarker -Value $MavenVersion -NoNewline -Encoding ASCII
}

# ---------------------------------------------------------------------------
# 4. Compilar o instalador
# ---------------------------------------------------------------------------

$iscc = Find-Iscc -Explicit $IsccPath
New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null

Write-Step "Compilando com $iscc"
$isccArgs = @(
    "/DMyAppVersion=$MavenVersion",
    "/DPayloadDir=$PayloadDir",
    "/DOutputDir=$OutputDir",
    "/DMinJavaVersion=$MinJava",
    (Join-Path $RepoRoot 'installer\maven.iss')
)

& $iscc @isccArgs
if ($LASTEXITCODE -ne 0) {
    throw "ISCC falhou com codigo $LASTEXITCODE."
}

$exe = Join-Path $OutputDir "apache-maven-$MavenVersion-windows-setup.exe"
if (-not (Test-Path -LiteralPath $exe)) {
    throw "O instalador esperado nao foi gerado: $exe"
}

Set-Content -LiteralPath $VersionFile -Value $MavenVersion -NoNewline -Encoding ASCII

$sizeMb = [math]::Round((Get-Item -LiteralPath $exe).Length / 1MB, 2)
$sha256 = (Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash.ToLowerInvariant()

Write-Host ''
Write-Host "Instalador gerado: $exe" -ForegroundColor Green
Write-Host "  tamanho: $sizeMb MB"
Write-Host "  sha256:  $sha256"
