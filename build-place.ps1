$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

$rojo = Get-Command rojo -ErrorAction SilentlyContinue
if (-not $rojo) {
    throw "Rojo is not available. Install Rojo and ensure 'rojo' is on PATH."
}

& $rojo.Source build default.project.json --output StarfallCommand.rbxlx
if ($LASTEXITCODE -ne 0) {
    throw "Rojo build failed."
}

$place = Join-Path $root "StarfallCommand.rbxlx"
if (-not (Test-Path $place)) {
    throw "Build completed but StarfallCommand.rbxlx was not created."
}

Write-Host "Built $place"
