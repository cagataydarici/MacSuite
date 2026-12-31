import Darwin
import Foundation

// MARK: - Toolchain environment

public struct ToolchainEntry: Identifiable, Codable, Sendable, Hashable {
    public let id: String
    public let name: String
    public let executable: String
    public let version: String
    public let available: Bool

    public init(id: String, name: String, executable: String, version: String, available: Bool) {
        self.id = id
        self.name = name
        self.executable = executable
        self.version = version
        self.available = available
    }
}

public enum DeveloperCommand {
    /// Runs a fixed command with a timeout and returns trimmed first-line output. No shell is used.
    public static func run(_ path: String, _ args: [String], timeout: TimeInterval = 2.5) -> String? {
        guard FileManager.default.isExecutableFile(atPath: path) else { return nil }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = args
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        do { try process.run() } catch { return nil }

        final class Box: @unchecked Sendable { var data = Data() }
        let box = Box()
        let readDone = DispatchSemaphore(value: 0)
        DispatchQueue.global(qos: .utility).async {
            box.data = pipe.fileHandleForReading.readDataToEndOfFile()
            readDone.signal()
        }
        let deadline = Date().addingTimeInterval(timeout)
        while process.isRunning && Date() < deadline { usleep(20_000) }
        if process.isRunning {
            process.terminate()
            usleep(100_000)
            if process.isRunning { kill(process.processIdentifier, SIGKILL) }
        }
        process.waitUntilExit()
        readDone.wait()
        guard process.terminationStatus == 0,
              let text = String(data: box.data, encoding: .utf8) else { return nil }
        return text
    }

    static func firstLine(_ output: String?, maxLength: Int = 90) -> String? {
        guard let line = output?.split(separator: "\n").map({ $0.trimmingCharacters(in: .whitespaces) }).first(where: { !$0.isEmpty }) else { return nil }
        return line.count > maxLength ? String(line.prefix(maxLength)) + "…" : line
    }
}

public struct ToolchainScanner {
    public typealias Runner = (_ path: String, _ args: [String]) -> String?
    private let runner: Runner

    public init(runner: @escaping Runner = { DeveloperCommand.run($0, $1) }) {
        self.runner = runner
    }

    private struct Tool {
        let id: String
        let name: String
        let paths: [String]
        let args: [String]
    }

    private static let tools: [Tool] = [
        Tool(id: "xcode", name: "Xcode Developer Dir", paths: ["/usr/bin/xcode-select"], args: ["-p"]),
        Tool(id: "swift", name: "Swift", paths: ["/usr/bin/swift"], args: ["--version"]),
        Tool(id: "node", name: "Node.js", paths: ["/opt/homebrew/bin/node", "/usr/local/bin/node", "/usr/bin/node"], args: ["--version"]),
        Tool(id: "npm", name: "npm", paths: ["/opt/homebrew/bin/npm", "/usr/local/bin/npm", "/usr/bin/npm"], args: ["--version"]),
        Tool(id: "pnpm", name: "pnpm", paths: ["/opt/homebrew/bin/pnpm", "/usr/local/bin/pnpm"], args: ["--version"]),
        Tool(id: "yarn", name: "Yarn", paths: ["/opt/homebrew/bin/yarn", "/usr/local/bin/yarn"], args: ["--version"]),
        Tool(id: "bun", name: "Bun", paths: ["/opt/homebrew/bin/bun", "/usr/local/bin/bun"], args: ["--version"]),
        Tool(id: "python3", name: "Python 3", paths: ["/opt/homebrew/bin/python3", "/usr/local/bin/python3", "/usr/bin/python3"], args: ["--version"]),
        Tool(id: "brew", name: "Homebrew", paths: ["/opt/homebrew/bin/brew", "/usr/local/bin/brew"], args: ["--version"]),
        Tool(id: "git", name: "Git", paths: ["/usr/bin/git"], args: ["--version"]),
        Tool(id: "ruby", name: "Ruby", paths: ["/usr/bin/ruby"], args: ["--version"]),
        Tool(id: "go", name: "Go", paths: ["/opt/homebrew/bin/go", "/usr/local/bin/go", "/usr/local/go/bin/go"], args: ["version"]),
        Tool(id: "cargo", name: "Rust / Cargo", paths: ["/Users/\(NSUserName())/.cargo/bin/cargo", "/opt/homebrew/bin/cargo", "/usr/local/bin/cargo"], args: ["--version"]),
        Tool(id: "java", name: "Java", paths: ["/usr/bin/java"], args: ["-version"])
    ]

