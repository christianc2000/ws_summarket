#Requires -Version 5.1
$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
Set-Location $projectRoot

function Import-DotEnv {
  param([string]$Path)

  if (-not (Test-Path $Path)) {
    Write-Host "No existe $Path — copia .env.example a .env y ajusta tus credenciales." -ForegroundColor Yellow
    Write-Host "  copy .env.example .env" -ForegroundColor Cyan
    exit 1
  }

  Get-Content $Path | ForEach-Object {
    $line = $_.Trim()
    if (-not $line -or $line.StartsWith('#')) { return }
    $parts = $line -split '=', 2
    if ($parts.Length -ne 2) { return }
    $name = $parts[0].Trim()
    $value = $parts[1].Trim().Trim('"').Trim("'")
    Set-Item -Path "env:$name" -Value $value
  }
}

Import-DotEnv (Join-Path $projectRoot '.env')

Write-Host "Arrancando ws_summarket en http://localhost:$(if ($env:SERVER_PORT) { $env:SERVER_PORT } else { '8080' }) ..." -ForegroundColor Green
Write-Host "BD: $($env:DB_USER)@$($env:DB_HOST):$($env:DB_PORT)/$($env:DB_NAME)" -ForegroundColor DarkGray

mvn spring-boot:run
