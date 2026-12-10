import AuxModel
import XCTest

@testable import AuxBridge

@MainActor
final class LicensesTests: XCTestCase {
    func testTheBundledListLoadsThroughTheListsOwnReader() throws {
        let list = try AuxBridge.makeLicenseSource().load()
        XCTAssertGreaterThan(list.packages.count, 100)
        let serde = try XCTUnwrap(list.packages.first { $0.name == "serde" })
        XCTAssertFalse(list.texts(of: serde).isEmpty)
        XCTAssertTrue(list.search("serde").contains { list.packages[$0].name == "serde" })
        XCTAssertTrue(list.packages.contains { $0.kind == .font })
    }
}
