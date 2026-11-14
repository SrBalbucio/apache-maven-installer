<#
.SYNOPSIS
    Descobre a versao estavel mais recente do Apache Maven publicada no Maven Central.

.DESCRIPTION
    Le o maven-metadata.xml oficial e ignora prereleases (alpha/beta/rc/M).
    O campo <latest> do Apache nao serve para isso: hoje ele aponta para
    4.0.0-rc-7, que nao e uma versao estavel.

.PARAMETER Line
    Restringe a uma linha de versao (3 ou 4). Sem isso, retorna a maior
    versao estavel entre todas as linhas.

.PARAMETER OutFile
    Tambem grava a versao encontrada nesse arquivo.

.EXAMPLE
    .\get-latest-maven.ps1
    3.10.0

.EXAMPLE
    .\get-latest-maven.ps1 -Line 4 -OutFile build\version.txt
#>
[CmdletBinding()]
param(
    [int]$Line = 0,
    [string]$OutFile,
    [string]$MetadataUrl = 'https://repo1.maven.org/maven2/org/apache/maven/apache-maven/maven-metadata.xml'
)

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$ProgressPreference = 'SilentlyContinue'

$response = Invoke-WebRequest -Uri $MetadataUrl -UseBasicParsing
[xml]$metadata = $response.Content

$pattern = if ($Line -gt 0) { "^$Line\.\d+\.\d+$" } else { '^\d+\.\d+\.\d+$' }

$stable = @($metadata.metadata.versioning.versions.version | Where-Object { $_ -match $pattern })
if ($stable.Count -eq 0) {
    throw "Nenhuma versao estavel encontrada (linha='$Line') em $MetadataUrl"
}

$version = $stable |
    Sort-Object { [version]$_ } -Descending |
    Select-Object -First 1

if ($OutFile) {
    $dir = Split-Path -Parent $OutFile
    if ($dir) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    Set-Content -Path $OutFile -Value $version -NoNewline -Encoding ASCII
}

Write-Output $version
