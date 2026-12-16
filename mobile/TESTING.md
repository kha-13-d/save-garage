# Physical iOS beta
This unofficial prototype is not a working save editor yet. It supports local backup import/export and unauthenticated console discovery only.

## Signing
Use an Apple Developer team and an App Store Connect app record with a unique bundle identifier. Generate the Xcode project using xcodegen. Override CODE_SIGNING_ALLOWED=YES, configure DEVELOPMENT_TEAM and the appropriate distribution signing profile, then archive for generic/platform=iOS and export using the team's App Store Connect distribution settings. Upload through an authorized macOS CI runner. Never commit signing keys, certificates, passwords or provisioning secrets. No upload is authorized by this document.

## Device acceptance
1. Install via TestFlight after processing and tester invitation.
2. Import a disposable file from Files, export it, and compare SHA-256 externally.
3. Relaunch and confirm the backup remains available.
4. On the same private Wi-Fi as the PS5, allow local network access and enter its local IPv4 address.
5. Confirm discovery or a clear timeout; cancel and repeat.
6. Deny local network permission and confirm the app remains usable.
7. Do not attempt save transfer: the embedded Python runtime and transfer UI are not integrated.

Simulator success is not physical device validation.