    public func scan() -> [ToolchainEntry] {
        Self.tools.map { tool in
            let executable = tool.paths.first { FileManager.default.isExecutableFile(atPath: $0) } ?? tool.paths.first ?? ""
            let output = executable.isEmpty ? nil : runner(executable, tool.args)
            let version = DeveloperCommand.firstLine(output) ?? "—"
            return ToolchainEntry(
                id: tool.id,
                name: tool.name,
                executable: executable,
                version: output == nil ? "not installed" : version,
                available: output != nil
            )
        }
    }
}

// MARK: - Developer caches

public struct DeveloperCacheEntry: Codable, Sendable, Hashable, Identifiable {
    public var id: String { path }
    public let name: String
    public let path: String
    public let bytes: Int64

    public init(name: String, path: String, bytes: Int64) {
        self.name = name
        self.path = path
        self.bytes = bytes
    }
}

/// Read-only catalog of well-known developer caches. Paths are relative to the user's home directory;
/// sizes are measured with `DiskUsage` (allocated bytes).
public enum DeveloperCacheCatalog {
    public static let items: [(name: String, relativePath: String)] = [
        ("Xcode DerivedData", "Library/Developer/Xcode/DerivedData"),
        ("npm cache", ".npm/_cacache"),
        ("Gradle caches", ".gradle/caches"),
        ("Maven repository", ".m2/repository"),
        ("pub cache", ".pub-cache"),
        ("Cargo registry cache", ".cargo/registry/cache"),
        ("Bun install cache", ".bun/install/cache")
    ]

    public static func scan(home: URL = FileManager.default.homeDirectoryForCurrentUser) -> [DeveloperCacheEntry] {
        items.map { item in
            let url = home.appendingPathComponent(item.relativePath, isDirectory: true)
            let exists = FileManager.default.fileExists(atPath: url.path)
            let bytes = exists ? (DiskUsage.bytes(at: url) ?? 0) : 0
            return DeveloperCacheEntry(name: item.name, path: "~/" + item.relativePath, bytes: bytes)
        }
    }
}

// MARK: - Quarantine & environment summary (no file names)

public struct QuarantineSummary: Codable, Sendable, Hashable {
    public let itemCount: Int
    public let totalBytes: Int64
    /// Category → item count. Never contains file names, original paths or credentials.
    public let categories: [String: Int]

    public static let empty = QuarantineSummary(itemCount: 0, totalBytes: 0, categories: [:])

    public init(itemCount: Int, totalBytes: Int64, categories: [String: Int]) {
        self.itemCount = itemCount
        self.totalBytes = totalBytes
        self.categories = categories
    }

    public init(entries: [QuarantineEntry]) {
        self.itemCount = entries.count
        self.totalBytes = entries.reduce(0) { $0 + $1.byteSize }
        var counts: [String: Int] = [:]
        for entry in entries { counts[entry.category, default: 0] += 1 }
        self.categories = counts
    }
}

/// Everything needed to describe a developer environment in reports and bug reports.
public struct DeveloperEnvironment: Sendable {
    public let toolchain: [ToolchainEntry]
    public let caches: [DeveloperCacheEntry]
    public let listeningPorts: [PortBinding]
    public let quarantine: QuarantineSummary

