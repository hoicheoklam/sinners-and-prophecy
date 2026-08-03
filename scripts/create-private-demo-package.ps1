param(
    [string]$RepoRoot = "",
    [string]$OutputDir = "",
    [string]$Version = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if ([string]::IsNullOrWhiteSpace($RepoRoot)) {
    $RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
}

if ([string]::IsNullOrWhiteSpace($OutputDir)) {
    $OutputDir = Join-Path $RepoRoot "release-artifacts/private"
}

if ([string]::IsNullOrWhiteSpace($Version)) {
    $Version = Get-Date -Format "yyyyMMdd-HHmm"
}

$demoRoot = Join-Path $RepoRoot "demo"
$requiredEntries = @(
    "GenshinImpactDemo.exe",
    "UnityPlayer.dll",
    "UnityCrashHandler64.exe",
    "GenshinImpactDemo_Data",
    "MonoBleedingEdge"
)

foreach ($entry in $requiredEntries) {
    $path = Join-Path $demoRoot $entry
    if (-not (Test-Path $path)) {
        throw "Missing required demo payload entry: $path"
    }
}

if (-not (Test-Path $OutputDir)) {
    New-Item -ItemType Directory -Path $OutputDir | Out-Null
}

$stageRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("sinners-private-demo-" + $Version)
$zipPath = Join-Path $OutputDir ("sinners-and-prophecy-demo-" + $Version + ".zip")
$hashPath = $zipPath + ".sha256"

if (Test-Path $stageRoot) {
    Remove-Item -Path $stageRoot -Recurse -Force
}

New-Item -ItemType Directory -Path $stageRoot | Out-Null

foreach ($entry in $requiredEntries) {
    Copy-Item -Path (Join-Path $demoRoot $entry) -Destination $stageRoot -Recurse -Force
}

$d3d12Path = Join-Path $demoRoot "D3D12"
if (Test-Path $d3d12Path) {
    Copy-Item -Path $d3d12Path -Destination $stageRoot -Recurse -Force
}

$notice = @(
    "Private distribution package",
    "",
    "This build may contain third-party assets owned by miHoYo and/or paid plugins.",
    "Do not redistribute publicly without explicit rights.",
    ""
) -join [Environment]::NewLine

Set-Content -Path (Join-Path $stageRoot "NOTICE.txt") -Value $notice -Encoding UTF8

if (Test-Path $zipPath) {
    Remove-Item -Path $zipPath -Force
}

Compress-Archive -Path (Join-Path $stageRoot "*") -DestinationPath $zipPath -CompressionLevel Optimal

$sha256 = (Get-FileHash -Path $zipPath -Algorithm SHA256).Hash
Set-Content -Path $hashPath -Value ($sha256 + "  " + [System.IO.Path]::GetFileName($zipPath)) -Encoding ASCII

Remove-Item -Path $stageRoot -Recurse -Force

Write-Host "Created package:" $zipPath
Write-Host "Created checksum:" $hashPath
