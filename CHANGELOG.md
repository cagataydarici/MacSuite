# Changelog

All notable changes to MacSuite. Versions follow 0.x semantic versioning; detailed Turkish history is archived in [docs/tr/CHANGELOG.md](docs/tr/CHANGELOG.md).

## [0.20.0] — 2027-01-01 — Spanish (Español) & Japanese (日本語)
- **Two more UI languages:** `AppLanguage` now supports `es` (Español, `es_ES`) and `ja` (日本語, `ja_JP`); Settings offers Türkçe · English · Deutsch · Español · 日本語 and switching applies immediately.
- **Spanish catalog:** 656 entries keyed by the English source strings, stored as a JSON raw string literal (`Translations+Spanish.swift`); missing entries fall back to English.
- **Japanese catalog:** 656 entries keyed by the English source strings (`Translations+Japanese.swift`) with natural Japanese UI wording (e.g. `%@ 件`, `キャンセル`, `隔離領域`, `ゴミ箱`, `ツールチェーン`).
- **Catalog loading:** `TranslationCatalog` now shares one JSON loader for German, Spanish and Japanese and exposes per-language entry counts/tables for tests.
- **QA:** `MACSUITE_LANGUAGE=tr|en|de|es|ja` selects the language for one launch; `qa-smoke.sh` launches the key sections in the default language plus German, Spanish and Japanese (20 launches).
- **Tests:** `LocalizationTests` extended to all five languages — metadata/locales, lookup and English fallback for each catalog, template formatting (positional and literal percent), non-empty values, placeholder parity and identical key sets across all 656 entries → **78 tests**; version 0.20.0 build 36.

## [0.19.0] — 2026-12-31 — Multilingual infrastructure & German (Deutsch)
- **Multilingual architecture:** `AppLanguage` (Türkçe · English · Deutsch) now lives in `MacSuiteCore`; `TranslationCatalog` resolves additional languages from catalogs keyed by the English source strings with English fallback; `L(tr, en)` keeps working for static strings.
- **Template helper:** 111 interpolated `L` calls were converted to `LF(trFormat, enFormat, [args])` using `%@` placeholders; translations can reorder arguments with positional placeholders (`%1$@`) and literal percent signs are escaped as `%%`.
- **German catalog:** 656 German entries covering every `L`/`LF` call site (settings, navigation, cleanup, duplicates, quarantine, reports, startup, hardware, processes, developer hub, privacy, uninstaller, security, summaries, confirmations and operation messages). Missing entries fall back to English.
- **Language picker:** Settings now offers Türkçe, English and Deutsch; the caption describes the current coverage honestly. UI date formatters follow the selected language (`tr_TR`, `en_US`, `de_DE`) via `appLocale`.
- **QA:** `MACSUITE_LANGUAGE=tr|en|de` forces the language for a single launch without persisting it; `qa-smoke.sh` launches the key sections in the default language and in German (10 launches).
- **Tests:** 4 new tests in `LocalizationTests` (language metadata, German lookup/fallback, template formatting with positional/literal percent, placeholder parity across all 656 entries) → **78 tests**; version 0.19.0 build 35.

## [0.18.0] — 2026-12-31 — Duplicate thumbnails & similarity threshold, English UI pass
- **Duplicates — local thumbnails:** file rows now show a 36×36 preview for image files (JPEG/PNG/HEIC/HEIF/TIFF/BMP/GIF/WebP). Thumbnails are downsampled with ImageIO (96 px JPEG) off the main thread, cached in memory (`NSCache`) and never uploaded; non-image rows show a document icon.
- **Duplicates — configurable similarity threshold:** new segmented control in the scan options (Strict · 4 bits / Balanced · 8 / Default · 10 / Loose · 14) passed to `DuplicateScanOptions.similarityThreshold`; notes text reflects the selected value; applies to the next scan.
- **English UI pass:** wrapped the remaining hard-coded view strings in `L(tr, en)` across ContentView alerts, Quarantine, Reports, Startup, Hardware, Processes, Cleanup/Dashboard, Security, Uninstaller and CleanSummary, plus AppModel confirmation/operation messages (cleanup, uninstall, quarantine, startup toggle, report save, bug-report copy, kill confirmation). All view-level UI strings are now bilingual.
- 1 new unit test (`testSimilarityThresholdControlsPhotoGrouping`) → **74 tests**; version 0.18.0 build 34.