    public var totalCacheBytes: Int64 { caches.reduce(0) { $0 + $1.bytes } }

    public init(
        toolchain: [ToolchainEntry] = [],
        caches: [DeveloperCacheEntry] = [],
        listeningPorts: [PortBinding] = [],
        quarantine: QuarantineSummary = .empty
    ) {
        self.toolchain = toolchain
        self.caches = caches
        self.listeningPorts = listeningPorts
        self.quarantine = quarantine
    }

    /// Collects the environment with read-only system commands. Safe to call off the main thread.
    public static func collect(home: URL = FileManager.default.homeDirectoryForCurrentUser) -> DeveloperEnvironment {
        DeveloperEnvironment(
            toolchain: ToolchainScanner().scan(),
            caches: DeveloperCacheCatalog.scan(home: home),
            listeningPorts: PortScanner().scan(),
            quarantine: QuarantineSummary(entries: QuarantineStore(home: home).loadEntries())
        )
    }
}

// MARK: - Listening ports

public struct PortBinding: Identifiable, Codable, Sendable, Hashable {
    public let id: String
    public let port: Int
    public let pid: Int32
    public let processName: String
    public let address: String
    public let uid: UInt32
    public let isProtected: Bool

    public init(id: String, port: Int, pid: Int32, processName: String, address: String, uid: UInt32, isProtected: Bool) {
        self.id = id
        self.port = port
        self.pid = pid
        self.processName = processName
        self.address = address
        self.uid = uid
        self.isProtected = isProtected
    }
}

public struct PortScanner {
    public typealias Runner = (_ path: String, _ args: [String]) -> String?

    public init() {}

    public func scan() -> [PortBinding] {
        let output = DeveloperCommand.run("/usr/sbin/lsof", ["-nP", "-iTCP", "-sTCP:LISTEN", "-Fpucn"], timeout: 3)
        return Self.parseLsofOutput(output, ownPID: getpid())
    }

    /// Listening TCP ports owned by a single process (read-only `lsof` call).
    public func scan(pid: Int32) -> [PortBinding] {
        guard pid > 0 else { return [] }
        let output = DeveloperCommand.run("/usr/sbin/lsof", ["-nP", "-a", "-p", "\(pid)", "-iTCP", "-sTCP:LISTEN", "-Fpucn"], timeout: 2)
        return Self.parseLsofOutput(output, ownPID: getpid())
    }

    /// Parses `lsof -Fpucn` field output: p<PID>, c<command>, u<uid>, n<address:port>.
    public static func parseLsofOutput(_ output: String?, ownPID: Int32 = 0) -> [PortBinding] {
        guard let output else { return [] }
        var pid: Int32 = 0
        var name = ""
        var command = ""
        var uid: UInt32 = 0
        var bindings: [PortBinding] = []

        func emit(address: String) {
            guard pid > 0, let portText = address.split(separator: ":").last, let port = Int(portText) else { return }
            let protected = uid == 0 || ProcessManager.protectionReason(pid: pid, name: command, uid: uid, ownPID: ownPID) != nil
            bindings.append(PortBinding(
                id: "\(port)-\(pid)-\(address)",
                port: port,
                pid: pid,
                processName: command.isEmpty ? "pid \(pid)" : command,
                address: address,
                uid: uid,
                isProtected: protected
            ))
        }

        for rawLine in output.split(separator: "\n") {
            let line = String(rawLine)
            guard let tag = line.first else { continue }
            let value = String(line.dropFirst())
            switch tag {
            case "p":
                if !name.isEmpty { emit(address: name) }
                pid = Int32(value) ?? 0
                name = ""
                command = ""
                uid = 0
            case "c":
                command = value
            case "u":
                uid = UInt32(value) ?? 0
            case "n":
                name = value
            default:
                break
            }
        }
        if !name.isEmpty { emit(address: name) }
        let unique = Dictionary(grouping: bindings, by: { $0.id }).compactMap { $0.value.first }
        return unique.sorted { $0.port < $1.port }
    }
}

