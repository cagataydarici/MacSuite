import Foundation

// MARK: - Process families

/// A group of processes that belong to the same app / command family (Node.js, Xcode build tools, simulators, …).
public struct ProcessFamily: Identifiable, Sendable, Hashable {
    public let id: String
    public let title: String
    public let systemImage: String

    public init(id: String, title: String, systemImage: String) {
        self.id = id
        self.title = title
        self.systemImage = systemImage
    }
}

public struct ProcessGroup: Identifiable, Sendable, Hashable {
    public let family: ProcessFamily
    public let processes: [RunningProcess]

    public var id: String { family.id }
    public var count: Int { processes.count }
    public var totalCPU: Double { processes.reduce(0) { $0 + $1.cpuPercent } }
    public var totalMemoryBytes: Int64 { processes.reduce(0) { $0 + $1.memoryBytes } }
}

/// Classifies running processes into developer-friendly families and aggregates them.
public enum ProcessGrouper {
    public static let otherFamily = ProcessFamily(id: "other", title: "Other", systemImage: "gearshape")
    public static let systemFamily = ProcessFamily(id: "system", title: "macOS System", systemImage: "gearshape.2.fill")
    public static let buildToolsFamily = ProcessFamily(id: "build-tools", title: "Xcode / Build Tools", systemImage: "hammer.fill")
    public static let simulatorsFamily = ProcessFamily(id: "simulators", title: "iOS Simulators", systemImage: "iphone")
    public static let nodeFamily = ProcessFamily(id: "node", title: "Node.js / JavaScript", systemImage: "curlybraces")
    public static let pythonFamily = ProcessFamily(id: "python", title: "Python", systemImage: "terminal.fill")
    public static let jvmFamily = ProcessFamily(id: "jvm", title: "Java / JVM", systemImage: "cup.and.saucer.fill")
    public static let containersFamily = ProcessFamily(id: "containers", title: "Docker / Containers", systemImage: "shippingbox.fill")
    public static let databasesFamily = ProcessFamily(id: "databases", title: "Databases", systemImage: "cylinder.split.1x2.fill")
    public static let browsersFamily = ProcessFamily(id: "browsers", title: "Browsers", systemImage: "safari.fill")
    public static let shellsFamily = ProcessFamily(id: "shells", title: "Shells & Terminals", systemImage: "apple.terminal.fill")

    public static let allFamilies: [ProcessFamily] = [
        buildToolsFamily, simulatorsFamily, nodeFamily, pythonFamily, jvmFamily,
        containersFamily, databasesFamily, browsersFamily, shellsFamily, systemFamily, otherFamily
    ]

    private static let systemNames: Set<String> = [
        "kernel_task", "launchd", "windowserver", "loginwindow", "opendirectoryd",
        "syslogd", "powerd", "configd", "watchdogd", "mds", "mds_stores", "coreservicesd"
    ]

    private static let buildToolNames: Set<String> = [
        "xcode", "xcodebuild", "swift", "swiftc", "swift-frontend", "swift-build", "swift-driver",
        "swiftpm", "swiftpm-testing-helper", "sourcekitservice", "clang", "clang++", "ld", "lldb",
        "actool", "ibtool", "metal", "metallib", "dsymutil", "codesign", "xcode-select", "git",
        "cmake", "ninja", "make", "gradle", "gradlew", "mvn", "kotlinc"
    ]

    private static let nodePrefixes: [String] = [
        "node", "npm", "npx", "pnpm", "yarn", "bun", "deno", "next-server", "vite", "webpack",
        "esbuild", "rollup", "tsc", "tsserver", "nodemon", "eslint", "prettier", "jest", "vitest"
    ]

    private static let pythonPrefixes: [String] = [
        "python", "pip", "pip3", "uvicorn", "gunicorn", "pytest", "jupyter", "ipython"
    ]

    private static let jvmPrefixes: [String] = ["java", "kotlin", "scala", "clojure"]

    private static let containerPrefixes: [String] = [
        "docker", "com.docker", "vpnkit", "qemu-system", "colima", "lima", "containerd", "podman"
    ]

    private static let databasePrefixes: [String] = [
        "postgres", "mysql", "mysqld", "mongod", "mongodb", "redis", "sqlite3",
        "clickhouse", "cassandra", "elasticsearch", "memcached", "influxd"
    ]

