@echo off
rem Logos Node for Windows (unofficial, maintainer OPDE) - one-click update for any install (builds 6 and later).
rem Put this file into your node folder (next to panel.ps1) and double-click it. It runs your panel's own signed
rem updater (same checks, backup and automatic rollback as menu U) against the signed manifest of the newest GitHub release, then puts
rem your settings file back exactly as it was. Keys, chain data and settings are never changed.
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$t=[IO.File]::ReadAllText('%~f0'); iex (($t -split '(?m)^:PSCODE\r?$')[-1])"
echo.
pause
exit /b
:PSCODE
$ErrorActionPreference = 'Stop'
$url = 'https://github.com/yayguru/logos-node-windows/releases/latest/download/manifest.json'
if (-not (Test-Path -LiteralPath '.\panel.ps1')) { Write-Host 'Put this file into your Logos Node folder (next to panel.ps1 and LogosNode.bat), then double-click it again.' -ForegroundColor Yellow; return }
$ini = (@(& powershell -NoProfile -ExecutionPolicy Bypass -File .\panel.ps1 --settings-file) | ? { $_ } | select -Last 1)
$ini = "$ini".Trim()
if ($ini -notmatch '^logos-(miner|node)\.ini$') { Write-Host "Could not find the settings file name (got '$ini'). Nothing changed." -ForegroundColor Red; return }
$v0 = "$(@(Get-Content -LiteralPath '.\version.txt' -ErrorAction SilentlyContinue)[0])".Trim()
$had = Test-Path -LiteralPath $ini
$bak = "$ini.before-update-bridge"
if ($had) { Copy-Item -LiteralPath $ini -Destination $bak -Force }
try {
  $lines = @(); if ($had) { $lines = @(Get-Content -LiteralPath $ini) }
  if ($lines -match '^update_url=') { $lines = $lines -replace '^update_url=.*$', "update_url=$url" } else { $lines += "update_url=$url" }
  Set-Content -LiteralPath $ini -Value $lines -Encoding ASCII
  & powershell -NoProfile -ExecutionPolicy Bypass -File .\panel.ps1 --update --yes
} finally {
  if ($had) { Copy-Item -LiteralPath $bak -Destination $ini -Force; Remove-Item -LiteralPath $bak -Force } else { Remove-Item -LiteralPath $ini -Force -ErrorAction SilentlyContinue }
  Write-Host "  Settings file $ini put back unchanged." -ForegroundColor DarkGray
}
$v = @(Get-Content -LiteralPath '.\version.txt' -ErrorAction SilentlyContinue)[0]
$v = "$v".Trim()
if ($v -match '^\d+$' -and $v0 -match '^\d+$' -and [int]$v -gt [int]$v0) {
  Write-Host "  Done: this folder is on build $v. From now on: menu U or the desktop shortcut 'Update Logos Node'." -ForegroundColor Green
  $l = $(if (Test-Path '.\LogosNode.bat') { '.\LogosNode.bat' } elseif (Test-Path '.\LogosMiner.bat') { '.\LogosMiner.bat' } else { $null })
  if ($l) { Start-Process -FilePath $l -WorkingDirectory (Get-Location).Path }
} else { Write-Host "  Still on build $v - see the messages above (up to date, or the update did not finish; nothing is lost, the panel rolls back by itself if needed)." -ForegroundColor Yellow }
