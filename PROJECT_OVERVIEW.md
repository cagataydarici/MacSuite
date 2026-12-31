# MacSuite — Project Overview

**Version:** 0.20.0 · **License:** MIT · **Platform:** macOS 13+ (tested on macOS 15.7.5, Intel iMac20,2) · **Language:** Swift 6.2.4 / SwiftUI / AppKit / Charts · **Dependencies:** none

MacSuite is an open-source, free, offline alternative to CleanMyMac-style utilities. It combines safe cleaning, recoverable Quarantine, Smart Scan with recommendations, duplicate/similar photo detection, storage visualization, app uninstaller, startup manager, system monitoring, maintenance checks, privacy-safe browser cache cleanup and reporting in a polished native macOS app.

## Principles

1. Analyze first; never delete without confirmation. UI cleanup goes to Quarantine by default.
2. No fake metrics — unsupported values are reported honestly (GPU usage, sensors, admin-only maintenance actions).
3. No network, telemetry, accounts or paid APIs.
4. No TCC/SIP/Gatekeeper bypass, no root daemon, no shell injection.
5. All operations are audited locally under `~/Library/Logs/MacSuite` and `~/Library/Application Support/MacSuite`.

## Delivered highlights

- **Command Center:** health score with factors, live metric chips and sparklines, performance charts, per-core bars, Smart Recommendations from real data, Recent Activity, top processes.
- **Smart Scan:** seven real, cancellable stages + Smart Scan Results with expandable categories/files and review-before-clean.
- **Cleanup & Quarantine:** caches/logs/developer caches/Trash with strict whitelist; recoverable archive with restore/purge/purge-all.
- **Duplicates:** multi-folder SHA-256 exact matches + 64-bit dHash similar photos with local thumbnails and a configurable similarity threshold (4/8/10/14 bits), hard-link aware, optional Quarantine.
- **Storage:** staged progress/cancel, Canvas Treemap, large files, per-category inspection.
- **System tools:** Process/Memory/Maintenance tabs, startup manager with load score and BTM settings link, app uninstaller with scope preview, partial privacy center limited to browser caches.
- **Settings:** five themes + accent color, appearance/language (Türkçe / English / Deutsch / Español / 日本語)/view mode, sampling interval, menu-bar-only mode, launch at login, excluded folders, cleanup summary preference, quarantine toggles, diagnostics.
- **Developer tools:** Developer Hub (toolchain, ports, project cache cleanup, crash logs), CLI `doctor`/`ports`, process family grouping + child tree, selected-process detail panel (mini CPU/memory history, listening ports, open files), crash-log Quarantine cleanup, report Developer Environment section and bug-report clipboard summary.
- **Distribution:** ad-hoc `.app`/`.dmg` scripts, optional Developer ID signing and notarization pipeline (`scripts/notarize.sh`), `scripts/qa-smoke.sh`, 78 unit tests.

## Documentation

English docs in root: ARCHITECTURE, FEATURES, SECURITY, TESTING, ROADMAP, TASKS, CHANGELOG, API_COMPATIBILITY, CONTRIBUTING, CODE_OF_CONDUCT. Original detailed Turkish documentation is preserved in [docs/tr/](docs/tr/).
