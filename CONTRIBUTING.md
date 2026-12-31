# Contributing to MacSuite

Thanks for your interest in improving MacSuite! This project is a native, local-first macOS system utility built with Swift, SwiftUI, Charts and AppKit — with **zero third-party dependencies**.

## Ground rules

- **Safety first:** never add code that deletes user data without explicit confirmation, bypasses macOS security (TCC, SIP, Gatekeeper), escalates privileges, or runs shell commands with user-controlled input.
- **Real data only:** do not add fake metrics, simulated scan results, placeholder detections or misleading progress. If macOS does not expose a value, show it as unsupported/unavailable.
- **Privacy:** MacSuite is offline. Do not add networking, telemetry, analytics, crash reporting or paid APIs. Do not access cookies, browsing history, passwords, tokens or Keychain data.
- **Localization:** the primary language is Turkish and English is the pivot for additional languages. Use `L("Türkçe", "English")` for static user-facing strings and `LF("Türkçe %@", "English %@", [args])` for interpolated strings. New English strings should also get entries in the catalog files under `Sources/MacSuiteCore/Translations+<Language>.swift` (German, Spanish, Japanese; missing entries fall back to English). `LocalizationTests` verifies key-set equality, placeholder parity and the entry count (656).

## Development setup

Requirements: macOS 13+, Xcode 15+ / Swift 5.9+ (tested with Swift 6.2.4, Xcode 26.3, macOS 15.7.5).

```bash
swift build          # debug build
swift test           # 78 unit tests
./scripts/qa-smoke.sh   # tests + CLI smoke + launch smoke
./scripts/make-app.sh   # dist/MacSuite.app (ad-hoc signed)
./scripts/make-dmg.sh   # dist/MacSuite-<version>.dmg
```

## Making changes

1. Open an issue for larger features before starting a big pull request.
2. Keep core logic in `Sources/MacSuiteCore` with unit tests in `Tests/MacSuiteCoreTests`; keep UI in `Sources/MacSuiteApp`.
3. Preserve existing safety guarantees in `SafetyPolicy`, `Cleaner` and `QuarantineStore`. New cleanup targets must be added to the whitelist explicitly and covered by tests.
4. Follow the existing code style and design system (`Theme.swift`, `Components.swift`). Avoid heavy continuous animations; respect `accessibilityReduceMotion`.
5. Update `CHANGELOG.md` (and relevant docs) and bump `CFBundleShortVersionString` / `CFBundleVersion` in `Support/Info.plist`.
6. Run `swift test` and `./scripts/make-app.sh` before opening a PR.

## Commit messages

Use clear prefixes: `feat:`, `fix:`, `docs:`, `test:`, `perf:`, `chore:`, `refactor:`.
Small, focused commits are preferred.

## Pull requests

Complete the pull request template. Describe what changed, how it was tested (include screenshots for UI changes) and any safety implications. By contributing you agree that your contributions are licensed under the MIT License.
