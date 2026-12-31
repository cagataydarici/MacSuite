# MacSuite — Architecture

## Package layout (SwiftPM, zero third-party dependencies)

```text
Package.swift (swift-tools-version 5.9, macOS 13+)
├── MacSuiteCore  — business logic, system APIs, testable (no UI)
├── temizmac      — CLI (scan / clean / history)
├── MacSuiteApp   — native SwiftUI + AppKit app
└── MacSuiteCoreTests — 78 unit tests
```

## MacSuiteCore

- **Scanning & cleanup:** `SystemScanner`, `SafetyPolicy` (whitelist, symlink/root rejection), `Cleaner` (Trash / Quarantine / permanent Trash with explicit option), `Models`, `QuarantineStore`.
- **Monitoring:** `SystemMonitor` (CPU via `host_processor_info`, memory via `host_statistics64`, disk I/O via IOKit, network via `getifaddrs`, cached GPU name), `ProcessManager` (libproc; user/path caches; protected critical/root/own processes), `HealthScore`.
- **Developer tools:** `DeveloperTools` (`ToolchainScanner`, `PortScanner`, `ProjectCleanupScanner`, `CrashLogScanner`, `DeveloperCacheCatalog`, `DeveloperEnvironment`), `ProcessGrouping` (`ProcessGrouper`, `ProcessTree`, `ProcessHistory`).
- **Analysis:** `StorageAnalyzer` (cancellable, progress callbacks, batches of four categories, large files), `StorageAnalyzer.detail(for:)` (direct children with real sizes), `TreemapLayout` (squarify geometry), `DuplicateFinder` (SHA-256 + 64-bit dHash similar photos, hard-link inode detection, multi-root, cancelable), `DuplicateTrasher` (Trash or Quarantine).
- **Workflow:** `RecommendationEngine` (real scan/large-file/duplicate/quarantine data → prioritized recommendations), `SmartScanCoordinator` (7 real, cancellable stages), `MaintenanceEngine` (read-only Spotlight + local APFS snapshot checks; admin-required actions marked manual).
- **Localization:** `AppLanguage` (`tr`, `en`, `de`, `es`, `ja` with locale identifiers), `TranslationCatalog` (lookup by English source string, missing entries fall back to English; `%@` and positional `%1$@` template formatting), `GermanTranslations`, `SpanishTranslations` and `JapaneseTranslations` (JSON catalogs compiled as raw string literals to keep type-check time flat).
- **Other services:** `StartupManager` (LaunchAgents/Daemons, BTM, `codesign` analysis, reversible toggle, command timeouts), `AppUninstaller` (plan + Trash/Quarantine), `SecurityAuditor`, `HardwareDiagnostics`, `PrivacyScanner` (limited to six browser cache folders), `AuditLog`, `HistoryStore`, `MetricsHistory`, `SystemHistoryStore` (2-minute snapshots, 7 days), `ReportBuilder`/`ReportExporter` (JSON/CSV/HTML with escaping), `MenuBarSummary`.

## MacSuiteApp

- `AppModel` (`@MainActor ObservableObject`): central state and background tasks. Monitoring loop samples system snapshot every N seconds (default 5 s), process list every second cycle; stops when the main window is closed (`pauseMonitoring`) and resumes on reopen. Scans run in detached tasks at low priority (`.utility`); heavy storage/smart-scan work supports cancellation.
- `Theme.swift` / `Components.swift`: design tokens and reusable UI. `ThemeToneSpecs` caches palette specs per `ThemeProfile`; `Palette.accent` resolves theme accent or custom `AccentChoice`; `AppBackdrop` is fully static for low idle CPU; `SparklineView`, `GlassSegmentedControl`, `StateView`, `SmartScanProgressCard`, `SmartScanResultStrip`.
- Views: `SidebarView`, `OverviewView`, `DashboardView` + `SmartScanResultsView`, `ProcessesView` (Processes / Memory / Maintenance tabs), `StorageView` + `StorageTreemapView`, `DuplicatesView`, `UninstallerView`, `StartupView`, `HardwareView`, `SecurityView`, `QuarantineView`, `PrivacyView`, `HistoryView`, `ReportsView`, `SettingsView`, `MenuBarPanel`.
- Settings (`AppSettings`): `UserDefaults`-backed preferences — appearance, theme profile, custom accent, view mode, language, sampling interval, menu-bar-only mode, quarantine toggles, excluded folders, cleanup summary, launch at login (`SMAppService`).

