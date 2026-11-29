# Production Readiness Acceptance

This checklist is the operator gate for the first real signed WebDynamite release and every material change to the installer or updater pipeline.

## 1. Protected release configuration

- [ ] Configure the GitHub production-release environment.
- [ ] Require an authorized reviewer for production deployments where repository settings allow it.
- [ ] Configure all three Authenticode secrets:
  - WEBDYNAMITE_SIGNING_PFX_BASE64
  - WEBDYNAMITE_SIGNING_PFX_PASSWORD
  - WEBDYNAMITE_PUBLISHER_SHA256
- [ ] Generate the dedicated Tauri updater keypair on a trusted workstation and store the private key and password outside the repository.
- [ ] Configure all three updater secrets:
  - WEBDYNAMITE_TAURI_SIGNING_PRIVATE_KEY
  - WEBDYNAMITE_TAURI_SIGNING_PRIVATE_KEY_PASSWORD
  - WEBDYNAMITE_UPDATER_PUBLIC_KEY
- [ ] Confirm the embedded public key matches the private signing key. Never rotate the updater key without a planned client key-rotation migration.

## 2. CI and release artifact checks

- [ ] Windows CI passes on the exact release commit.
- [ ] Windows Installer lifecycle acceptance passes: clean install, in-place repair/upgrade, silent uninstall, Core Service cleanup, and ProgramData preservation.
- [ ] The production release job validates the semantic version tag and confirms its commit is reachable from main.
- [ ] The desktop executable is compiled with WEBDYNAMITE_UPDATER_PUBLIC_KEY present in that build step.
- [ ] Authenticode verification succeeds for the desktop executable, Core Service executable, and final NSIS installer, all against the configured publisher pin.
- [ ] The final installer has a Tauri .sig generated after Authenticode signing, with the exact normalized app version embedded in the signature.
- [ ] The GitHub Release contains the installer, matching .sig, SHA256SUMS.txt, and latest.json.
- [ ] The manifest version matches the app version; its Windows x64 URL points to the installer attached to that same tag; its signature field contains the .sig file contents, not a URL.

## 3. Clean Windows VM update round trip

Use a disposable Windows 10/11 x64 VM. Take a VM snapshot before testing.

- [ ] Install a previous signed WebDynamite version using the production per-machine installer.
- [ ] Create representative user data: at least one website, a domain, a managed database, and a verified backup.
- [ ] Confirm the Core Service is registered, starts automatically, and its publisher signature is trusted.
- [ ] Open Settings → Software updates and check that the newer signed release is discovered.
- [ ] Confirm the displayed version and release notes are correct.
- [ ] Start installation and observe download progress.
- [ ] Confirm the updater launches the signed NSIS installer and completes the in-place upgrade.
- [ ] Confirm WebDynamite starts at the new version, the Core Service is healthy, and the existing website/database records and ProgramData data remain intact.
- [ ] Confirm the updater reports no further update immediately after successful installation.

## 4. Negative and recovery checks

- [ ] On a disposable VM snapshot, test an update payload whose bytes have been modified without a matching Tauri signature. The updater must reject it before installer execution and the old installed version must remain usable.
- [ ] Confirm a missing or invalid production signing secret causes the release job to fail before publication.
- [ ] Confirm an unsigned engineering artifact cannot activate the privileged Windows Core Service or accept unsigned updates.
- [ ] Verify backup restoration using a separate verified backup before treating the machine as recoverable.
- [ ] Record the tested Windows edition/build, old and new app versions, release URL, workflow run, test date, and any failures in the release record.

## 5. Acceptance boundary

Do not mark the product or release pipeline production-ready solely because GitHub CI is green. CI exercises engineering builds and the installer lifecycle; the signed production update round trip above requires real protected secrets and a Windows VM. Automatic rollback of an interrupted or failed update is not claimed by this checklist: preserve a verified backup and use the documented recovery procedure.

The release owner should retain the acceptance record with the corresponding GitHub Release and workflow run.
