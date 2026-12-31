import XCTest
@testable import MacSuiteCore

final class ProcessGroupingTests: XCTestCase {
    private func process(
        pid: Int32,
        parent: Int32 = 1,
        name: String,
        path: String = "",
        cpu: Double = 0,
        memory: Int64 = 1_000,
        user: String = "tester"
    ) -> RunningProcess {
        RunningProcess(
            pid: pid,
            parentPID: parent,
            name: name,
            path: path,
            user: user,
            uid: 501,
            threads: 1,
            cpuPercent: cpu,
            memoryBytes: memory,
            startTime: nil,
            state: "Running",
            protectionReason: nil
        )
    }

    func testFamilyClassification() {
        let cases: [(String, String, String)] = [
            ("node", "", "node"),
            ("node-gyp", "", "node"),
            ("Google Chrome Helper", "/Applications/Google Chrome.app/Contents/Frameworks/Google Chrome Helper.app/Contents/MacOS/Google Chrome Helper", "browsers"),
            ("com.apple.WebKit.WebContent", "", "browsers"),
            ("swift-frontend", "", "build-tools"),
            ("xcodebuild", "", "build-tools"),
            ("Simulator", "", "simulators"),
            ("launchd_sim", "", "simulators"),
            ("python3.11", "", "python"),
            ("java", "", "jvm"),
            ("com.docker.backend", "", "containers"),
            ("postgres", "", "databases"),
            ("redis-server", "", "databases"),
            ("zsh", "", "shells"),
            ("-zsh", "", "shells"),
            ("kernel_task", "", "system"),
            ("RandomApp", "/Users/dev/node/RandomApp", "other"),
            ("SearchIndexer", "", "other")
        ]
        for (name, path, expected) in cases {
            let family = ProcessGrouper.family(for: process(pid: 1, name: name, path: path))
            XCTAssertEqual(family.id, expected, "\(name) → \(family.id), expected \(expected)")
        }
    }

    func testGroupsAggregateAndSortByTotalCPU() {
        let processes = [
            process(pid: 1, name: "node", cpu: 10, memory: 100),
            process(pid: 2, name: "node", cpu: 20, memory: 200),
            process(pid: 3, name: "xcodebuild", cpu: 25, memory: 50),
            process(pid: 4, name: "swift-frontend", cpu: 30, memory: 50),
            process(pid: 5, name: "RandomApp", cpu: 100, memory: 10)
        ]
        let groups = ProcessGrouper.groups(from: processes)
        XCTAssertEqual(groups.map(\.id), ["other", "build-tools", "node"])
        XCTAssertEqual(groups[0].count, 1)
        XCTAssertEqual(groups[0].totalCPU, 100, accuracy: 0.001)
        XCTAssertEqual(groups[1].count, 2)
        XCTAssertEqual(groups[1].totalCPU, 55, accuracy: 0.001)
        XCTAssertEqual(groups[1].totalMemoryBytes, 100)
        XCTAssertEqual(groups[2].processes.map(\.pid), [2, 1], "Processes inside a group are sorted by CPU")
        XCTAssertEqual(groups[2].totalCPU, 30, accuracy: 0.001)
        XCTAssertTrue(ProcessGrouper.groups(from: []).isEmpty)
    }