## Localization

- `L("Türkçe", "English")` is used for static strings and `LF("Türkçe %@", "English %@", [args])` for interpolated strings; both live in `Sources/MacSuiteApp/AppSettings.swift`.
- Turkish is the source language; English is the pivot for additional languages. For German, Spanish, Japanese (and future languages), `L`/`LF` look up the English source string or `%@` template in `TranslationCatalog`. Missing entries fall back to English at the call site.
- Translations may reorder arguments with positional placeholders (e.g. `%2$@ … %1$@`); literal percent signs are escaped as `%%`.
- UI date formatters use `appLocale` (derived from the selected language: `tr_TR`, `en_US`, `de_DE`, `es_ES`, `ja_JP`). Exported report content and scanner-generated labels remain Turkish for now.
- Current catalogs: German, Spanish and Japanese each contain 656 entries (one per English source key/template), verified for key-set equality, non-empty values and placeholder parity by `LocalizationTests`.
- Adding a language: add a case to `AppLanguage` with its title/locale, add a catalog JSON file (`Translations+<Language>.swift`), extend `TranslationCatalog.lookup`, and add tests; every existing `L`/`LF` call site is picked up automatically.
- QA override: `MACSUITE_LANGUAGE=tr|en|de|es|ja` forces the UI language for one launch without persisting it (`qa-smoke.sh` uses it for German, Spanish and Japanese launch checks).

## Persistent data

| Path | Content |
|---|---|
| `~/Library/Logs/MacSuite/history.jsonl` | Cleanup history |
| `~/Library/Logs/MacSuite/audit.jsonl` | Audit records (installs, restores, purges, report exports, maintenance/startup actions) |
| `~/Library/Application Support/MacSuite/Quarantine/<uuid>/` | Quarantined item + `.meta.json` |
| `~/Library/Application Support/MacSuite/metrics.jsonl` | Minute-level metrics |
| `~/Library/Application Support/MacSuite/system-history.jsonl` | System snapshots (7 days) |
| `~/Library/Application Support/MacSuite/DisabledLaunchAgents/` | LaunchAgents disabled by MacSuite |
| `~/Library/Preferences/com.cagatay.macsuite.plist` | Window + settings preferences |

## Security model

- No root daemon, no shell (`sh -c`), no privilege escalation. External tools are executed with fixed paths and argument arrays, with timeouts where applicable.
- All deletion paths pass through `SafetyPolicy.validate` first. Root directories and symlinks are rejected.
- UI cleanup moves non-Trash items to Quarantine; Trash items require explicit permanent-delete confirmation. CLI default remains Trash.
- The Privacy page never touches cookies, history, passwords, session tokens or Keychain.

## Performance principles (v0.12+)

- Cached theme specs; static backdrop; no continuous `repeatForever` animations; async `Canvas` for the health ring; treemap layout not recomputed on hover.
- Process sampling uses path/user caches and runs every other cycle. Monitoring is paused while no main window is open.
- All heavy operations (scans, storage analysis, hardware/security checks, privacy scan, duplicate hashing, smart scan) run off the main thread.

## Design system

Liquid Glass-inspired dark/light surfaces, five color profiles (Noir & Champagne, Pure Graphite, Midnight Sapphire, Rose Titanium, Emerald Slate) and accent color choices (theme / champagne / sapphire / rose / emerald). Floating glass page header bars, translucent panels with specular rims, sparse motion respecting Reduce Motion. Detailed historical design notes are preserved in [docs/tr/](docs/tr/).
