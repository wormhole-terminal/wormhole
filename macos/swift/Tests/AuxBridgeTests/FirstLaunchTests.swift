import XCTest

@testable import AuxBridge

final class FirstLaunchTests: XCTestCase {
    func testADataFoldersFirstLaunchIsFirstUntilItIsSeen() throws {
        let scratch = try Scratch()
        defer { scratch.remove() }
        XCTAssertTrue(try FirstLaunch(dataDir: scratch.data).isFirst)
        try FirstLaunch(dataDir: scratch.data).seen()
        XCTAssertFalse(try FirstLaunch(dataDir: scratch.data).isFirst, "the next launch of the folder reads it as seen")
    }
}