## [0.17.0] — 2026-12-31 — Process detail panel, crash-log Quarantine cleanup
- **Process detail panel:** clicking a process row in List / Groups / Tree opens a panel with live CPU and memory mini-history charts (rolling 24 samples per PID from the regular process scans, dead PIDs pruned), listening TCP ports for that PID (`PortScanner.scan(pid:)`) and up to 12 open files (`OpenFileScanner`, read-only `lsof`, `/dev` excluded). Refresh button; panel hides when the process exits.
- **Core:** `ProcessHistory` / `ProcessMetricPoint` in `ProcessGrouping.swift`; `PortScanner.scan(pid:)`; `OpenFileScanner.parse/scan`.
- **Crash log cleanup:** Logs tab can move reports older than 30 days, or a single report, to MacSuite Quarantine after confirmation (category `Diagnostic`, audit `crashlog.quarantine`). Only regular `.ips/.crash/.diag/.spin/.hang` files directly inside `~/Library/Logs/DiagnosticReports` are accepted; system reports and other files are rejected read-only. Logs list limit raised to 50.
- 3 new unit tests (`ProcessHistory`, `OpenFileScanner`, crash-log Quarantine validation) → **73 tests**; version 0.17.0 build 33.

## [0.16.0] — 2026-12-31 — Process groups & tree, Developer Environment reports, bug-report copy
- **System Monitor process views:** new List / Groups / Tree switch. Groups aggregates processes by app/command family (Xcode/build tools, simulators, Node.js, Python, JVM, containers, databases, browsers, shells, macOS system) with total CPU/memory and collapse; Tree shows parent → child hierarchy with collapse. Orphans and parent cycles are handled safely so every process appears once.
- **Core `ProcessGrouping`:** `ProcessGrouper` (name-based family classification, group aggregation/sorting) and `ProcessTree` (`flatten`, `visibleItems` for collapsed branches).
- **Reports — Developer Environment section:** JSON/CSV/HTML now include toolchain versions, developer cache sizes (via shared `DeveloperCacheCatalog`), listening TCP ports with protection flag and a quarantine summary (counts/bytes/categories only — no file names or paths). Collected at export time off the main thread.
- **Copy bug report:** new button on Reports builds a compact Markdown summary (system, health, developer environment, top processes, security warnings) for GitHub issues and copies it to the clipboard; excludes usernames, file paths and cleanup/audit details.
- CLI `doctor` now uses the shared `DeveloperCacheCatalog`.
- 6 new unit tests (`ProcessGroupingTests`, report developer/bug-report tests) → **70 tests**; version 0.16.0 build 32.

## [0.15.0] — 2026-12-31 — Developer Hub, CLI doctor/ports, safe project cleanup
- **Core `DeveloperTools`:** `ToolchainScanner` (Xcode/Swift/Node/npm/pnpm/yarn/bun/Python/Homebrew/Git/Ruby/Go/Cargo/Java versions via fixed commands with timeout), `PortScanner` (read-only `lsof -Fpucn`, protected-process flags), `ProjectCleanupScanner` (git-aware candidates: node_modules/.next/.turbo/.nuxt/.svelte-kit/dist/build/.dart_tool/Pods/target/__pycache__/.pytest_cache; validated Quarantine move), `CrashLogScanner` (DiagnosticReports).
- **Developer Hub** inside the Developer page: Toolchain / Ports / Projects / Logs tabs; port terminate with confirmation (non-protected only, audited); project cache selection + Quarantine with confirmation and audited `project.quarantine`; crash reports open/reveal.
- **CLI:** `temizmac doctor [--json]` (toolchains + developer cache summary), `temizmac ports [--json]` (listening TCP ports with protection state).
- 4 new unit tests (`DeveloperToolsTests`) → **64 tests**; build 31.

## [0.14.2] — 2026-12-31 — High CPU fix (monitoring & refresh)
- Default live sampling interval changed from 2 s to **5 s** (app + menu bar; configurable 1/2/5 s). Process list sampled every second cycle (10 s at default); snapshot stays at 5 s.
- Monitoring now pauses when the main window is closed and resumes on reopen; menu bar keeps its own lightweight model.
- Removed the last continuous animation (live pulse dot is static); startup scan moved to `.utility` priority.
- Release measurement on Overview: cumulative `ps` average ~1.6%; `top` mostly single-digit with a brief spike on process sampling.
- 60/60 tests; build 30.