    private static let browserKeywords: [String] = [
        "safari", "chrome", "firefox", "arc", "brave", "edge", "opera", "vivaldi", "chromium", "webkit"
    ]

    private static let shellPrefixes: [String] = [
        "zsh", "bash", "fish", "sh", "login", "tmux", "screen", "sshd",
        "terminal", "iterm", "iterm2", "warp", "kitty", "alacritty", "wezterm", "ghostty"
    ]

    /// Classifies one process using its executable name only (not its full path, so project folders named
    /// "node" or "python" cannot misclassify an unrelated app).
    public static func family(for process: RunningProcess) -> ProcessFamily {
        let name = normalizedName(process)
        guard !name.isEmpty else { return otherFamily }

        if systemNames.contains(name) { return systemFamily }

        if name.contains("simulator") || name.hasPrefix("launchd_sim") || name.contains("coresimulator") {
            return simulatorsFamily
        }

        if buildToolNames.contains(name) { return buildToolsFamily }

        if nodePrefixes.contains(where: { name.hasPrefix($0) }) { return nodeFamily }
        if pythonPrefixes.contains(where: { name.hasPrefix($0) }) { return pythonFamily }
        if jvmPrefixes.contains(where: { name.hasPrefix($0) }) { return jvmFamily }
        if containerPrefixes.contains(where: { name.hasPrefix($0) }) { return containersFamily }
        if databasePrefixes.contains(where: { name.hasPrefix($0) }) { return databasesFamily }
        let tokens = Set(name.components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty })
        if browserKeywords.contains(where: { tokens.contains($0) }) { return browsersFamily }
        if shellPrefixes.contains(where: { name == $0 || name.hasPrefix($0 + "-") || name.hasPrefix($0 + ".") }) {
            return shellsFamily
        }
        return otherFamily
    }

    private static func normalizedName(_ process: RunningProcess) -> String {
        var name = process.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if name.isEmpty {
            name = URL(fileURLWithPath: process.path).lastPathComponent.lowercased()
        }
        // "node" and "node " are equivalent; helper apps in the Dock sometimes end with a space.
        name = name.trimmingCharacters(in: .whitespaces)
        // Login shells are reported with a leading dash ("-zsh"); ignore it for classification.
        while name.hasPrefix("-") { name.removeFirst() }
        return name
    }

    /// Groups processes by family. Within a group processes are ordered by CPU, memory and name; groups are
    /// ordered by total CPU, total memory and title.
    public static func groups(from processes: [RunningProcess]) -> [ProcessGroup] {
        var buckets: [String: (family: ProcessFamily, processes: [RunningProcess])] = [:]
        for process in processes {
            let family = family(for: process)
            buckets[family.id, default: (family, [])].processes.append(process)
        }
        return buckets.values
            .map { bucket in
                let sorted = bucket.processes.sorted(by: processOrder)
                return ProcessGroup(family: bucket.family, processes: sorted)
            }
            .sorted { lhs, rhs in
                if lhs.totalCPU != rhs.totalCPU { return lhs.totalCPU > rhs.totalCPU }
                if lhs.totalMemoryBytes != rhs.totalMemoryBytes { return lhs.totalMemoryBytes > rhs.totalMemoryBytes }
                if lhs.count != rhs.count { return lhs.count > rhs.count }
                return lhs.family.title.localizedCaseInsensitiveCompare(rhs.family.title) == .orderedAscending
            }
    }

    private static func processOrder(_ lhs: RunningProcess, _ rhs: RunningProcess) -> Bool {
        if lhs.cpuPercent != rhs.cpuPercent { return lhs.cpuPercent > rhs.cpuPercent }
        if lhs.memoryBytes != rhs.memoryBytes { return lhs.memoryBytes > rhs.memoryBytes }
        return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
    }
}

// MARK: - Parent / child process tree

public struct ProcessTreeItem: Identifiable, Sendable, Hashable {
    public let process: RunningProcess
    public let depth: Int
    public let childCount: Int

    public var id: Int32 { process.pid }
}

