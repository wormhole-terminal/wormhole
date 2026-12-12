import Foundation
import PanelModel
import WormholeBindings
import XCTest

@testable import FilesBridge

/// The backends against the real Rust core: real folders, a real database and a data folder of this run's own.
final class RealBackendTests: XCTestCase {
    private var temp: URL!

    /// The library refuses to run on anything but a folder named Wormhole-swift*.
    private static let dataFolder = NSTemporaryDirectory() + "Wormhole-swift-files-test-\(getpid())"

    override class func setUp() { setenv("WORMHOLE_DATA_DIR", dataFolder, 1) }

    override class func tearDown() { try? FileManager.default.removeItem(atPath: dataFolder) }

    override func setUpWithError() throws {
        temp = FileManager.default.temporaryDirectory.appendingPathComponent("wh-files-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: temp, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws { try? FileManager.default.removeItem(at: temp) }

    private func backends() throws -> PanelBackends { try FilesBridge.makeBackends(profile: "default") }

    private func write(_ text: String, _ path: String) throws {
        let url = temp.appendingPathComponent(path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try text.write(to: url, atomically: true, encoding: .utf8)
    }

    private func firstWake(of stream: AsyncStream<Void>, within seconds: Double) async -> Bool {
        await withTaskGroup(of: Bool.self) { group in
            group.addTask { for await _ in stream { return true }; return false }
            group.addTask { try? await Task.sleep(for: .seconds(seconds)); return false }
            let first = await group.next() ?? false
            group.cancelAll()
            return first
        }
    }

    func testTheFilesTabListsReadsAndRenamesARealFolderAndRefusesALinkOut() async throws {
        let backends = try backends()
        let files = backends.files
        let outside = temp.appendingPathComponent("outside")
        try write("secret", "outside/secret.txt")
        try write("fn main() {}", "root/src/main.rs")
        try write("x", "root/b.txt")
        try FileManager.default.createSymbolicLink(at: temp.appendingPathComponent("root/jump"), withDestinationURL: outside)
        let root = temp.appendingPathComponent("root").path

        guard case let .success(listed) = await files.list("", in: root) else { return XCTFail("lists") }
        XCTAssertEqual(listed.entries.map(\.name), ["src", "b.txt", "jump"])
        XCTAssertEqual(listed.entries.map(\.kind), [.folder, .file, .link])
        if case .success = await files.list("jump", in: root) { XCTFail("a link is not a folder to enter") }
        guard case .failure(.gone) = await files.list("nothing", in: root) else { return XCTFail("gone") }

        let content = await files.read("src/main.rs", in: root)
        XCTAssertEqual(content, .text("fn main() {}", size: 12, truncated: false))
        let leak = await files.read("jump/secret.txt", in: root)
        XCTAssertEqual(leak, .unavailable(.outside))

        guard case .success = await files.rename("b.txt", to: "c.txt", in: root) else { return XCTFail("renames") }
        guard case .failure(.exists) = await files.rename("c.txt", to: "jump", in: root) else { return XCTFail("exists") }
        guard case .failure(.name) = await files.rename("c.txt", to: "a/b", in: root) else { return XCTFail("name") }
        guard case .failure(.gone) = await files.rename("jump/secret.txt", to: "mine", in: root) else { return XCTFail("link") }
        XCTAssertTrue(FileManager.default.fileExists(atPath: outside.appendingPathComponent("secret.txt").path))
    }

    func testUsageReportsAreKeptAndWakeTheTab() async throws {
        let backends = try backends()
        let usage = backends.usage
        let stream = usage.changes()
        let json = #"{"rate_limits": {"five_hour": {"used_percentage": 25.0, "resets_at": 1800002040}}}"#
        XCTAssertTrue(usage.recordStatusLine(json, now: Date(timeIntervalSince1970: 1_800_000_000)))
        let woke = await firstWake(of: stream, within: 5)
        XCTAssertTrue(woke)
        let reports = await usage.reports()
        XCTAssertEqual(reports.first?.agent, "claude")
        XCTAssertEqual(reports.first?.limits, [PlanLimit(label: "5-hour limit", used: 25, resetsAt: 1_800_002_040)])
        XCTAssertFalse(usage.recordStatusLine("{}"), "no limits, no report")
    }
}
