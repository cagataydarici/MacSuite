import XCTest
@testable import MacSuiteCore

final class DuplicateFinderTests: XCTestCase {
    private let fileManager = FileManager.default

    private func makeHome() throws -> URL {
        let home = fileManager.temporaryDirectory.appendingPathComponent("MacSuiteDupes-\(UUID().uuidString)", isDirectory: true)
        try fileManager.createDirectory(at: home, withIntermediateDirectories: true)
        return home
    }

    func testFindsExactDuplicatesDifferentNamesAndSkipsSizeMismatch() throws {
        let root = try makeHome()
        defer { try? fileManager.removeItem(at: root) }

        let payload = Data(repeating: 0x41, count: 8192)
        try fileManager.createDirectory(at: root.appendingPathComponent("a"), withIntermediateDirectories: true)
        try fileManager.createDirectory(at: root.appendingPathComponent("b"), withIntermediateDirectories: true)
        let first = root.appendingPathComponent("a/rapor.txt")
        let second = root.appendingPathComponent("b/kopya-rapor.txt")
        try payload.write(to: first)
        try payload.write(to: second)
        // Aynı boyut, farklı içerik → eşleşmemeli
        try Data(repeating: 0x42, count: 8192).write(to: root.appendingPathComponent("a/farkli.txt"))
        // Eşik altı aynı dosyalar → taranmamalı
        try Data(repeating: 0x43, count: 512).write(to: root.appendingPathComponent("a/kucuk.txt"))
        try Data(repeating: 0x43, count: 512).write(to: root.appendingPathComponent("b/kucuk-kopya.txt"))
        // Sembolik bağlantı → taranmamalı
        try fileManager.createSymbolicLink(
            at: root.appendingPathComponent("b/link.txt"),
            withDestinationURL: first
        )

        let result = DuplicateFinder().scan(
            roots: [root],
            options: DuplicateScanOptions(minimumFileSize: 1024)
        )

        XCTAssertFalse(result.isCancelled)
        XCTAssertEqual(result.groups.count, 1)
        let group = try XCTUnwrap(result.groups.first)
        XCTAssertEqual(group.files.count, 2)
        XCTAssertEqual(Set(group.files.map(\.name)), ["rapor.txt", "kopya-rapor.txt"])
        XCTAssertEqual(group.duplicateCount, 1)
        XCTAssertEqual(group.bytesPerFile, 8192)
        XCTAssertGreaterThan(group.reclaimableBytes, 0)
        XCTAssertTrue(group.files.allSatisfy { !$0.isHardLinkCopy })
        XCTAssertEqual(result.duplicateFileCount, 1)
        XCTAssertGreaterThanOrEqual(result.filesScanned, 4)
    }

    func testDetectsHardLinksAndDoesNotCountThemAsReclaimableCopies() throws {
        let root = try makeHome()
        defer { try? fileManager.removeItem(at: root) }

        let content = Data(repeating: 0x5A, count: 16384)
        let original = root.appendingPathComponent("original.bin")
        let hardLink = root.appendingPathComponent("hardlink.bin")
        let copy = root.appendingPathComponent("copy.bin")
        try content.write(to: original)
        try content.write(to: copy)
        // Sabit bağlantı: aynı inode, ek disk alanı yok
        XCTAssertEqual(link(original.path, hardLink.path), 0)

        let result = DuplicateFinder().scan(
            roots: [root],
            options: DuplicateScanOptions(minimumFileSize: 1024)
        )

        XCTAssertEqual(result.groups.count, 1)
        let group = try XCTUnwrap(result.groups.first)
        XCTAssertEqual(group.files.count, 3)
        XCTAssertEqual(group.hardLinkCount, 1)
        XCTAssertEqual(group.duplicateCount, 1, "Hard link ek kopya sayılmamalı")

        // original.bin ve hardlink.bin aynı inode'u paylaşır: biri normal, diğeri hard link kopyası işaretlenmeli.
        let linkedPair = group.files.filter { $0.name == "original.bin" || $0.name == "hardlink.bin" }
        XCTAssertEqual(linkedPair.count, 2)
        let hardLinkCopy = try XCTUnwrap(linkedPair.first { $0.isHardLinkCopy })
        let normalCopy = try XCTUnwrap(linkedPair.first { !$0.isHardLinkCopy })
        let copyFile = try XCTUnwrap(group.files.first { $0.name == "copy.bin" })
        XCTAssertFalse(copyFile.isHardLinkCopy)
        XCTAssertEqual(group.reclaimableBytes, max(copyFile.allocatedBytes, normalCopy.allocatedBytes))

        // Trash: hard link kopyası reddedilmeli, normal kopya taşınmalı.
        var calls: [URL] = []
        let trash = DuplicateTrasher(trashMover: { url in
            calls.append(url)
            return nil
        })
        let outcome = trash.moveToTrash([hardLinkCopy, copyFile])
        XCTAssertEqual(outcome.movedPaths, [copyFile.path])
        XCTAssertEqual(outcome.failures.count, 1)
        XCTAssertTrue(outcome.failures[0].message.contains("Sabit bağlantı"))
        XCTAssertEqual(calls, [URL(fileURLWithPath: copyFile.path)])
    }

    func testHardLinkOnlyGroupIsNotListed() throws {
        let root = try makeHome()
        defer { try? fileManager.removeItem(at: root) }

        let original = root.appendingPathComponent("tek.bin")
        let hardLink = root.appendingPathComponent("tek-link.bin")
        try Data(repeating: 0x7A, count: 4096).write(to: original)
        XCTAssertEqual(link(original.path, hardLink.path), 0)

        let result = DuplicateFinder().scan(
            roots: [root],
            options: DuplicateScanOptions(minimumFileSize: 1024)
        )
        XCTAssertTrue(result.groups.isEmpty, "Yalnızca hard linklerden oluşan grup ek alan kazandırmaz")
    }

    func testCancellationReturnsEmptyCancelledResult() throws {
        let root = try makeHome()
        defer { try? fileManager.removeItem(at: root) }
        let payload = Data(repeating: 0x31, count: 2048)
        try payload.write(to: root.appendingPathComponent("x1.bin"))
        try payload.write(to: root.appendingPathComponent("x2.bin"))

        let result = DuplicateFinder().scan(
            roots: [root],
            options: DuplicateScanOptions(minimumFileSize: 1024),
            isCancelled: { true }
        )
        XCTAssertTrue(result.isCancelled)
        XCTAssertTrue(result.groups.isEmpty)
    }

    func testTrasherRejectsSymlinkAndMissingFiles() throws {
        let root = try makeHome()
        defer { try? fileManager.removeItem(at: root) }

        let target = root.appendingPathComponent("target.txt")
        try Data("hedef".utf8).write(to: target)
        let linkURL = root.appendingPathComponent("link.txt")
        try fileManager.createSymbolicLink(at: linkURL, withDestinationURL: target)

        let fake = DuplicateFile(path: linkURL.path, bytes: 4, allocatedBytes: 4096, modifiedAt: nil, isHardLinkCopy: false)
        let missing = DuplicateFile(path: root.appendingPathComponent("yok.txt").path, bytes: 4, allocatedBytes: 4096, modifiedAt: nil, isHardLinkCopy: false)
        let trash = DuplicateTrasher(trashMover: { _ in nil })

        let outcome = trash.moveToTrash([fake, missing])
        XCTAssertTrue(outcome.movedPaths.isEmpty)
        XCTAssertEqual(outcome.failures.count, 2)
        XCTAssertTrue(outcome.failures[0].message.contains("sembolik bağlantı"))
        XCTAssertEqual(outcome.movedBytes, 0)
    }
}
