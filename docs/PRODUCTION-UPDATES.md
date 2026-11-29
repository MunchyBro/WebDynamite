# Production update system

WebDynamite uses the official Tauri v2 updater protocol for Windows NSIS releases. The updater's Ed25519 signature is separate from the Authenticode certificate used to establish the Windows publisher identity.

## Key setup (one-time, release owner)

Generate a dedicated Tauri updater keypair on a trusted workstation. Keep the private key and its password in a secure password manager and never commit either file:

```powershell
npm run tauri -- signer generate -- --write-keys "$HOME/.tauri/webdynamite-updater.key"
```

The command creates the private key and a matching `.key.pub` public key. Configure these GitHub Actions secrets in the `production-release` environment:

- `WEBDYNAMITE_TAURI_SIGNING_PRIVATE_KEY`: complete private-key file contents.
- `WEBDYNAMITE_TAURI_SIGNING_PRIVATE_KEY_PASSWORD`: the private key password (set one during generation).
- `WEBDYNAMITE_UPDATER_PUBLIC_KEY`: complete public-key file contents.

The public key is embedded into the signed desktop executable at compile time. The private key is used only by the protected release workflow. Existing Authenticode secrets remain independently required.

**Do not generate a replacement key after users have installed a release** unless a planned key-rotation migration is in place. Existing clients trust the public key embedded in their installed executable.

## Release flow

1. Push a semantic version tag reachable from `main` (for example `v1.2.3`).
2. The protected workflow requires both signing systems' credentials and validates the Authenticode publisher certificate.
3. It compiles the desktop executable with the updater public key, Authenticode-signs the desktop and Core Service executables, then builds the NSIS installer with Tauri updater artifacts enabled.
4. It Authenticode-signs the final installer and then re-generates the Tauri updater signature over those final bytes. This order matters: Authenticode signing changes the installer bytes.
5. It publishes the installer, its Tauri `.sig`, SHA-256 checksum, and `latest.json` manifest to the GitHub Release.

The updater requires the version embedded in the Tauri signature's trusted comment to match the manifest's announced version. The release workflow signs the final installer with the exact semantic version from the tag, and the client enables Tauri's `requireSignedVersion` check. This prevents a modified manifest from pairing a valid signed installer with a different version number.

The stable manifest URL is `https://github.com/MunchyBro/WebDynamite/releases/latest/download/latest.json`. The manifest contains only the Windows x86-64 artifact. Tauri validates the signed artifact before the installer is launched; the manifest URL is HTTPS.

## Runtime behavior and safety

- Engineering builds without the protected public key cannot initialize the updater and report that secure updates are unavailable.
- Update checks use a 30-second request timeout.
- The app displays the available version and download progress. Installation is user-initiated.
- Tauri verifies the updater signature before executing the update installer. A failed check or download leaves the currently installed version untouched.
- The NSIS installer retains the existing per-machine upgrade path and ProgramData preservation behavior. The installer lifecycle workflow continues to test clean install, repair/upgrade, and data-preserving uninstall.
- Windows installer execution closes the running desktop app as required by the updater platform integration.
- SHA-256 checksums are published for independent diagnostics; they do not replace the cryptographic updater signature.

## Validation boundaries

CI can validate engineering builds and the updater's compile-time wiring without production secrets. A real production update test requires the protected updater keypair, a signed tagged release, and a clean Windows VM with an earlier signed version installed. Do not treat an unsigned CI installer as a valid update source.
