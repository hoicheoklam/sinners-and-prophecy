# Private Demo Release Workflow

Use this workflow when the repository is public but the runnable demo includes assets you cannot redistribute publicly.

## What This Does

1. Creates a local ZIP package from the demo payload in `demo/`.
2. Writes a SHA256 checksum file next to the ZIP.
3. Stores outputs under `release-artifacts/private/` (already ignored by Git).

## Create A Package

From repository root, run:

```powershell
./scripts/create-private-demo-package.ps1
```

Optional parameters:

```powershell
./scripts/create-private-demo-package.ps1 -Version "v0.1.0"
./scripts/create-private-demo-package.ps1 -OutputDir "D:/private-builds"
```

## Share Privately

1. Upload the generated ZIP and `.sha256` file to a private channel (private cloud drive, private file server, or password-protected transfer service).
2. Do not upload this ZIP to a public GitHub Release while it contains third-party assets you do not own.
3. Share checksum with testers so they can verify file integrity.

## Publish To GitHub Releases

If you still want a downloadable file on the GitHub Release page, you can publish the generated ZIP as a release asset.

Create a draft release (recommended first):

```powershell
./scripts/publish-github-release.ps1
```

Publish immediately (non-draft):

```powershell
./scripts/publish-github-release.ps1 -Publish
```

Custom tag/title/repo example:

```powershell
./scripts/publish-github-release.ps1 -Tag "v0.1.0-demo" -Title "Demo v0.1.0" -Repo "mikotokuroko/sinners-and-prophecy"
```

The script validates that `GenshinImpactDemo.exe` and `UnityPlayer.dll` are both at the root of the ZIP so users can extract and run correctly.

## Preconditions

The script expects these local entries in `demo/`:

1. `GenshinImpactDemo.exe`
2. `UnityPlayer.dll`
3. `UnityCrashHandler64.exe`
4. `GenshinImpactDemo_Data/`
5. `MonoBleedingEdge/`

If any entry is missing, the script will stop with an error.
