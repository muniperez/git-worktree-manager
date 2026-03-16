# WorktreeManager Publishing Guide

This guide explains how to produce an installable `.app` and publish a notarized release for macOS.

## Prerequisites

- macOS machine with Xcode command line tools
- Apple Developer account (required for public distribution)
- Developer ID Application certificate installed in Keychain (for signed releases)
- `xcrun notarytool` available (Xcode 13+)

## 1. Local Installable App Build

Create an installable app bundle for your own Mac:

```bash
scripts/package-app.sh
```

Outputs:
- `dist/WorktreeManager.app`
- `dist/WorktreeManager.zip`

Install locally:

```bash
cp -R dist/WorktreeManager.app /Applications/
```

Notes:
- By default, `scripts/package-app.sh` uses ad-hoc signing (`codesign -`) for local use.
- The script embeds your icon from `Assets/icon.png` and writes `AppIcon.icns` to the app bundle.

## 2. Signed Release Build (Developer ID)

For distribution outside your own machine, build with a Developer ID signature:

```bash
SIGNING_IDENTITY="Developer ID Application: Your Name (TEAMID)" scripts/package-app.sh
```

Optional environment variables:

- `APP_NAME` (default: `WorktreeManager`)
- `BUNDLE_ID` (default: `com.local.worktreemanager`)
- `VERSION` (default: `0.1.0`)
- `MIN_SYSTEM_VERSION` (default: `13.0`)
- `OUTPUT_DIR` (default: `dist`)
- `ICON_SOURCE` (default: `Assets/icon.png`)

Example:

```bash
BUNDLE_ID="com.yourcompany.worktreemanager" VERSION="1.0.0" SIGNING_IDENTITY="Developer ID Application: Your Name (TEAMID)" scripts/package-app.sh
```

## 3. Configure Notarization Credentials (One-Time)

Store credentials in Keychain using an app-specific password:

```bash
xcrun notarytool store-credentials "my-notary-profile" \
  --apple-id "you@example.com" \
  --team-id "TEAMID" \
  --password "app-specific-password"
```

## 4. Notarize and Staple

After building a signed release, notarize the generated zip and staple the app:

```bash
KEYCHAIN_PROFILE="my-notary-profile" scripts/notarize-app.sh
```

This script will:
1. Submit `dist/WorktreeManager.zip` for notarization
2. Wait for notarization result
3. Staple the ticket to `dist/WorktreeManager.app`
4. Validate Gatekeeper acceptance with `spctl`

## 5. Verify Signature and Notarization

Optional manual verification:

```bash
codesign --verify --deep --strict --verbose=2 dist/WorktreeManager.app
spctl -a -t exec -vv dist/WorktreeManager.app
```

## 6. Publish Artifacts

Recommended files to distribute:
- `dist/WorktreeManager.zip` (notarized)
- Optionally a `.dmg` if you create one in a later step

For GitHub Releases, upload the notarized zip and include:
- Version
- Minimum macOS version
- SHA256 checksum

## 7. Common Issues

### "unidentified developer" warning
- Ensure you used `SIGNING_IDENTITY` with Developer ID certificate
- Ensure notarization completed successfully
- Ensure stapling was run on the final app bundle

### Icon not updating in Dock/Finder
- Replace old app in `/Applications`
- Remove old Dock item and re-pin
- Restart Finder if icon cache is stale

### Notarytool authentication failure
- Re-check `apple-id`, `team-id`, and app-specific password
- Confirm `KEYCHAIN_PROFILE` matches stored profile name

### Gatekeeper fails after packaging
- Verify the app was not modified after signing/notarization
- Re-run packaging, then notarization, then validation

## 8. Release Checklist

- [ ] Update `VERSION` environment variable for this release
- [ ] Build signed app with `scripts/package-app.sh`
- [ ] Notarize with `scripts/notarize-app.sh`
- [ ] Run `codesign`/`spctl` verification
- [ ] Smoke test app on a clean user account or another Mac
- [ ] Upload notarized artifact to release channel
