import PanelModel
import WormholeBindings
import WorkspaceModel
import XCTest

@testable import FilesBridge

/// The records Rust sends, canned, as the values the panel draws: no Rust runs here.
final class MappingTests: XCTestCase {
    func testADirectoryKeepsTheRealNameAndTheDrawnLabel() {
        let record = DirectoryRecord(
            entries: [
                EntryRecord(name: "evil\nname", label: "evil\u{FFFD}name", kind: .file),
                EntryRecord(name: "src", label: "src", kind: .folder),
                EntryRecord(name: "jump", label: "jump", kind: .link),
            ], more: 3, atLeast: true)
        let directory = Directory(record)
        XCTAssertEqual(directory.entries.map(\.name), ["evil\nname", "src", "jump"])
        XCTAssertEqual(directory.entries[0].label, "evil\u{FFFD}name")
        XCTAssertEqual(directory.entries.map(\.kind), [.file, .folder, .link])
        XCTAssertEqual(directory.entries[2].isFolder, false, "a link never opens")
        XCTAssertEqual(directory.more, 3)
        XCTAssertTrue(directory.atLeast)
    }

    func testFileContentAndFailuresMapOneToOne() {
        XCTAssertEqual(FileContent(.text(text: "a", size: 9, truncated: true)), .text("a", size: 9, truncated: true))
        XCTAssertEqual(FileContent(.binary(size: 5)), .binary(size: 5))
        XCTAssertEqual(FileContent(.image(bytes: Data([1, 2]), size: 2)), .image(Data([1, 2]), size: 2))
        XCTAssertEqual(FileContent(.unavailable(problem: .outside)), .unavailable(.outside))
        XCTAssertEqual(DirectoryFailure(FilesFailure.Denied), .denied)
        XCTAssertEqual(PanelModel.RenameFailure(WormholeBindings.RenameFailure.Exists), .exists)
        XCTAssertEqual(PanelModel.RenameFailure(CocoaError(.fileNoSuchFile)), .other, "anything unknown is 'other'")
    }

    func testUsageRecordsBecomeReports() {
        let report = UsageReport(
            UsageReportRecord(
                agent: "claude", name: "Claude", monogram: "CC", logo: AgentLogoRecord(paths: ["M0 0h24v24H0z"], evenOdd: true),
                limits: [PlanLimitRecord(label: "5-hour limit", used: 25, resetsAt: 1_800_002_040)],
                responseTokens: nil, updated: 1_800_000_000))
        XCTAssertEqual(report.limits, [PlanLimit(label: "5-hour limit", used: 25, resetsAt: 1_800_002_040)])
        XCTAssertEqual(report.limits[0].shown(now: 1_800_000_000).words, "25% \u{b7} resets 34m")
        XCTAssertEqual(report.name, "Claude")
        XCTAssertEqual(report.logo, AgentLogoShape(paths: ["M0 0h24v24H0z"], evenOdd: true), "the registry's drawing comes through, no colour")
    }
}
