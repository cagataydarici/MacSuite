# MacSuite — Roadmap

## Completed
- **Foundations (0.1–0.3.4):** cleanup engine + CLI, SwiftUI app, monitoring, processes, hardware, storage, security audit, uninstaller, startup manager, menu bar metrics, duplicate finder, JSON/CSV/HTML reports.
- **0.4.x:** Cosmic Glass UI, developer caches (7 whitelisted roots), Quarantine (recoverable archive + CLI `--quarantine`).
- **0.5.x:** Liquid Glass design, Settings, Storage progress/cancel + Treemap, dHash similar photos + multi-root duplicates, optional Quarantine for duplicates/uninstaller, startup load analysis + BTM link, 7-day system history, menu-bar-only mode, color profiles.
- **0.6–0.7:** Command Center (sparklines, HealthOrb, enriched metric cards), Smart Recommendations + Recent Activity, staged cancellable Smart Scan.
- **0.8–0.9:** Storage 2.0 per-category inspection, App Manager 2.0 detail sheet, System Monitor hub (Processes/Memory), limited Privacy center.
- **0.10–0.11:** Settings 2.0 (launch at login, excluded folders, diagnostics), Maintenance checks, DMG packaging, signing/notarization scripts, QA smoke.
- **0.12–0.14:** Performance/idle CPU optimizations, five color profiles + accent picker, Liquid Glass header refinement, Smart Scan Results screen.
- **0.20:** Spanish (Español) and Japanese (日本語) UI catalogs (656 entries each) on the multilingual infrastructure, 5-language picker (Türkçe · English · Deutsch · Español · 日本語), extended localization tests and QA launches in all additional languages.
- **0.19:** Multilingual infrastructure (Core `AppLanguage`, `TranslationCatalog`, `LF` template helper, positional placeholders, locale-aware UI dates), German UI catalog (656 entries), language picker with Türkçe · English · Deutsch, localization tests and German QA launch smoke.
- **0.15–0.18:** Developer Hub + CLI `doctor`/`ports` + safe project cache cleanup, process family groups & tree view, Developer Environment reports + bug-report copy, selected-process detail panel (history, ports, open files), crash-log Quarantine cleanup, duplicate thumbnails + configurable similarity threshold, English UI pass for all remaining view strings.

## Next
- Complete English/German/Spanish/Japanese localization of scanner-generated labels and report content (view-level UI strings are already multilingual).
- Real Developer ID signing + notarization (pipeline ready; requires Apple Developer certificate and notary profile).
- XCUITest / accessibility automation and Instruments profiling in CI.
- Maintenance extras: age-based Quarantine policy, Spotlight/APFS actions where safe.
- Additional privacy-safe browser cache targets.
- Apple Silicon and external disk validation.

## Version goals
- Latest stable line: **0.20.0**.
- **1.0.0** — signed/notarized distribution, complete multilingual docs/UI.
