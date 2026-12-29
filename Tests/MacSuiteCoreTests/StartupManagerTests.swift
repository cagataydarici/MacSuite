import XCTest
@testable import MacSuiteCore

final class StartupManagerTests: XCTestCase {
    private let fileManager = FileManager.default

    private func makeHome() -> URL {
        fileManager.temporaryDirectory.appendingPathComponent("MacSuiteStartup-\(UUID().uuidString)", isDirectory: true)
    }

    private func makePlist(
        at url: URL,
        label: String,
        program: String?,
        runAtLoad: Bool = true,
        keepAlive: Bool = false
    ) throws {
        try fileManager.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        var dictionary: [String: Any] = ["Label": label, "RunAtLoad": runAtLoad, "KeepAlive": keepAlive]
        if let program { dictionary["Program"] = program }
        let data = try PropertyListSerialization.data(fromPropertyList: dictionary, format: .xml, options: 0)
        try data.write(to: url)
    }

    func testScanFindsUserAgentsAndDisabledCopies() throws {
        let home = makeHome()
        defer { try? fileManager.removeItem(at: home) }
        let manager = StartupManager(home: home)

        let active = manager.userAgentsDirectory.appendingPathComponent("com.example.demo.plist")
        try makePlist(at: active, label: "com.example.demo", program: "/bin/sleep", runAtLoad: true, keepAlive: true)
        let missing = manager.userAgentsDirectory.appendingPathComponent("com.example.missing.plist")
        try makePlist(at: missing, label: "com.example.missing", program: "/nonexistent/binary-xyz")
        let disabled = manager.disabledDirectory.appendingPathComponent("com.example.off.plist")
        try makePlist(at: disabled, label: "com.example.off", program: "/bin/sleep")

        let result = manager.scan(includeLibrary: false, includeBTM: false, includeSystem: false)
        XCTAssertEqual(result.items.count, 3)
        XCTAssertEqual(result.enabledUserAgentCount, 2)
        XCTAssertEqual(result.userManagedCount, 3)

        let demo = try XCTUnwrap(result.items.first { $0.label == "com.example.demo" })
        XCTAssertEqual(demo.kind, .userAgent)
        XCTAssertTrue(demo.isEnabled)
        XCTAssertTrue(demo.runAtLoad)
        XCTAssertTrue(demo.keepAlive)
        XCTAssertEqual(demo.control, .userToggleable)
        XCTAssertFalse(demo.risk.isWarning, "/bin/sleep Apple imzalı olmalı")
        XCTAssertNotNil(demo.publisher)

        let missingItem = try XCTUnwrap(result.items.first { $0.label == "com.example.missing" })
        XCTAssertEqual(missingItem.risk, .missingProgram)

        let off = try XCTUnwrap(result.items.first { $0.label == "com.example.off" })
        XCTAssertFalse(off.isEnabled)
        XCTAssertEqual(off.isLoaded, false)
        XCTAssertEqual(off.control, .userToggleable)
    }

    func testSetEnabledMovesPlistAndCallsLaunchctl() throws {
        let home = makeHome()
        defer { try? fileManager.removeItem(at: home) }
        var calls: [[String]] = []
        let manager = StartupManager(home: home, launchctlRunner: { arguments in
            calls.append(arguments)
            return true
        })
        let active = manager.userAgentsDirectory.appendingPathComponent("com.example.toggle.plist")
        try makePlist(at: active, label: "com.example.toggle", program: "/bin/sleep")
        let item = try XCTUnwrap(manager.scan(includeLibrary: false, includeBTM: false, includeSystem: false).items.first)

        try manager.setEnabled(item, enabled: false)
        XCTAssertFalse(fileManager.fileExists(atPath: active.path))
        let moved = manager.disabledDirectory.appendingPathComponent("com.example.toggle.plist")
        XCTAssertTrue(fileManager.fileExists(atPath: moved.path))
        XCTAssertEqual(calls.last?.first, "bootout")
        XCTAssertEqual(calls.last?.count, 3)

        let disabledItem = try XCTUnwrap(manager.scan(includeLibrary: false, includeBTM: false, includeSystem: false).items.first)
        XCTAssertFalse(disabledItem.isEnabled)

        try manager.setEnabled(disabledItem, enabled: true)
        XCTAssertTrue(fileManager.fileExists(atPath: active.path))
        XCTAssertFalse(fileManager.fileExists(atPath: moved.path))
        XCTAssertEqual(calls.last?.first, "bootstrap")

        let systemLike = StartupItem(
            id: "global:test",
            label: "com.example.global",
            name: "com.example.global",
            path: "/Library/LaunchAgents/com.example.global.plist",
            program: "/bin/sleep",
            kind: .globalAgent,
            publisher: nil,
            isEnabled: true,
            isLoaded: nil,
            runAtLoad: false,
            keepAlive: false,
            control: .adminRequired,
            risk: .ok,
            detail: nil
        )
        XCTAssertThrowsError(try manager.setEnabled(systemLike, enabled: false)) { error in
            XCTAssertEqual(error as? StartupActionError, .notToggleable("com.example.global"))
        }
    }

