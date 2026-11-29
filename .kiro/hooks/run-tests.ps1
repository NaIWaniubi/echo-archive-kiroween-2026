param(
    [string]$GodotBin = $env:GODOT_BIN
)

$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($GodotBin)) {
    $command = Get-Command godot -ErrorAction SilentlyContinue
    if ($command) {
        $GodotBin = $command.Source
    }
}

if ([string]::IsNullOrWhiteSpace($GodotBin)) {
    Write-Error "GODOT_BIN is not set and 'godot' was not found on PATH."
    exit 2
}

if (-not (Test-Path $GodotBin)) {
    Write-Error "Godot executable not found: $GodotBin"
    exit 2
}

$projectRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
Write-Host "[kiro:verify] Running Echo Archive headless checks with $GodotBin"
& $GodotBin --headless --path $projectRoot --script res://test/run_tests.gd
exit $LASTEXITCODE
