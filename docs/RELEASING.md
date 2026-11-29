# Windows releases

WebDynamite builds a Windows NSIS installer through the **Windows Installer** GitHub Actions workflow. The workflow has two deliberately separate paths.

## Engineering installer

Pull requests and manual workflow dispatches build an unsigned engineering installer and upload it as a temporary Actions artifact. It is intended for development and lifecycle CI only. It does not register or activate the privileged Windows Core Service and must not be distributed as a production release.

## Signed production release

A semantic version tag (vMAJOR.MINOR.PATCH, optionally with a prerelease suffix) that points to a commit reachable from main starts the protected production-release job.

Before tagging a release, configure all six secrets in the GitHub production-release environment:

**Windows Authenticode signing**
- WEBDYNAMITE_SIGNING_PFX_BASE64
- WEBDYNAMITE_SIGNING_PFX_PASSWORD
- WEBDYNAMITE_PUBLISHER_SHA256

**Tauri updater signing**
- WEBDYNAMITE_TAURI_SIGNING_PRIVATE_KEY
- WEBDYNAMITE_TAURI_SIGNING_PRIVATE_KEY_PASSWORD
- WEBDYNAMITE_UPDATER_PUBLIC_KEY

The Authenticode certificate must be a valid code-signing certificate with a trusted chain and timestamping support. The SHA-256 pin must identify the exact publisher certificate. The Tauri updater keypair is separate: the public key is embedded into the desktop executable at compile time, and the private key signs the final installer bytes. Never commit private keys, PFX files, or passwords.

The production workflow fails closed when a required secret is missing or invalid. It validates the tag and its ancestry, compiles the desktop application with the updater public key, signs the desktop and Core Service executables, builds the NSIS updater artifact, signs the final installer with Authenticode, verifies the publisher identity, then creates a version-bound Tauri updater signature over those final installer bytes. It publishes the installer, .sig, SHA256SUMS.txt, and latest.json together.

The Tauri manifest version is the normalized application SemVer (without the Git tag's leading v); the download URL still uses the exact Git tag. The signed version is checked by clients with requireSignedVersion.

See [Windows code signing](WINDOWS-CODE-SIGNING.md) and [Production updates](PRODUCTION-UPDATES.md) for key setup and release details.

## Required acceptance before production claims

A green CI run proves the engineering build, Windows installer lifecycle, and static release-contract checks. It does not prove that protected production secrets are configured or that a signed update succeeds on a real machine.

Before calling the release process production-ready, complete the [Production readiness acceptance](PRODUCTION-READINESS-ACCEPTANCE.md) checklist on a clean Windows VM with a previously installed signed version. Keep the release environment protected with required reviewers where available. Do not distribute engineering artifacts as production installers.
