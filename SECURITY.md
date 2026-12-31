# MacSuite — Security & Privacy

## Principles

- MacSuite runs with **user privileges only**. There is no root daemon, no background helper service and no privilege escalation.
- **No network code.** No telemetry, analytics, update checks or third-party SDKs. All features are offline.
- **TCC, SIP and Gatekeeper are never bypassed.** Inaccessible data is reported as unavailable.
- No destructive action happens without explicit user confirmation.

## Vulnerability reporting

Please report security issues privately using GitHub's **Report a vulnerability** (Security Advisories) feature on this repository — do not open a public issue. Include the affected version, reproduction steps and impact. Never include real credentials, tokens or personal data.

## File deletion safety

- **Cleanup whitelist:** `~/Library/Caches`, `~/Library/Logs` (MacSuite's own log folder excluded), `~/.Trash`, and the direct children of seven developer cache roots: `~/Library/Developer/Xcode/DerivedData`, `~/.npm/_cacache`, `~/.gradle/caches`, `~/.m2/repository`, `~/.pub-cache`, `~/.cargo/registry/cache`, `~/.bun/install/cache`.
- Developer cache roots themselves, sibling folders (e.g. `~/.gradle/wrapper`, `~/.npm/_logs`), project folders, Git repositories, `.env` files and `node_modules` are never scanned or deleted.
- `SafetyPolicy.validate` runs before every deletion: root directories, symlinks (item or parent) and paths outside the whitelist are rejected. `Cleaner` re-validates each item.
- **Quarantine first (UI):** cleaned cache/log/developer items are moved to `~/Library/Application Support/MacSuite/Quarantine/<uuid>/` with a `.meta.json` (original path, size, category, source, date) and can be restored. Trash items require an explicit permanent-delete confirmation. CLI defaults to Trash; `--permanent` is required to permanently delete Trash items.
- Quarantine rejects symlinks via `lstat`, only accepts regular files/directories, rolls back on failure, refuses restore when the destination exists, and logs `quarantine.restore` / `quarantine.purge` / `quarantine.purgeAll` to `audit.jsonl`.
- **App uninstaller:** only `.app` bundles under `/Applications` or `~/Applications` plus validated `~/Library` leftovers; system/Apple apps are rejected; symlink leftovers are rejected. Optional Quarantine destination follows the same checks.

## Process safety

- Protected and non-terminable: PID 1 (`launchd`), `kernel_task`, `WindowServer`, `loginwindow`, `opendirectoryd`, `syslogd`, `powerd`, `configd`, `watchdogd`, `mds`, `mds_stores`, `coreservicesd`, all root-owned processes and MacSuite itself.
- Termination requires confirmation; SIGTERM and SIGKILL are clearly separated. `ProcessManager.terminate` re-checks protection; only `kill(2)` is used.

## External commands

- No shell (`sh -c`) is used. Tools are called with fixed executable paths and argument arrays:
  - `/usr/sbin/system_profiler SPDisplaysDataType`
  - `/usr/sbin/diskutil info -plist /`
  - `/usr/bin/du -sk <path>`
  - `/usr/bin/fdesetup status`, `/usr/libexec/ApplicationFirewall/socketfilterfw --getglobalstate`, `/usr/sbin/spctl --status`, `/usr/bin/csrutil status`
  - `/usr/bin/codesign -dv --verbose=2 <path>`, `/bin/launchctl`, `/usr/bin/sfltool dumpbtm`
  - `/usr/bin/mdutil -s /`, `/usr/bin/tmutil listlocalsnapshots /` (read-only maintenance)
- User input is never passed as command arguments (search/filter happens in memory).
- Timeouts: `sfltool dumpbtm` 8 s, `codesign` 5 s, `launchctl` 4–6 s; timed-out processes are terminated (SIGTERM, then SIGKILL) and their output ignored.

## Permissions

Full Disk Access, Accessibility, Camera, Microphone, Endpoint Security and Network Extension permissions are **not requested**. Protected folders remain governed by macOS TCC; denied access is shown as "No access".

## Startup item safety

- Enabling/disabling is allowed only for user LaunchAgents in `~/Library/LaunchAgents` / `DisabledLaunchAgents`. Disabling uses `launchctl bootout` and moves the plist to `DisabledLaunchAgents` (reversible); enabling restores it and runs `bootstrap`.
- `/Library` and `/System/Library` items are read-only. Login/Background items (`sfltool dumpbtm`) are view-only with a System Settings shortcut. Every toggle is confirmed and logged (`startup.enable` / `startup.disable`).

## Duplicate, Privacy and Maintenance boundaries

- Duplicate scanning is read-only; hard-link copies are marked and cannot be moved; symlinks rejected; optional Quarantine/Trash moves require confirmation and are audited.
- **Privacy:** only six known browser cache folders under `~/Library/Caches` are measured and optionally moved to Quarantine. Cookies, browsing/download history, passwords, session tokens, Keychain and profile data are never read, listed, copied or deleted.
- **Maintenance:** `mdutil`/`tmutil` are read-only. DNS flush and disk verification require admin rights; MacSuite never runs them and only shows guidance.
- Reports are local; HTML output escapes dynamic text and CSV export guards against formula injection.

## Local data

All data stays under `~/Library/Logs/MacSuite`, `~/Library/Application Support/MacSuite` and local preferences. System history stores numeric metrics plus hardware summary; no file names or personal content.
