# Worktree Manager for macOS

A native AppKit app to view and manage Git worktrees for a selected directory.

## Features (v1)
- Pick a directory and resolve to nearest parent Git repository
- Persist and switch between active repositories
- List all worktrees for the active repository
- Create new worktree (existing or new branch)
- Delete worktree with strict confirmation and force delete safeguards
- Copy repository and worktree paths
- Manual and auto-refresh
- All destructive actions require explicit confirmation

## Requirements
- macOS 13 Ventura or later
- Xcode 15+ or Swift toolchain 5.10+
- Git must be installed and available in PATH

## Running

```
swift run
```

Or open in Xcode and run the `WorktreeManager` scheme.

## Packaging & Publishing

See **[PUBLISHING.md](PUBLISHING.md)** for the full guide covering local installation, signed releases, notarization, and release checklists.

## Build An Installable .app (Local)

This repo includes a packaging script that creates a real macOS app bundle and zip archive.

1. Build and package:

```bash
scripts/package-app.sh
```

2. Install locally:

```bash
cp -R dist/WorktreeManager.app /Applications/
```

The script outputs:
- `dist/WorktreeManager.app`
- `dist/WorktreeManager.zip`

By default it uses ad-hoc signing, which is enough for local use on your own Mac.

## Signed Release Build

To sign with your Developer ID certificate:

```bash
SIGNING_IDENTITY="Developer ID Application: Your Name (TEAMID)" scripts/package-app.sh
```

Optional environment variables:
- `BUNDLE_ID` (default: `com.local.worktreemanager`)
- `VERSION` (default: `0.1.0`)
- `MIN_SYSTEM_VERSION` (default: `13.0`)
- `OUTPUT_DIR` (default: `dist`)

## Notarize For Distribution

1. Configure notarytool keychain profile once:

```bash
xcrun notarytool store-credentials "my-notary-profile" \
	--apple-id "you@example.com" \
	--team-id "TEAMID" \
	--password "app-specific-password"
```

2. Submit and staple:

```bash
KEYCHAIN_PROFILE="my-notary-profile" scripts/notarize-app.sh
```

This staples the ticket and validates with Gatekeeper (`spctl`).

## Architecture
- Pure AppKit UI (no SwiftUI)
- Domain services for repository discovery, worktree management, and persistence
- Safe process execution (no shell interpolation)

## Roadmap
- Accessibility polish
- Error details expansion
- More advanced branch operations (future)