    func testScanDetectsUnsignedBinary() throws {
        let home = makeHome()
        defer { try? fileManager.removeItem(at: home) }
        let manager = StartupManager(home: home)
        // Kopyalanmış imzasız bir betik/dosya: codesign ile imza bulunmamalı
        let fakeProgram = home.appendingPathComponent("fake-tool")
        try fileManager.createDirectory(at: home, withIntermediateDirectories: true)
        try Data("#!/bin/sh\necho hi\n".utf8).write(to: fakeProgram)
        try fileManager.setAttributes([.posixPermissions: 0o755], ofItemAtPath: fakeProgram.path)
        let plist = manager.userAgentsDirectory.appendingPathComponent("com.example.unsigned.plist")
        try makePlist(at: plist, label: "com.example.unsigned", program: fakeProgram.path)

        let result = manager.scan(includeLibrary: false, includeBTM: false, includeSystem: false)
        let item = try XCTUnwrap(result.items.first { $0.label == "com.example.unsigned" })
        XCTAssertEqual(item.risk, .unsigned)
    }

    func testLaunchctlListParser() {
        let output = "PID\tStatus\tLabel\n-\t0\tcom.apple.SafariHistoryServiceAgent\n640\t0\tcom.apple.progressd\n-\t78\tcom.example.helper\n"
        let labels = StartupManager.parseLaunchctlList(output)
        XCTAssertEqual(labels, ["com.apple.SafariHistoryServiceAgent", "com.apple.progressd", "com.example.helper"])
    }

    func testBTMParserFiltersLegacyAndDeveloperRecords() {
        let output = """
        ========================
         Records for UID -2 : XXXX
        ========================

         Items:

         #1:
                         UUID: 04CA
                         Name: Google LLC
               Developer Name: Google LLC
                         Type: developer (0x20)
                    Disposition: [disabled, allowed, visible, not notified] (0x2)
                   Identifier: Google LLC
                          URL: (null)

         #2:
                         UUID: 4A97
                         Name: ChromeRemoteDesktopHost
               Developer Name: Google LLC
                         Type: legacy daemon (0x10010)
                    Disposition: [enabled, allowed, visible, notified] (0xb)
                   Identifier: 16.org.chromium.chromoting.broker
                          URL: file:///Library/LaunchDaemons/org.chromium.chromoting.broker.plist

         #3:
                         UUID: 9999
                         Name: MyLoginHelper
               Developer Name: Acme Inc
                         Type: app (0x2)
                    Disposition: [disabled, allowed, visible, not notified] (0x2)
                   Identifier: 2.com.acme.helper
                          URL: file:///Applications/MyHelper.app/
        """
        let items = StartupManager.parseBTMItems(output)
        XCTAssertEqual(items.count, 1)
        let item = items[0]
        XCTAssertEqual(item.name, "MyLoginHelper")
        XCTAssertEqual(item.kind, .backgroundItem)
        XCTAssertEqual(item.control, .managedInSystemSettings)
        XCTAssertEqual(item.publisher, "Acme Inc")
        XCTAssertFalse(item.isEnabled)
        XCTAssertEqual(item.path, "/Applications/MyHelper.app")
    }
}