    func testTreeFlattenDepthOrderAndOrphans() {
        let processes = [
            process(pid: 10, parent: 0, name: "launchd", cpu: 0),
            process(pid: 20, parent: 10, name: "app", cpu: 2),
            process(pid: 30, parent: 20, name: "helperA", cpu: 5),
            process(pid: 40, parent: 20, name: "helperB", cpu: 50),
            process(pid: 50, parent: 999, name: "orphan", cpu: 1),
            process(pid: 60, parent: 70, name: "cycleA", cpu: 3),
            process(pid: 70, parent: 60, name: "cycleB", cpu: 4)
        ]
        let items = ProcessTree.flatten(processes)
        XCTAssertEqual(items.count, processes.count, "Every process must appear exactly once")
        XCTAssertEqual(Set(items.map(\.process.pid)).count, processes.count)

        let byPID = Dictionary(uniqueKeysWithValues: items.map { ($0.process.pid, $0) })
        XCTAssertEqual(byPID[10]?.depth, 0)
        XCTAssertEqual(byPID[20]?.depth, 1)
        XCTAssertEqual(byPID[40]?.depth, 2)
        XCTAssertEqual(byPID[30]?.depth, 2)
        XCTAssertEqual(byPID[50]?.depth, 0)
        // A parent cycle has no natural root: one member starts at depth 0 and the other hangs below it.
        XCTAssertEqual(min(byPID[60]?.depth ?? -1, byPID[70]?.depth ?? -1), 0)
        XCTAssertEqual(max(byPID[60]?.depth ?? -1, byPID[70]?.depth ?? -1), 1)
        XCTAssertEqual(byPID[20]?.childCount, 2)
        XCTAssertEqual(byPID[10]?.childCount, 1)
        XCTAssertEqual(byPID[30]?.childCount, 0)

        let order = items.map(\.process.pid)
        XCTAssertLessThan(order.firstIndex(of: 50)!, order.firstIndex(of: 10)!, "Roots are ordered by CPU")
        XCTAssertLessThan(order.firstIndex(of: 40)!, order.firstIndex(of: 30)!, "Children are ordered by CPU")
        XCTAssertLessThan(order.firstIndex(of: 10)!, order.firstIndex(of: 20)!)
        XCTAssertLessThan(order.firstIndex(of: 20)!, order.firstIndex(of: 30)!)
    }

    func testTreeVisibleItemsRespectCollapsedParents() {
        let processes = [
            process(pid: 10, parent: 0, name: "launchd", cpu: 0),
            process(pid: 20, parent: 10, name: "app", cpu: 2),
            process(pid: 30, parent: 20, name: "helperA", cpu: 5),
            process(pid: 40, parent: 20, name: "helperB", cpu: 50),
            process(pid: 50, parent: 0, name: "otherRoot", cpu: 1)
        ]
        let flat = ProcessTree.flatten(processes)

        let allVisible = ProcessTree.visibleItems(flat, collapsed: [])
        XCTAssertEqual(allVisible.count, flat.count)

        let collapseApp = ProcessTree.visibleItems(flat, collapsed: [20])
        XCTAssertEqual(Set(collapseApp.map(\.process.pid)), [10, 20, 50])
        XCTAssertTrue(collapseApp.contains { $0.process.pid == 50 }, "Collapsing one branch must not hide sibling roots")

        let collapseRoot = ProcessTree.visibleItems(flat, collapsed: [10])
        XCTAssertEqual(Set(collapseRoot.map(\.process.pid)), [10, 50])

        let collapseLeaf = ProcessTree.visibleItems(flat, collapsed: [30])
        XCTAssertEqual(Set(collapseLeaf.map(\.process.pid)), [10, 20, 30, 40, 50], "Collapsing a leaf changes nothing")
    }

    func testProcessHistoryRecordsPrunesAndCaps() {
        var history = ProcessHistory(maxPoints: 3)
        let start = Date(timeIntervalSince1970: 1_000)
        history.record(processes: [
            process(pid: 1, name: "node", cpu: 10, memory: 100),
            process(pid: 2, name: "node", cpu: 20, memory: 200)
        ], at: start)
        history.record(processes: [
            process(pid: 1, name: "node", cpu: 15, memory: 150),
            process(pid: 3, name: "swift", cpu: 5, memory: 50)
        ], at: start.addingTimeInterval(5))

        XCTAssertTrue(history.points(for: 2).isEmpty, "Dead PIDs are pruned on every record")
        XCTAssertEqual(history.trackedProcessCount, 2)
        XCTAssertEqual(history.points(for: 1).map(\.cpuPercent), [10, 15])

        for index in 0..<5 {
            history.record(
                processes: [process(pid: 1, name: "node", cpu: Double(index), memory: 100)],
                at: start.addingTimeInterval(Double(index + 2) * 5)
            )
        }
        XCTAssertEqual(history.points(for: 1).count, 3, "History is capped at maxPoints")
        XCTAssertEqual(history.points(for: 1).map(\.cpuPercent), [2, 3, 4])
        XCTAssertEqual(history.snapshot.count, 1)
    }
}
