param([switch]$SelfTest)
$ErrorActionPreference = "Stop"
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "../..")).Path
function Assert-Contract {
    param(
        [bool]$Condition,
        [string]$Message
    )
    if (-not $Condition) {
        throw "Production readiness contract failed: $Message"
    }
}

function Read-RepoFile {
    param([string]$RelativePath)
    $path = Join-Path $repoRoot $RelativePath
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Required production file is missing: $RelativePath"
    }
    return Get-Content -LiteralPath $path -Raw
}
$workflow=Read-RepoFile ".github/workflows/windows-installer.yml"
$desktop=Read-RepoFile "src-tauri/src/lib.rs"
$config=Get-Content -LiteralPath (Join-Path $repoRoot "src-tauri/tauri.release.conf.json") -Raw | ConvertFrom-Json
$readme=Read-RepoFile "README.md"
$releaseGuide=Read-RepoFile "docs/RELEASING.md"
$updateGuide=Read-RepoFile "docs/PRODUCTION-UPDATES.md"
$acceptanceGuide=Read-RepoFile "docs/PRODUCTION-READINESS-ACCEPTANCE.md"
Assert-Contract ($config.bundle.createUpdaterArtifacts -eq $true) "production updater artifacts must be enabled"
Assert-Contract ($config.plugins.updater.requireSignedVersion -eq $true) "signed app-version binding must be required"
Assert-Contract ($config.plugins.updater.windows.installMode -eq "passive") "Windows updates must use passive NSIS mode"
Assert-Contract ($config.plugins.updater.endpoints.Count -eq 1 -and $config.plugins.updater.endpoints[0].StartsWith("https://")) "the updater must use one HTTPS manifest endpoint"
Assert-Contract ($desktop.Contains('option_env!("WEBDYNAMITE_UPDATER_PUBLIC_KEY")')) "the updater public key must be read at compile time"
Assert-Contract ($desktop.Contains("Builder::new().pubkey(public_key).build()")) "the updater plugin must use the embedded public key"
Assert-Contract ($desktop.Contains("Secure updates are unavailable in this engineering build")) "engineering builds must fail closed without the public key"
$desktopBuildMatch=[regex]::Match($workflow,'(?ms)- name: Build desktop executable without bundling(?<block>.*?)(?=\r?\n      - name:|\z)')
Assert-Contract $desktopBuildMatch.Success "the signed desktop build step must exist"
Assert-Contract ($desktopBuildMatch.Groups["block"].Value.Contains("WEBDYNAMITE_UPDATER_PUBLIC_KEY")) "the public key must be injected into desktop compilation"
Assert-Contract ($desktopBuildMatch.Groups["block"].Value.Contains("tauri.release.conf.json")) "the desktop executable must use production updater config"
$manifestMatch=[regex]::Match($workflow,'(?ms)- name: Generate signed update manifest and release checksums(?<block>.*?)(?=\r?\n      - name:|\z)')
Assert-Contract $manifestMatch.Success "signed manifest generation step must exist"
Assert-Contract ($manifestMatch.Groups["block"].Value.Contains('version = $version')) "manifest version must match normalized app SemVer"
Assert-Contract ($manifestMatch.Groups["block"].Value -notmatch '(?m)^\s*version\s*=\s*\$env:GITHUB_REF_NAME\s*
$requiredSteps=@("Require protected updater signing inputs","Require protected signing inputs","Build desktop executable without bundling","Sign desktop and Core Service executables","Build NSIS installer from signed executables with updater artifacts","Locate and sign final NSIS installer","Verify every release executable and publisher pin","Re-sign final Authenticode installer with version-bound Tauri updater signature","Generate signed update manifest and release checksums","Publish verified GitHub Release and updater manifest")
$previousIndex=-1
foreach($step in $requiredSteps){$index=$workflow.IndexOf("- name: $step",[StringComparison]::Ordinal);Assert-Contract ($index -ge 0) "release step '$step' must exist";Assert-Contract ($index -gt $previousIndex) "release step '$step' is out of security order";$previousIndex=$index}
Assert-Contract ($workflow.Contains('"latest.json" --verify-tag')) "the signed manifest must be published"
Assert-Contract ($workflow.Contains('WEBDYNAMITE_TAURI_SIGNING_PRIVATE_KEY_PASSWORD')) "the updater key password must be required"
Assert-Contract ($workflow.Contains('WEBDYNAMITE_SIGNING_PFX_PASSWORD')) "the Authenticode password must be required"
Assert-Contract ($workflow.Contains('WEBDYNAMITE_PUBLISHER_SHA256')) "the publisher pin must be required"
Assert-Contract ($readme.Contains("all six protected secrets")) "README must describe all six production secrets"
Assert-Contract (-not $readme.Contains("The installer is currently unsigned")) "README must not describe the production installer as unsigned"
Assert-Contract ($releaseGuide.Contains("latest.json")) "release guide must document the updater manifest"
Assert-Contract ($updateGuide.Contains("WEBDYNAMITE_UPDATER_PUBLIC_KEY")) "updater guide must document the public key secret"
Assert-Contract ($acceptanceGuide.Contains("signed update")) "acceptance guide must include the signed update round trip"
Write-Host "Production readiness contract passed: updater key injection, version binding, signing order, manifest publication, and operator documentation are consistent."
) "the Git tag must not be used directly as the app version"
$requiredSteps=@("Require protected updater signing inputs","Require protected signing inputs","Build desktop executable without bundling","Sign desktop and Core Service executables","Build NSIS installer from signed executables with updater artifacts","Locate and sign final NSIS installer","Verify every release executable and publisher pin","Re-sign final Authenticode installer with version-bound Tauri updater signature","Generate signed update manifest and release checksums","Publish verified GitHub Release and updater manifest")
$previousIndex=-1
foreach($step in $requiredSteps){$index=$workflow.IndexOf("- name: $step",[StringComparison]::Ordinal);Assert-Contract ($index -ge 0) "release step '$step' must exist";Assert-Contract ($index -gt $previousIndex) "release step '$step' is out of security order";$previousIndex=$index}
Assert-Contract ($workflow.Contains('"latest.json" --verify-tag')) "the signed manifest must be published"
Assert-Contract ($workflow.Contains('WEBDYNAMITE_TAURI_SIGNING_PRIVATE_KEY_PASSWORD')) "the updater key password must be required"
Assert-Contract ($workflow.Contains('WEBDYNAMITE_SIGNING_PFX_PASSWORD')) "the Authenticode password must be required"
Assert-Contract ($workflow.Contains('WEBDYNAMITE_PUBLISHER_SHA256')) "the publisher pin must be required"
Assert-Contract ($readme.Contains("all six protected secrets")) "README must describe all six production secrets"
Assert-Contract (-not $readme.Contains("The installer is currently unsigned")) "README must not describe the production installer as unsigned"
Assert-Contract ($releaseGuide.Contains("latest.json")) "release guide must document the updater manifest"
Assert-Contract ($updateGuide.Contains("WEBDYNAMITE_UPDATER_PUBLIC_KEY")) "updater guide must document the public key secret"
Assert-Contract ($acceptanceGuide.Contains("signed update")) "acceptance guide must include the signed update round trip"
Write-Host "Production readiness contract passed: updater key injection, version binding, signing order, manifest publication, and operator documentation are consistent."
