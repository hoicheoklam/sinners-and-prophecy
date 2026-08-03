param(
    [string]$Tag = "",
    [string]$Title = "",
    [string]$Repo = "",
    [switch]$Publish,
    [switch]$Latest,
    [string]$NotesFile = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path

if ([string]::IsNullOrWhiteSpace($Tag)) {
    $Tag = "demo-" + (Get-Date -Format "yyyyMMdd-HHmm")
}

if ([string]::IsNullOrWhiteSpace($Title)) {
    $Title = "Demo Build " + $Tag
}

if ([string]::IsNullOrWhiteSpace($Repo)) {
    $originUrl = (git -C $repoRoot remote get-url origin).Trim()
    if ($originUrl -match "github.com[:/](.+/.+?)(\.git)?$") {
        $Repo = $Matches[1]
    }
    else {
        throw "Cannot infer GitHub repo from origin URL. Pass -Repo owner/name."
    }
}

& (Join-Path $repoRoot "scripts/create-private-demo-package.ps1") -RepoRoot $repoRoot -OutputDir (Join-Path $repoRoot "release-artifacts/private") -Version $Tag

$zipPath = Join-Path $repoRoot ("release-artifacts/private/sinners-and-prophecy-demo-" + $Tag + ".zip")
$hashPath = $zipPath + ".sha256"

if (-not (Test-Path $zipPath)) {
    throw "Release zip not found: $zipPath"
}
if (-not (Test-Path $hashPath)) {
    throw "Checksum file not found: $hashPath"
}

Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
try {
    $names = @($zip.Entries | ForEach-Object { $_.FullName })
    if (-not ($names -contains "GenshinImpactDemo.exe")) {
        throw "Package validation failed: GenshinImpactDemo.exe is not at zip root."
    }
    if (-not ($names -contains "UnityPlayer.dll")) {
        throw "Package validation failed: UnityPlayer.dll is not at zip root."
    }
}
finally {
    $zip.Dispose()
}

$isDraft = $true
if ($Publish) {
    $isDraft = $false
}

$args = @("release", "create", $Tag, $zipPath, $hashPath, "--repo", $Repo, "--title", $Title, "--verify-tag")
if ($isDraft) {
    $args += "--draft"
}
if ($Latest) {
    $args += "--latest"
}
if (-not [string]::IsNullOrWhiteSpace($NotesFile)) {
    if (-not (Test-Path $NotesFile)) {
        throw "Notes file not found: $NotesFile"
    }
    $args += @("--notes-file", $NotesFile)
}
else {
    $args += @("--notes", "Download the ZIP asset below. Keep `GenshinImpactDemo.exe` and `UnityPlayer.dll` in the same folder when extracting and running.")
}

git -C $repoRoot tag $Tag
git -C $repoRoot push origin $Tag

gh @args

Write-Host "Release created for tag:" $Tag
Write-Host "Repository:" $Repo
Write-Host "Asset zip:" $zipPath
