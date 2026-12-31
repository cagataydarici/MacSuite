# MacSuite — Task Status (v0.20.0)

## Done (latest)
- [x] Spanish (Español) and Japanese (日本語) UI catalogs: 656 entries each covering every `L`/`LF` call site, key-set equality and placeholder parity verified with the German catalog.
- [x] `AppLanguage` extended to `es`/`ja` with `es_ES`/`ja_JP` locales and `TranslationCatalog` lookups; Settings language picker now offers Türkçe · English · Deutsch · Español · 日本語.
- [x] Localization tests extended to all catalogs (metadata, lookup/fallback, template formatting, placeholder parity, key-set equality); `MACSUITE_LANGUAGE` and `qa-smoke.sh` cover German, Spanish and Japanese launches.
- [x] Multilingual infrastructure: `AppLanguage` (tr/en/de) moved to Core, `TranslationCatalog` with English-keyed catalogs, `LF` template helper with positional placeholders, locale-aware UI date formatting (`appLocale`), `MACSUITE_LANGUAGE` QA override.
- [x] German (Deutsch) UI catalog: 656 entries covering every `L`/`LF` call site; language picker now offers Türkçe · English · Deutsch.
- [x] Localization tests: catalog lookup/fallbacks, template formatting (positional and literal percent), and placeholder parity across all 656 German entries.
- [x] Duplicate photos: local image thumbnails (ImageIO downsampling, off-main loading, NSCache) and configurable similarity threshold (4/8/10/14 dHash bits) wired into duplicate scans.
- [x] English UI pass: remaining hard-coded view strings, alerts, confirmation dialogs, help texts and operation messages wrapped in `L(tr, en)`.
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
- [x] 78 unit tests.

## Open / known gaps
- [~] Localization: all view-level UI strings are multilingual (Turkish, English, German, Spanish, Japanese); scanner-generated labels (category names, security details, recommendations, reports) are still Turkish.
- [ ] Further language catalogs (infrastructure ready; add JSON catalog + `AppLanguage` case).
- [ ] Developer ID signing + notarization (needs certificate + `notarytool` profile).
- [ ] XCUITest / accessibility automation, Instruments profiling.
- [ ] Apple Silicon and external disk testing.
