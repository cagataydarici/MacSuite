# MacSuite — macOS Ultimate System Suite

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Platform: macOS 13+](https://img.shields.io/badge/Platform-macOS%2013%2B-black.svg)](#)
[![Swift 5.9+](https://img.shields.io/badge/Swift-5.9%2B-orange.svg)](Package.swift)
[![CI](https://github.com/cagataydarici/MacSuite/actions/workflows/ci.yml/badge.svg)](https://github.com/cagataydarici/MacSuite/actions/workflows/ci.yml)
[![Zero Dependencies](https://img.shields.io/badge/dependencies-none-brightgreen.svg)](Package.swift)

MacSuite is a free, open-source, local-first system cleaning, monitoring and maintenance suite for macOS — a native alternative to tools like CleanMyMac, built with Swift, SwiftUI, Charts and AppKit with **zero third-party dependencies**, **no telemetry** and **no network access**.

Current version: **0.20.0 (build 36)** · macOS 13+ (tested on macOS 15.7.5, Intel iMac20,2; Apple Silicon builds are supported by the codebase but not yet tested on hardware).

## Features

| Area | Highlights |
|---|---|
| **Overview (Command Center)** | Health ring with score and factors, live CPU/memory/disk/network chips with sparklines, Smart Recommendations from real scan data, Recent Activity (cleanup + audit log), performance charts, top processes |
| **Smart Scan** | Staged, cancellable real scan (Caches → Logs → Developer caches → Trash → Large files ≥500 MB), live progress, no artificial delays; dedicated **Smart Scan Results** screen with category selection, expandable file lists, selection summary and a review-before-clean flow |
| **Cleanup** | Caches, Logs, Developer caches (Xcode DerivedData, npm, Gradle, Maven, pub, Cargo, Bun), Trash; explicit confirmation, **Quarantine by default in the UI** (recoverable archive), CLI defaults to Trash |
| **Quarantine** | Recoverable removal archive under `~/Library/Application Support/MacSuite/Quarantine/`; restore, permanently delete, purge all with confirmation; symlink rejection, collision-safe restore, audit log |
| **Duplicates** | Multi-folder scan, exact copies (SHA-256) and similar photos (64-bit dHash), **local image thumbnails** in result rows, **configurable similarity threshold** (Strict 4 / Balanced 8 / Default 10 / Loose 14 bits), hard-link awareness, cancelable progress, optional Quarantine destination |
| **Storage Analyzer** | 19 categories, cancellable scan with progress, Canvas Treemap, large files (≥500 MB), per-category file/folder inspection with Finder reveal and honest permission states |
| **System Monitor** | Processes (search/sort, List / command-family Groups / parent–child Tree views with collapse, click-to-inspect panel (CPU/memory mini history, listening ports, open files via read-only lsof), protected critical/root processes, confirmed SIGTERM/SIGKILL), Memory panel (pressure, swap, live chart, top memory processes — no fake RAM cleaning), Maintenance checks (read-only Spotlight & local APFS snapshots; admin-required tasks are honestly marked manual) |
| **Startup** | User LaunchAgents (enable/disable reversibly via `launchctl` + `DisabledLaunchAgents`), `/Library` agents/daemons, Apple items, Login/Background items (`sfltool dumpbtm`), code-signature analysis, load score, app icons |
| **Apps / Uninstaller** | Installed apps with real sizes, sort/search/filter, detail sheet with leftover scope preview, confirmed removal to Trash or Quarantine, system/Apple app protection |
| **Privacy (limited)** | Only known browser cache folders under `~/Library/Caches`; cookies, history, passwords, session tokens and profile data are never read or deleted; optional Quarantine move with confirmation |
| **Hardware & Security** | CPU/GPU/RAM/disk (SMART)/battery/displays; read-only FileVault, Firewall, Gatekeeper, SIP audit |
| **History, Reports & Menu Bar** | Cleanup history + 7-day system snapshot archive with Charts; JSON/CSV/HTML export (escaped, formula-injection safe) including Developer Environment (toolchain, caches, ports, quarantine summary); Markdown bug-report copy to clipboard; live menu bar metrics/panel; launch at login (`SMAppService`), menu-bar-only mode |
| **Design** | Liquid Glass interface, 5 color profiles (Noir & Champagne, Pure Graphite, Midnight Sapphire, Rose Titanium, Emerald Slate) + custom accent color, light/dark/system appearance, reduce-motion support, 17-section sidebar |
| **Developer Hub** | Toolchain versions, listening TCP ports with protected-process guard, git-aware project cache cleanup (dry-run list, per-item selection, validated Quarantine move), recent crash reports with open/reveal and confirmed Quarantine cleanup of old user reports |
| **Settings** | Appearance, language (**Türkçe · English · Deutsch · Español · 日本語** — all view-level UI strings, alerts and operation messages are multilingual via `L`/`LF` and the German, Spanish and Japanese catalogs; scanner-generated technical labels and reports remain Turkish for now), sampling interval (1/2/5 s, default 5 s), excluded folders, cleanup summary preference, quarantine toggles, diagnostics and data folder shortcuts |

## Safety & privacy principles

- **No silent deletion.** Every destructive action requires explicit confirmation; the UI moves cleaned items to Quarantine (recoverable) by default.
- **Strict cleanup whitelist:** `~/Library/Caches`, `~/Library/Logs`, `~/.Trash` and seven developer cache roots — only direct children, with symlink and root-path rejection. `node_modules`, project folders and `.env` files are never scanned.
- **No security bypass:** no TCC/SIP/Gatekeeper bypass, no root daemon, no shell execution with user input; external commands use fixed paths and argument arrays with timeouts.
- **Privacy:** the Privacy page is intentionally limited to browser caches; credentials, cookies, history and tokens are out of scope.
- **Honest data:** no fake metrics. GPU usage, temperatures/fans and unavailable sensors are reported as unsupported.

## Build & run

Requirements: macOS 13+, Xcode 15+ / Swift 5.9+ (tested with Swift 6.2.4, Xcode 26.3).

```bash
swift build                 # debug build
swift test                  # 78 unit tests
./scripts/qa-smoke.sh       # tests + CLI smoke + launch smoke across key sections
./scripts/make-app.sh       # dist/MacSuite.app (ad-hoc signed)
./scripts/make-dmg.sh       # dist/MacSuite-<version>.dmg
./scripts/notarize.sh       # requires Developer ID + notarytool profile
```

CLI:

```bash
swift run temizmac scan
swift run temizmac clean --category cache --min-size 100 --dry-run
swift run temizmac clean --category developer --quarantine --yes
swift run temizmac clean --category trash --permanent --yes
swift run temizmac doctor --json
swift run temizmac ports --json
swift run temizmac history --limit 10
```

Options: `--category cache|log|developer|trash`, `--min-size <MB>`, `--older-than <days>`, `--match <text>`, `--dry-run`, `--yes`, `--permanent`, `--quarantine`, `--json`, `--limit <n>`.

## Architecture (short)

```text
Sources/
  MacSuiteCore/   Monitoring, process/startup/storage/duplicate/security/hardware engines,
                  cleanup scanner + safety policy + cleaner, quarantine, recommendations,
                  smart scan coordinator, maintenance checks, reports, history, metrics
  MacSuiteApp/    SwiftUI app: AppModel, Liquid Glass design system, feature views, menu bar
  temizmac/       CLI (scan / clean / history)
Tests/            78 unit tests
scripts/           app/DMG packaging, notarization, QA smoke, icon generator
Support/          Info.plist, app icon, entitlements
docs/tr/          Detailed original Turkish documentation archive
```

## Documentation

English: [ARCHITECTURE.md](ARCHITECTURE.md) · [FEATURES.md](FEATURES.md) · [SECURITY.md](SECURITY.md) · [TESTING.md](TESTING.md) · [ROADMAP.md](ROADMAP.md) · [TASKS.md](TASKS.md) · [CHANGELOG.md](CHANGELOG.md) · [PROJECT_OVERVIEW.md](PROJECT_OVERVIEW.md) · [API_COMPATIBILITY.md](API_COMPATIBILITY.md) · [CONTRIBUTING.md](CONTRIBUTING.md) · [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)

Turkish archive (detailed historical docs): [docs/tr/](docs/tr/)

## Contributing

Contributions are welcome! Please read [CONTRIBUTING.md](CONTRIBUTING.md), [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) and [SECURITY.md](SECURITY.md). Use the GitHub issue templates for bugs/feature requests. All commits and documentation should be written in **English**.

## License

Released under the **MIT License** — see [LICENSE](LICENSE). Commercial use, modification and redistribution are permitted; please keep the copyright and license notice.