// MARK: - Open files (read-only)

public struct OpenFileEntry: Identifiable, Codable, Sendable, Hashable {
    public let id: String
    public let path: String

    public init(id: String, path: String) {
        self.id = id
        self.path = path
    }

    public var displayPath: String { (path as NSString).abbreviatingWithTildeInPath }
}

/// Lists a process's open files via read-only `lsof`. Only absolute paths outside `/dev` are returned.
public enum OpenFileScanner {
    public static func parse(_ output: String?, limit: Int = 20) -> [OpenFileEntry] {
        guard let output, limit > 0 else { return [] }
        var seen = Set<String>()
        var entries: [OpenFileEntry] = []
        for rawLine in output.split(separator: "\n") {
            let line = String(rawLine)
            guard line.first == "n" else { continue }
            let path = String(line.dropFirst())
            guard path.hasPrefix("/"), !path.hasPrefix("/dev/"), !seen.contains(path) else { continue }
            seen.insert(path)
            entries.append(OpenFileEntry(id: path, path: path))
            if entries.count >= limit { break }
        }
        return entries
    }

    public static func scan(pid: Int32, limit: Int = 20) -> [OpenFileEntry] {
        guard pid > 0 else { return [] }
        let output = DeveloperCommand.run("/usr/sbin/lsof", ["-nP", "-a", "-p", "\(pid)", "-Fn"], timeout: 2)
        return parse(output, limit: limit)
    }
}

// MARK: - Project cleanup

public struct ProjectCleanupCandidate: Identifiable, Sendable, Hashable {
    public let id: String
    public let rootPath: String
    public let path: String
    public let name: String
    public let bytes: Int64
    public let modifiedAt: Date?

    public var displayPath: String { (path as NSString).abbreviatingWithTildeInPath }
}

public struct ProjectScanResult: Sendable {
    public let rootPath: String
    public let rootName: String
    public let isGitRepository: Bool
    public let isGitDirty: Bool
    public let candidates: [ProjectCleanupCandidate]
}

public struct ProjectCleanupScanner {
    public static let targetNames: Set<String> = [
        "node_modules", ".next", ".turbo", ".nuxt", ".svelte-kit", "dist", "build",
        ".dart_tool", "Pods", "target", "__pycache__", ".pytest_cache"
    ]

    public init() {}

    public func scan(roots: [URL], isCancelled: () -> Bool = { false }) -> [ProjectScanResult] {
        let fileManager = FileManager.default
        var results: [ProjectScanResult] = []
        for root in roots {
            if isCancelled() { break }
            let rootURL = root.standardizedFileURL
            var isDirectory: ObjCBool = false
            guard fileManager.fileExists(atPath: rootURL.path, isDirectory: &isDirectory), isDirectory.boolValue else { continue }
            let isGit = fileManager.fileExists(atPath: rootURL.appendingPathComponent(".git").path)
            let dirty = isGit ? Self.gitDirty(root: rootURL) : false
            var candidates: [ProjectCleanupCandidate] = []
            let keys: [URLResourceKey] = [.isDirectoryKey, .isSymbolicLinkKey, .contentModificationDateKey]
            guard let enumerator = fileManager.enumerator(at: rootURL, includingPropertiesForKeys: keys, options: [], errorHandler: { _, _ in true }) else {
                results.append(ProjectScanResult(rootPath: rootURL.path, rootName: rootURL.lastPathComponent, isGitRepository: isGit, isGitDirty: dirty, candidates: []))
                continue
            }
            for case let url as URL in enumerator {
                if isCancelled() { break }
                guard let values = try? url.resourceValues(forKeys: Set(keys)), values.isSymbolicLink != true else { continue }
                guard values.isDirectory == true else { continue }
                let name = url.lastPathComponent
                if name == ".git" {
                    enumerator.skipDescendants()
                    continue
                }
                guard Self.targetNames.contains(name) else { continue }
                enumerator.skipDescendants()
                let bytes = DiskUsage.bytes(at: url) ?? 0
                guard bytes > 0 else { continue }
                candidates.append(ProjectCleanupCandidate(
                    id: url.standardizedFileURL.path,
                    rootPath: rootURL.path,
                    path: url.standardizedFileURL.path,
                    name: name,
                    bytes: bytes,
                    modifiedAt: values.contentModificationDate
                ))
            }
            candidates.sort { $0.bytes > $1.bytes }
            results.append(ProjectScanResult(
                rootPath: rootURL.path,
                rootName: rootURL.lastPathComponent,
                isGitRepository: isGit,
                isGitDirty: dirty,
                candidates: candidates
            ))
        }
        return results
    }

