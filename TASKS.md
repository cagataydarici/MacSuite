# MacSuite — Task Status (v0.17.0)

## Done (latest)
- [x] Selected process detail panel: per-process CPU/memory history (`ProcessHistory`), listening ports by PID and open files (`OpenFileScanner`, read-only lsof).
- [x] Crash log cleanup: old/single user DiagnosticReports reports moved to Quarantine with confirmation and audit; system reports read-only.
- [x] System Monitor process views: List / command-family Groups / parent–child Tree with collapse, safe orphan/cycle handling.
- [x] Reports: Developer Environment section (toolchain, caches, ports, quarantine summary) in JSON/CSV/HTML; Markdown "Copy bug report" to clipboard.
- [x] Developer Hub, CLI doctor/ports, safe git-aware project cache cleanup and crash report list (v0.15.0).
- [x] High CPU fix: 5 s default sampling, process sampling every second cycle, pause monitoring when main window closes, static live dot, low-priority startup scan.
- [x] Open-source readiness: MIT license, contributing guide, code of conduct, issue/PR templates, GitHub Actions CI, vulnerability reporting.
- [x] Repository language and commit history migrated to English; detailed Turkish docs archived under `docs/tr/`.

## Earlier milestones
- [x] Smart Scan Results screen (category cards, expandable files, selection summary).
- [x] Accent color picker + five theme profiles.
- [x] Smart Scan, Smart Recommendations, Recent Activity (Phases 0–2).
- [x] Storage 2.0, App Manager 2.0, System Monitor hub, limited Privacy center (Phases 3–4).
- [x] Settings 2.0, excluded folders, diagnostics (Phase 5).
- [x] Maintenance checks, DMG, signing/notarization scripts, QA smoke (Phase 6).
- [x] 73 unit tests.

## Open / known gaps
- [ ] Full English localization of remaining UI text (currently Turkish primary + English beta).
- [ ] Developer ID signing + notarization (needs certificate + `notarytool` profile).
- [ ] XCUITest / accessibility automation, Instruments profiling.
- [ ] Apple Silicon and external disk testing.
- [ ] Duplicate thumbnails and custom similarity threshold UI.
