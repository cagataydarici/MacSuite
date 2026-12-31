# MacSuite — Roadmap

## Completed
- **Foundations (0.1–0.3.4):** cleanup engine + CLI, SwiftUI app, monitoring, processes, hardware, storage, security audit, uninstaller, startup manager, menu bar metrics, duplicate finder, JSON/CSV/HTML reports.
- **0.4.x:** Cosmic Glass UI, developer caches (7 whitelisted roots), Quarantine (recoverable archive + CLI `--quarantine`).
- **0.5.x:** Liquid Glass design, Settings, Storage progress/cancel + Treemap, dHash similar photos + multi-root duplicates, optional Quarantine for duplicates/uninstaller, startup load analysis + BTM link, 7-day system history, menu-bar-only mode, color profiles.
- **0.6–0.7:** Command Center (sparklines, HealthOrb, enriched metric cards), Smart Recommendations + Recent Activity, staged cancellable Smart Scan.
- **0.8–0.9:** Storage 2.0 per-category inspection, App Manager 2.0 detail sheet, System Monitor hub (Processes/Memory), limited Privacy center.
- **0.10–0.11:** Settings 2.0 (launch at login, excluded folders, diagnostics), Maintenance checks, DMG packaging, signing/notarization scripts, QA smoke.
- **0.12–0.14:** Performance/idle CPU optimizations, five color profiles + accent picker, Liquid Glass header refinement, Smart Scan Results screen.

## Next
- Complete English localization across all remaining UI content (infrastructure + beta coverage exist).
- Real Developer ID signing + notarization (pipeline ready; requires Apple Developer certificate and notary profile).
- XCUITest / accessibility automation and Instruments profiling in CI.
- Maintenance extras: age-based Quarantine policy, Spotlight/APFS actions where safe.
- Additional privacy-safe browser cache targets and duplicate thumbnails / user-defined similarity threshold.
- Apple Silicon and external disk validation.

## Version goals
- **0.14.x** — current stable line (latest 0.14.2).
- **0.15.0** — full English UI, automated accessibility/UI smoke.
- **1.0.0** — signed/notarized distribution, complete bilingual docs/UI.