    private static func gitDirty(root: URL) -> Bool {
        guard let output = DeveloperCommand.run("/usr/bin/git", ["-C", root.path, "status", "--porcelain"], timeout: 2) else { return false }
        return output.split(separator: "\n").contains { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    /// Validates that a candidate is a known build/cache folder inside one of the selected roots and moves it to Quarantine.
    public static func moveToQuarantine(
        candidates: [ProjectCleanupCandidate],
        allowedRoots: [URL],
        home: URL = FileManager.default.homeDirectoryForCurrentUser
    ) -> (moved: [ProjectCleanupCandidate], failures: [String]) {
        let store = QuarantineStore(home: home)
        let rootPrefixes = allowedRoots.map { $0.standardizedFileURL.path.hasSuffix("/") ? $0.standardizedFileURL.path : $0.standardizedFileURL.path + "/" }
        var moved: [ProjectCleanupCandidate] = []
        var failures: [String] = []
        for candidate in candidates {
            let path = URL(fileURLWithPath: candidate.path).standardizedFileURL.path
            guard targetNames.contains(URL(fileURLWithPath: path).lastPathComponent) else {
                failures.append("\(path): not an allowed project cache folder")
                continue
            }
            guard rootPrefixes.contains(where: { path.hasPrefix($0) }) else {
                failures.append("\(path): outside selected project roots")
                continue
            }
            var info = stat()
            guard lstat(path, &info) == 0, (info.st_mode & 0o170000) == 0o040000 else {
                failures.append("\(path): not a regular directory")
                continue
            }
            let outcome = store.quarantine(
                [QuarantineRequest(url: URL(fileURLWithPath: path), byteSize: candidate.bytes, category: "Project")],
                source: "project-cleanup"
            )
            if outcome.moved.count == 1 {
                moved.append(candidate)
            } else {
                failures.append("\(path): \(outcome.failures.first?.message ?? "could not move")")
            }
        }
        return (moved, failures)
    }
}

// MARK: - Crash / diagnostic reports

public struct CrashLogEntry: Identifiable, Sendable, Hashable {
    public let id: String
    public let name: String
    public let path: String
    public let modifiedAt: Date?
    public let bytes: Int64
}

public struct CrashLogCleanupOutcome: Sendable {
    public let moved: [CrashLogEntry]
    public let failures: [String]

    public var movedBytes: Int64 { moved.reduce(0) { $0 + $1.bytes } }
}

public struct CrashLogScanner {
    public let home: URL
    public let systemReportsURL: URL?

    private static let allowedExtensions: Set<String> = ["ips", "crash", "diag", "spin", "hang"]

    public init(home: URL = FileManager.default.homeDirectoryForCurrentUser, systemReportsURL: URL? = URL(fileURLWithPath: "/Library/Logs/DiagnosticReports", isDirectory: true)) {
        self.home = home
        self.systemReportsURL = systemReportsURL
    }

    public var userReportsURL: URL {
        home.appendingPathComponent("Library/Logs/DiagnosticReports", isDirectory: true)
    }

    private var userReportsPrefix: String {
        let path = userReportsURL.standardizedFileURL.path
        return path.hasSuffix("/") ? path : path + "/"
    }

    /// True when the report lives directly in the current user's DiagnosticReports folder (system reports need admin).
    public func isUserReport(_ entry: CrashLogEntry) -> Bool {
        URL(fileURLWithPath: entry.path).standardizedFileURL.path.hasPrefix(userReportsPrefix)
    }

    /// User reports modified before `now - days`.
    public func oldEntries(olderThan days: Int, from entries: [CrashLogEntry]? = nil, now: Date = Date()) -> [CrashLogEntry] {
        let cutoff = now.addingTimeInterval(-Double(max(0, days)) * 86_400)
        let source = entries ?? scan(limit: 500)
        return source.filter { entry in
            guard isUserReport(entry), let modified = entry.modifiedAt else { return false }
            return modified < cutoff
        }
    }

    public func scan(limit: Int = 15) -> [CrashLogEntry] {
        let fileManager = FileManager.default
        let folders = [userReportsURL, systemReportsURL].compactMap { $0 }
        let keys: [URLResourceKey] = [.contentModificationDateKey, .fileSizeKey, .isRegularFileKey]
        var entries: [CrashLogEntry] = []
        for folder in folders {
            guard let files = try? fileManager.contentsOfDirectory(at: folder, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles]) else { continue }
            for file in files {
                let ext = file.pathExtension.lowercased()
                guard Self.allowedExtensions.contains(ext) else { continue }
                guard let values = try? file.resourceValues(forKeys: Set(keys)), values.isRegularFile == true else { continue }
                entries.append(CrashLogEntry(
                    id: file.standardizedFileURL.path,
                    name: file.lastPathComponent,
                    path: file.standardizedFileURL.path,
                    modifiedAt: values.contentModificationDate,
                    bytes: Int64(values.fileSize ?? 0)
                ))
            }
        }
        let sorted = entries.sorted { ($0.modifiedAt ?? .distantPast) > ($1.modifiedAt ?? .distantPast) }
        return Array(sorted.prefix(max(0, limit)))
    }

    /// Moves selected user crash reports into MacSuite Quarantine (category "Diagnostic").
    /// Only regular files directly inside `~/Library/Logs/DiagnosticReports` with a report extension are accepted;
    /// system reports, nested paths, symlinks and other files are rejected.
    public func quarantine(_ entries: [CrashLogEntry], source: String = "crash-log-cleanup") -> CrashLogCleanupOutcome {
        let store = QuarantineStore(home: home)
        let folder = userReportsURL.standardizedFileURL.path
        let prefix = userReportsPrefix
        var moved: [CrashLogEntry] = []
        var failures: [String] = []
        for entry in entries {
            let path = URL(fileURLWithPath: entry.path).standardizedFileURL.path
            guard path.hasPrefix(prefix) else {
                failures.append("\(entry.name): outside user DiagnosticReports")
                continue
            }
            let url = URL(fileURLWithPath: path)
            guard url.deletingLastPathComponent().path == folder else {
                failures.append("\(entry.name): nested path not allowed")
                continue
            }
            guard Self.allowedExtensions.contains(url.pathExtension.lowercased()) else {
                failures.append("\(entry.name): not a diagnostic report")
                continue
            }
            var info = stat()
            guard lstat(path, &info) == 0, (info.st_mode & 0o170000) == 0o100000 else {
                failures.append("\(entry.name): not a regular file")
                continue
            }
            let outcome = store.quarantine([QuarantineRequest(url: url, byteSize: entry.bytes, category: "Diagnostic")], source: source)
            if outcome.moved.count == 1 {
                moved.append(entry)
            } else {
                failures.append("\(entry.name): \(outcome.failures.first?.message ?? "could not move")")
            }
        }
        return CrashLogCleanupOutcome(moved: moved, failures: failures)
    }
}
