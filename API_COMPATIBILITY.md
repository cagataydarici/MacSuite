# MacSuite — API & Hardware Compatibility

Tested on: iMac20,2 · Intel Core i7-7700 · macOS 15.7.5 (24G624) · AMD Radeon RX 480 (Metal 2) · 48 GB RAM · SATA SSD · no battery. Apple Silicon and external disks are not yet hardware-tested.

## Supported APIs

| Purpose | API / Tool | Status | Notes |
|---|---|---|---|
| CPU total + per-core | `host_processor_info(PROCESSOR_CPU_LOAD_INFO)` | ✅ | Tick deltas; first sample 0 |
| Memory stats / pressure / swap | `host_statistics64`, `sysctlbyname` | ✅ | used ≈ app + wired + compressed |
| Disk capacity / free | `URLResourceValues.volumeTotalCapacity` / `volumeAvailableCapacityForImportantUsage` | ✅ | APFS purgeable included |
| Disk I/O | IOKit `IOBlockStorageDriver` statistics | ✅ | Physical drive counters |
| Network | `getifaddrs` (`ifi_ibytes`/`ifi_obytes`) | ✅ | System-wide, loopback excluded |
| GPU name | Metal + `system_profiler SPDisplaysDataType` | ✅ | Cached per monitor instance |
| GPU usage % | — | ❌ | No public Intel/AMD API; shown as unsupported |
| Processes | libproc (`proc_listallpids`, `pidinfo`, `rusage`, `pidpath`) | ✅ | Path/user caches; protected processes |
| Termination | `kill(2)` SIGTERM/SIGKILL | ✅ | Root processes require privileges; protected rejected |
| Startup items | LaunchAgents plists, `/bin/launchctl`, `/usr/bin/sfltool dumpbtm`, `/usr/bin/codesign` | ✅ | Reversible user-agent toggle; command timeouts |
| Storage / treemap | `/usr/bin/du -sk`, `FileManager`, `TreemapLayout` (squarify) | ✅ | Cancellable, progress callbacks |
| Duplicate hash / similar photos | CryptoKit SHA-256, CoreGraphics + ImageIO dHash (64-bit) | ✅ | ≤10 bit Hamming distance for similar photos |
| Quarantine | `FileManager.moveItem`, `lstat` symlink check, JSON metadata | ✅ | Restore, purge, purgeAll, audit |
| Privacy | `FileManager` + `du` on six browser cache paths under `~/Library/Caches` | ✅ | Cookies/history/passwords/tokens out of scope |
| Maintenance | `/usr/bin/mdutil -s /`, `/usr/bin/tmutil listlocalsnapshots /` | ✅ | Read-only; DNS/disk actions manual guidance |
| Security audit | `fdesetup status`, `socketfilterfw --getglobalstate`, `spctl --status`, `csrutil status` | ✅ | Read-only; custom SIP reported honestly |
| Launch at login | `SMAppService.mainApp` | ✅ | Bundled app required; approvals shown |
| Menu bar | SwiftUI `MenuBarExtra`, `openWindow(id:)` | ✅ | Lightweight independent sampling |
| Reports | `JSONEncoder` (ISO8601), `NSSavePanel`, atomic write | ✅ | JSON/CSV/HTML; escaping + CSV formula-injection guard |
| Design system | SwiftUI shapes/gradients/materials, `matchedGeometryEffect`, `Canvas`, `Charts`, `NSColor` dynamic providers | ✅ | Static backdrop; reduce-motion aware |
| Signing/notarization | `codesign` hardened runtime, `xcrun notarytool`, `stapler` | 🟡 | Pipeline scripts ready; requires Apple Developer certificate |

## Unsupported / constrained areas

- GPU usage percentage (Intel/AMD public API absent) — shown as unsupported.
- CPU/GPU temperature and fan RPM (SMC private keys) — shown as unsupported.
- App-level network traffic and active connections — requires Network Extension/Endpoint Security; out of scope for a local unsigned utility.
- Cookie/history/password cleanup — intentionally unsupported for privacy/safety.
- Root-only operations (DNS flush, disk verification) — never executed; guidance only.
- Detailed memory type/frequency, external disk volumes, Apple Silicon SMC adapters — not implemented.