/// Builds a parent → child forest from a process snapshot. Orphans and cycles are handled safely: every
/// process appears exactly once, and traversal depth is capped so malformed parent chains cannot loop.
public enum ProcessTree {
    private static let maxDepth = 32

    public static func flatten(_ processes: [RunningProcess]) -> [ProcessTreeItem] {
        var byPID: [Int32: RunningProcess] = [:]
        for process in processes { byPID[process.pid] = process }
        let unique = Array(byPID.values)

        var children: [Int32: [RunningProcess]] = [:]
        var roots: [RunningProcess] = []
        for process in unique {
            if process.parentPID != process.pid, let parent = byPID[process.parentPID] {
                children[parent.pid, default: []].append(process)
            } else {
                roots.append(process)
            }
        }

        var items: [ProcessTreeItem] = []
        var visited = Set<Int32>()

        func visit(_ process: RunningProcess, depth: Int) {
            guard !visited.contains(process.pid), depth < maxDepth else { return }
            visited.insert(process.pid)
            let kids = (children[process.pid] ?? []).sorted(by: order)
            items.append(ProcessTreeItem(process: process, depth: depth, childCount: kids.count))
            for child in kids { visit(child, depth: depth + 1) }
        }

        for root in roots.sorted(by: order) { visit(root, depth: 0) }
        // Processes stuck in a parent cycle have no root; present them as top-level entries so nothing is hidden.
        for process in unique.sorted(by: order) where !visited.contains(process.pid) {
            visit(process, depth: 0)
        }
        return items
    }

    /// Filters a flattened tree by removing the descendants of collapsed processes.
    public static func visibleItems(_ items: [ProcessTreeItem], collapsed: Set<Int32>) -> [ProcessTreeItem] {
        var result: [ProcessTreeItem] = []
        var hiddenBelowDepth: Int?
        for item in items {
            if let hidden = hiddenBelowDepth {
                if item.depth > hidden { continue }
                hiddenBelowDepth = nil
            }
            result.append(item)
            if collapsed.contains(item.process.pid), item.childCount > 0 {
                hiddenBelowDepth = item.depth
            }
        }
        return result
    }

    private static func order(_ lhs: RunningProcess, _ rhs: RunningProcess) -> Bool {
        if lhs.cpuPercent != rhs.cpuPercent { return lhs.cpuPercent > rhs.cpuPercent }
        if lhs.memoryBytes != rhs.memoryBytes { return lhs.memoryBytes > rhs.memoryBytes }
        return lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
    }
}

// MARK: - Per-process metric history

public struct ProcessMetricPoint: Identifiable, Sendable, Hashable {
    public let timestamp: Date
    public let cpuPercent: Double
    public let memoryBytes: Int64

    public var id: Date { timestamp }

    public init(timestamp: Date, cpuPercent: Double, memoryBytes: Int64) {
        self.timestamp = timestamp
        self.cpuPercent = cpuPercent
        self.memoryBytes = memoryBytes
    }
}

/// Keeps a small rolling CPU/memory history per PID, fed by the regular process scans.
/// Dead PIDs are pruned on every record so memory stays bounded by the live process count.
public struct ProcessHistory: Sendable {
    public let maxPoints: Int
    private var storage: [Int32: [ProcessMetricPoint]] = [:]

    public init(maxPoints: Int = 24) {
        self.maxPoints = max(1, maxPoints)
    }

    public mutating func record(processes: [RunningProcess], at timestamp: Date = Date()) {
        let active = Set(processes.map(\.pid))
        storage = storage.filter { active.contains($0.key) }
        for process in processes {
            var points = storage[process.pid] ?? []
            let point = ProcessMetricPoint(timestamp: timestamp, cpuPercent: process.cpuPercent, memoryBytes: process.memoryBytes)
            if let last = points.last, last.timestamp == timestamp {
                points[points.count - 1] = point
            } else {
                points.append(point)
            }
            if points.count > maxPoints {
                points.removeFirst(points.count - maxPoints)
            }
            storage[process.pid] = points
        }
    }

    public func points(for pid: Int32) -> [ProcessMetricPoint] {
        storage[pid] ?? []
    }

    public var snapshot: [Int32: [ProcessMetricPoint]] { storage }

    public var trackedProcessCount: Int { storage.count }
}
