# MacSuite — Testing & QA

## Automated tests

`swift test` · 78 tests, 0 failures (last run: 2027-01-01, macOS 15.7.5 x86_64).

- **Cleaner (8):** scanner, filters, safety policy, symlink/root rejection, Trash mover, permanent Trash gating, forged item rejection.
- **Core modules (9):** SystemMonitor real metrics, HardwareDiagnostics, HealthScore, ProcessManager protections, StorageAnalyzer, AppUninstaller (injected Trash), SecurityAuditor, MetricsHistory, AuditLog.
- **StartupManager (5):** user agents/disabled copies, reversible toggle with injected runner, unsigned binary detection, launchctl parser, BTM parser.
- **MenuBarSummary (3):** label formatting for all metric combinations.
- **DuplicateFinder (5):** exact copies, hard links, hard-link-only groups, cancellation, symlink/missing rejection.
- **Reports (3):** builder + JSON round-trip, CSV escaping, HTML escaping.
- **Developer cleanup (2):** whitelisted roots only, sibling rejection, Quarantine injection.
- **Quarantine (6):** move + metadata, directory/symlink handling, restore + collision, purge/purgeAll, Cleaner quarantine integration, Trash exclusion.
- **v0.5 core (10):** Treemap layout, storage progress/cancel, dHash similar images, multi-root duplicates, duplicate Quarantine, uninstaller Quarantine, startup load analyzer, system history store.
- **Smart Scan (4):** recommendation generation/sorting, quarantine recommendations, staged real scan, cancellation.
- **Storage detail (2):** sorted direct children with symlinks skipped, max entry/child limits + missing folder.
- **Privacy (1):** known browser cache measurement + honest missing-target state.
- **Maintenance (2):** parser fixtures, injected runner check (only read-only `mdutil`/`tmutil`).

Tests never touch the real Trash, run real `launchctl`, write to the real Quarantine directory, or call the network; they use temporary directories, injected movers/runners and synthetic images.

## Manual QA (real app, screenshots)

Screens have been verified with real data across phases: Overview (health ring, charts, recommendations, activity), Cleanup + Smart Scan progress + results, Storage progress + Treemap, Duplicates, Quarantine, Startup (load score 23/100), System Monitor/Privacy, Uninstaller, Settings, and five theme profiles. Performance was measured with `top`/`ps` on release builds.

## Known gaps

- Detailed Instruments profiling and long-running soak tests are not automated.
- Apple Silicon and external disk scenarios are untested.
- UI interaction automation (XCUITest) is not implemented; `scripts/qa-smoke.sh` covers launch liveness only.
- English, German, Spanish and Japanese are beta at this time: all view-level UI strings are multilingual (Turkish, English, German, Spanish, Japanese), while scanner-generated technical labels and report content remain Turkish.
- `scripts/qa-smoke.sh` launches the key sections in the default language and with `MACSUITE_LANGUAGE=de|es|ja` (20 launches) and verifies the process stays alive.

## Commands

```bash
swift test
swift test --filter SmartScanTests
./scripts/qa-smoke.sh
```
