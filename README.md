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

## Architecture
- Pure AppKit UI (no SwiftUI)
- Domain services for repository discovery, worktree management, and persistence
- Safe process execution (no shell interpolation)

## Roadmap
- Accessibility polish
- Error details expansion
- More advanced branch operations (future)
