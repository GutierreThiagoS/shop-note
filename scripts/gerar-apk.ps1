<#
.SYNOPSIS
  Gera o APK do ShopNote com nome amigável e cuida da versão.

.DESCRIPTION
  Ajusta a linha "version:" do pubspec.yaml conforme o tipo de mudança,
  roda o "flutter build apk" e mostra/abre a pasta com o APK:
    build\app\outputs\shopnote-apk\app-shop-note-1-0-0-release.apk

  Regras de versão (MAIOR.MENOR.CORREÇÃO+BUILD):
    -Mudanca correcao  -> só correções de bug      1.0.0 -> 1.0.1
    -Mudanca nova      -> funções novas            1.0.1 -> 1.1.0
    -Mudanca grande    -> mudança grande           1.1.0 -> 2.0.0
    -Versao 1.5.0      -> define a versão na mão
  O número de BUILD (+N) sobe 1 a cada APK de release (a Play Store exige).

.EXAMPLE
  .\scripts\gerar-apk.ps1                      # release, mesma versão, build +1
.EXAMPLE
  .\scripts\gerar-apk.ps1 -Tipo debug          # debug, não mexe na versão
.EXAMPLE
  .\scripts\gerar-apk.ps1 -Mudanca correcao    # 1.0.0+1 -> 1.0.1+2
.EXAMPLE
  .\scripts\gerar-apk.ps1 -Mudanca nova        # 1.0.1+2 -> 1.1.0+3
.EXAMPLE
  .\scripts\gerar-apk.ps1 -Versao 2.0.0        # 1.1.0+3 -> 2.0.0+4
.EXAMPLE
  .\scripts\gerar-apk.ps1 -PorAbi              # um APK por tipo de processador
#>
param(
    [ValidateSet('release', 'debug')]
    [string]$Tipo = 'release',

    [ValidateSet('nenhuma', 'correcao', 'nova', 'grande')]
    [string]$Mudanca = 'nenhuma',

    [string]$Versao = '',

    [switch]$SemAumentarBuild,

    [switch]$PorAbi
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$pubspec = Join-Path $root 'pubspec.yaml'
$utf8 = New-Object System.Text.UTF8Encoding($false)

$original = [System.IO.File]::ReadAllText($pubspec, $utf8)
$m = [regex]::Match($original, '(?m)^version:[ \t]*(\d+)\.(\d+)\.(\d+)\+(\d+)')
if (-not $m.Success) {
    throw "Não achei a linha 'version: X.Y.Z+N' no pubspec.yaml"
}

$maior = [int]$m.Groups[1].Value
$menor = [int]$m.Groups[2].Value
$correcao = [int]$m.Groups[3].Value
$build = [int]$m.Groups[4].Value
$antes = "$maior.$menor.$correcao+$build"

if ($Versao) {
    if ($Versao -notmatch '^\d+\.\d+\.\d+$') {
        throw "Versão inválida: '$Versao'. Use o formato 1.2.3"
    }
    $p = $Versao.Split('.')
    $maior = [int]$p[0]; $menor = [int]$p[1]; $correcao = [int]$p[2]
}
else {
    switch ($Mudanca) {
        'correcao' { $correcao++ }
        'nova' { $menor++; $correcao = 0 }
        'grande' { $maior++; $menor = 0; $correcao = 0 }
    }
}

# Debug sem mudança de versão: não gasta número de build.
$mudouNome = "$maior.$menor.$correcao" -ne "$($m.Groups[1].Value).$($m.Groups[2].Value).$($m.Groups[3].Value)"
if (-not $SemAumentarBuild -and ($Tipo -eq 'release' -or $mudouNome)) {
    $build++
}
$depois = "$maior.$menor.$correcao+$build"

if ($depois -ne $antes) {
    $novo = $original.Substring(0, $m.Index) + "version: $depois" +
        $original.Substring($m.Index + $m.Length)
    [System.IO.File]::WriteAllText($pubspec, $novo, $utf8)
    Write-Host "Versão: $antes -> $depois" -ForegroundColor Cyan
}
else {
    Write-Host "Versão: $antes (sem mudança)" -ForegroundColor Cyan
}

Push-Location $root
try {
    $argumentos = @('build', 'apk', "--$Tipo")
    if ($PorAbi) { $argumentos += '--split-per-abi' }
    Write-Host "Rodando: flutter $($argumentos -join ' ')" -ForegroundColor DarkGray
    & flutter @argumentos
    if ($LASTEXITCODE -ne 0) {
        # Build falhou: volta a versão para não "pular" números.
        [System.IO.File]::WriteAllText($pubspec, $original, $utf8)
        throw "O build falhou. A versão voltou para $antes."
    }
}
finally {
    Pop-Location
}

$pasta = Join-Path $root 'build\app\outputs\shopnote-apk'
$prefixo = "app-shop-note-$maior-$menor-$correcao"
$apks = Get-ChildItem $pasta -Filter "$prefixo*-$Tipo.apk" -ErrorAction SilentlyContinue
if ($apks) {
    Write-Host ''
    Write-Host 'APK gerado:' -ForegroundColor Green
    $apks | ForEach-Object {
        $mb = [math]::Round($_.Length / 1MB, 1)
        Write-Host "  $($_.FullName)  ($mb MB)" -ForegroundColor Green
    }
    Start-Process explorer.exe $pasta
}
else {
    Write-Host "Build ok, mas não encontrei o APK em $pasta" -ForegroundColor Yellow
}
