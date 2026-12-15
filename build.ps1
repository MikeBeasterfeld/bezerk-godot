<#
.SYNOPSIS
    Builds a standalone Windows executable of Bezerk.

.DESCRIPTION
    Runs the headless sim (stops on a failure), then exports the "Windows Desktop" preset (one .exe,
    game data embedded) to build\windows\Bezerk.<yyyyMMddHHmmss>.exe. Old builds are kept.

.EXAMPLE
    .\build.ps1              # release build
    .\build.ps1 -SkipTests   # skip the sim (a few seconds)
#>
param([switch]$SkipTests)

$ErrorActionPreference = "Stop"
$ProjectDir = $PSScriptRoot
$Godot = Join-Path $ProjectDir "Godot_v4.7.2-stable_win64_console.exe"
if (-not (Test-Path $Godot)) { throw "Godot console exe not found: $Godot" }
$templates = Join-Path $env:APPDATA "Godot\export_templates\4.7.2.stable\windows_release_x86_64.exe"
if (-not (Test-Path $templates)) { throw "Export templates for 4.7.2 aren't installed ($templates)." }

Push-Location $ProjectDir
try {
    & $Godot --headless --path . --import | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "The import failed (exit $LASTEXITCODE)" }
    if (-not $SkipTests) {
        $out = & $Godot --headless --path . -s tests/sim.gd 2>&1 | Out-String
        if ($LASTEXITCODE -ne 0 -or $out -notmatch "SIM DONE, 0 failures") {
            $out -split "`n" | Where-Object { $_ -match "FAIL|ERROR" } | ForEach-Object { Write-Host $_ }
            throw "The sim failed; not building."
        }
        Write-Host "Sim: 0 failures"
    }
    $outDir = Join-Path $ProjectDir "build\windows"
    New-Item -ItemType Directory -Force $outDir | Out-Null
    # a new name each time (to the second, and a count if that's taken): a failed export never replaces a good build
    $stamp = Get-Date -Format "yyyyMMddHHmmss"
    $exe = Join-Path $outDir ("Bezerk.{0}.exe" -f $stamp)
    for ($n = 2; Test-Path $exe; $n++) { $exe = Join-Path $outDir ("Bezerk.{0}-{1}.exe" -f $stamp, $n) }
    & $Godot --headless --path . --export-release "Windows Desktop" $exe
    if ($LASTEXITCODE -ne 0) { throw "Export failed (exit $LASTEXITCODE)" }
    if (-not (Test-Path $exe) -or (Get-Item $exe).Length -eq 0) { throw "Export failed: no exe" }
    Write-Host "Built $exe"
} finally {
    Pop-Location
}
