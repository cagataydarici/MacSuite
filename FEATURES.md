# MacSuite — Feature Matrix (v0.20.0)

Legend: ✅ real & tested · 🟡 partial/foundation · ⬜ planned

## Overview / Command Center
- Live health score with transparent factors, recoverable space, disk/memory/network chips with sparklines, performance charts (1m/5m/1h/24h/7d), per-core bars, top memory/CPU processes — ✅
- Smart Recommendations derived from real scan data (caches, logs, developer caches, Trash, large files, duplicates, Quarantine) — ✅
- Recent Activity merged from cleanup history and audit records — ✅

## Smart Scan
- Staged, cancellable real scan (Prepare → Caches → Logs → Developer caches → Trash → Large files ≥500 MB → Finalize) with live item/byte counts and duration — ✅
- Smart Scan Results screen: summary tiles, expandable category cards with per-category/per-item selection, read-only large files list with Finder/Storage links, selection summary, review-before-clean — ✅

## Cleanup & Quarantine
- Caches / Logs / Developer caches / Trash scanning with whitelist and symlink protection — ✅
- UI moves non-Trash items to recoverable Quarantine; Trash deletion requires explicit confirmation — ✅
- Quarantine: restore, permanent delete, purge all (confirmed), collision-safe restore, metadata, audit log — ✅
- CLI: `--quarantine`, `--permanent`, `--dry-run`, filters, JSON output — ✅

## Storage
- 19 categories, cancellable scan with staged progress, Canvas Treemap with hover/legend, large files ≥500 MB — ✅
- Per-category direct child inspection (files/folders, real sizes, Finder reveal, honest access errors) — ✅
- Folder tree / age filters / external disks — ⬜

## Duplicates
- Multi-root scan, exact copies via SHA-256, similar photos via 64-bit dHash (≤10 bits, ≥64 KB) — ✅
- Hard-link awareness, symlink/package rejection, cancel/progress, recommended-keep oldest — ✅
- Optional Quarantine move; default Trash — ✅
- Local image thumbnails in file rows (downsampled via ImageIO, off-main, in-memory cache) — ✅
- Configurable similarity threshold (Strict 4 / Balanced 8 / Default 10 / Loose 14 dHash bits) — ✅

## System Monitor & Maintenance
- Processes: search/sort, protected critical/root/own processes, confirmed SIGTERM/SIGKILL — ✅
- Memory panel: pressure, swap, live chart, wired/compressed/cached/free, top memory processes; no fake RAM cleaning — ✅
- Maintenance: read-only Spotlight (`mdutil -s /`) and local APFS snapshots (`tmutil`); DNS/disk actions marked manual (admin required) — ✅

## Startup
- User LaunchAgents (reversible toggle), `/Library` items, Apple items, Login/Background items (`sfltool dumpbtm`), signature/publisher analysis, load score, app icons — ✅
- Last-run timing — ⬜ (not exposed reliably)

## Apps / Uninstaller
- Installed apps with real sizes, sort (size/name/date), search, system filter; detail sheet with leftover scope; confirmed uninstall to Trash or Quarantine; system protection — ✅

## Privacy (limited)
- Six known browser cache folders only; never cookies/history/passwords/tokens; optional confirmed Quarantine move; TCC/Safari access failures reported honestly — ✅
- Cookie/history/password cleanup — intentionally unsupported

## Hardware & Security
- CPU/GPU/RAM/disk SMART/SSD/battery/displays; sensors honestly unsupported; FileVault/Firewall/Gatekeeper/SIP read-only audit — ✅

## History, Reports, Menu Bar
- Cleanup history + 7-day system snapshot archive (2-minute interval) with charts and snapshot list — ✅
- Reports: JSON / CSV / HTML export with escaping and formula-injection protection; audit `report.export` — ✅
- Menu bar live metrics/panel; launch at login (`SMAppService`); menu-bar-only mode — ✅

## UI / UX
- Five color profiles (Noir & Champagne, Pure Graphite, Midnight Sapphire, Rose Titanium, Emerald Slate) + accent color picker; light/dark/system themes — ✅
- Liquid Glass panels, floating glass page headers, sharp progress bars, sparklines, glass segmented controls, state views — ✅
- Multilingual infrastructure: Turkish source, English pivot, German, Spanish and Japanese catalogs (`L(tr, en)`, `LF(trFmt, enFmt, [args])`, `TranslationCatalog`) with locale-aware UI date/number formatting — ✅
- All view-level UI strings (labels, buttons, alerts, confirmations, dialogs, help texts, operation messages) across every screen in Turkish, English, German, Spanish and Japanese — ✅
- Scanner-generated technical labels (category names, security check details, recommendation summaries, startup factor text) and report file content — 🟡 (Turkish; other languages planned)
- Further language catalogs — ⬜ (infrastructure ready; add a catalog keyed by English source strings)
- Accessibility labels/audit and XCUITest automation — ⬜

## Developer Hub (v0.15.0)
- Toolchain versions (fixed commands, 2.5 s timeout) — ✅
- Listening TCP ports (read-only `lsof`), protected-process flag, confirmed SIGTERM for non-protected — ✅
- Safe project cache cleanup: user-selected roots, known cache dirs only, git dirty indicator, explicit selection, validated Quarantine move, audit — ✅
- Crash report list (DiagnosticReports) with open/reveal — ✅
- Confirmed Quarantine cleanup of old user crash reports (30+ days or single report; system reports read-only, audit `crashlog.quarantine`) — ✅
- Selected process detail panel: CPU/memory mini history, listening ports (`lsof` by PID) and open files (read-only, limited) — ✅
- CLI `doctor` and `ports` (human + JSON) — ✅
- Process list views: List / command-family Groups / parent–child Tree with collapse — ✅
- Report Developer Environment section (toolchain, caches, ports, quarantine summary) — ✅
- "Copy bug report" Markdown summary to clipboard (no usernames or paths) — ✅

## Testing & distribution
- 78 unit tests (including German, Spanish and Japanese catalog completeness, placeholder parity and template formatting), `scripts/qa-smoke.sh` (tests + CLI + 5-section launch smoke in the default language, German, Spanish and Japanese) — ✅
- Ad-hoc signed `.app` and `.dmg` build scripts; Developer ID/notarization scripts ready but require an Apple Developer certificate — 🟡