## [0.14.1] — 2026-12-30 — Accent color picker
- Settings › Appearance › **Accent Color**: Theme Accent / Champagne / Sapphire / Rose / Emerald; live-updates `Palette.accent`, persisted in `UserDefaults`.

## [0.14.0] — 2026-12-30 — Smart Scan Results screen
- New `SmartScanResultsView`: summary tiles, expandable category cards with category/item selection, read-only large files list, selection summary, review-before-clean. Opens automatically after Smart Scan; reopen via "Review Results".

## [0.13.1] — 2026-12-30 — Liquid Glass refinement
- Floating glass toolbar for every `PageHeader`, brighter specular rim on glass cards, highlight on the selected sidebar pill, refined badge spacing.

## [0.13.0] — 2026-12-30 — More iOS-inspired themes + sharper bars
- Added Midnight Sapphire, Rose Titanium, Emerald Slate color profiles (profile-aware accent, gradients, sidebar/menu-bar tones).
- `GradientProgressBar` refined with specular end cap, gloss and crisp track border.

## [0.12.0 – 0.12.2] — 2026-12-30 — Performance
- Cached `ThemeToneSpecs`; fully static `AppBackdrop`; static HealthOrb ring; removed 30 fps `TimelineView`; process path cache; process sampling every second cycle; lazy GPU name cache; async Canvas; Treemap layout not recomputed on hover.

## [0.11.0 – 0.11.1] — 2026-12-30 — Maintenance, distribution, QA
- Read-only Maintenance checks (Spotlight, local APFS snapshots; DNS/disk marked manual) in System Monitor › Maintenance.
- `scripts/make-dmg.sh`, optional Developer ID signing via `MACSUITE_SIGN_IDENTITY`, `scripts/notarize.sh` pipeline, `scripts/qa-smoke.sh`.

## [0.10.0] — 2026-12-30 — Settings 2.0
- General (launch at login via `SMAppService` with honest error states), Cleanup preferences (summary toggle, excluded folders applied to scans and Smart Scan), Advanced diagnostics (copy diagnostics, open logs/data folders).

## [0.9.0] — 2026-12-30 — System Monitor hub + limited Privacy center
- Processes / Memory / Maintenance tabs; memory chart, pressure/swap tiles, top memory processes.
- Privacy page limited to six browser cache folders; no cookies/history/passwords/tokens. Startup rows show real app icons.

## [0.8.0] — 2026-12-30 — Storage 2.0 + App Manager 2.0
- Per-category direct child inspection sheet with Finder reveal and honest access states.
- App sorting (size/name/date), detail sheet with leftover scope and Trash/Quarantine explanation.

## [0.7.0] — 2026-12-30 — Smart Command Center (Phases 0–2)
- `RecommendationEngine`, `SmartScanCoordinator` (7 staged, cancellable), Smart Recommendations + Recent Activity, staged Smart Scan UI with progress and cancel, shared `StateView`, lighter typography.

## [0.6.0] — 2026-12-30 — Command Center
- Rebuilt Overview: quick actions, 72-tick HealthOrb, live stat chips with sparklines, chart card with glass segmented control and stats, richer metric cards, top process table.
- Cleanup hero summary, category tiles, category heroes; sidebar live CPU/RAM footer.

## [0.5.0 – 0.5.2] — 2026-12-30 — Liquid Glass, Phase 2 features, color profiles
- Liquid Glass design system, Settings page, storage progress/cancel + Treemap, dHash similar photos + multi-root, optional Quarantine for duplicates/uninstaller, startup load analyzer + BTM settings link, system history archive, menu-bar-only mode.
- “Noir & Champagne” palette, then switchable “Pure Graphite” profile.

## [0.4.0 – 0.4.2] — 2026-12-29/30 — UI & Quarantine
- Cosmic Glass design (later evolved), Developer cleanup category, recoverable **Quarantine** archive (restore/purge/purgeAll, CLI `--quarantine`).

## Earlier history
- 0.1 CLI engine → 0.2 SwiftUI app → 0.3.0 full suite core/UI → 0.3.1 StartupManager → 0.3.2 Menu Bar → 0.3.3 Duplicate Finder → 0.3.4 Reports (JSON/CSV/HTML) → 0.3.5 monochrome experiment. See [docs/tr/CHANGELOG.md](docs/tr/CHANGELOG.md) for full details.
