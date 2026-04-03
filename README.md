# git-treeline-menulet

macOS menu bar app for [git-treeline](https://github.com/git-treeline/git-treeline). Shows active worktree allocations, port status, and quick actions — without leaving the menu bar.

## Install

Download the latest DMG from [Releases](https://github.com/git-treeline/git-treeline-menulet/releases), open it, and drag the app to Applications.

Or build from source:

```sh
make install   # builds universal binary, installs to ~/Applications
```

On first launch, macOS may block the unsigned app. Right-click the app → Open, or run:

```sh
xattr -d com.apple.quarantine ~/Applications/GitTreelineMenulet.app
```

## Requirements

- macOS 14 (Sonoma) or later
- [git-treeline](https://github.com/git-treeline/git-treeline) CLI (`brew install git-treeline/tap/git-treeline`)

## What it shows

- Active allocations grouped by project, with branch names
- Live port status: green = server listening, amber = allocated but idle
- Quick actions on hover: open in Cursor, open in browser, copy port
- Stale allocation detection with one-click prune

## How it works

- Reads `~/Library/Application Support/git-treeline/registry.json` directly
- Watches the registry file for changes + 2s polling fallback
- Probes port liveness every 5s via TCP connect (same as `gtl status --check`)
- Syncs branch data every 30s via `gtl status --json --check`
- Shells out to `gtl` for mutations (release, refresh, prune)

## Actions

| Action | Shortcut | What it does |
|--------|----------|-------------|
| Open in Cursor | Hover icon | `open -a Cursor <worktree>` |
| Open in Browser | Hover icon | `http://localhost:<port>` |
| Copy Port | Hover icon | Copies port(s) to clipboard |
| Open in Terminal | `...` menu | `open -a Terminal <worktree>` |
| Reveal in Finder | `...` menu | Opens worktree directory |
| Refresh Env | `...` menu | `gtl refresh <worktree>` |
| Release | `...` menu | `gtl release --force <worktree>` |
| Release All | Project `...` | `gtl release --project <name> --force` |
| Prune Stale | Footer / Stale section | `gtl prune --stale --force` |

## Development

```sh
make run       # build + launch
make build     # universal binary (arm64 + x86_64)
make bundle    # create .app bundle
make dmg       # create distributable DMG
make clean     # remove build artifacts
```

## License

MIT
