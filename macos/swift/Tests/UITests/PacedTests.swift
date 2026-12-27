import XCTest

@testable import DesignSystem

@MainActor
final class PacedTests: XCTestCase {
    /// A drag: the control shows each step, the owner hears the first, few in between, and always the last.
    func testTheOwnerHearsTheFirstAndTheLastStep() async throws {
        let paced = Paced<Double>()
        var heard: [Double] = []
        for step in 1...20 {
            paced.offer(Double(step)) { heard.append($0) }
            XCTAssertEqual(paced.held, Double(step))
            try await Task.sleep(for: .milliseconds(5))
        }
        for _ in 0..<100 where paced.held != nil { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertNil(paced.held, "at rest the owner's value shows")
        XCTAssertEqual(heard.first, 1)
        XCTAssertEqual(heard.last, 20)
        XCTAssertLessThan(heard.count, 10)
    }

    /// Going back to where the drag began is a step like any other, told to the closure of the latest offer.
    func testTheLatestClosureIsTheOneTold() async throws {
        let paced = Paced<Double>()
        var heard: [String] = []
        paced.offer(1) { heard.append("a\($0)") }
        try await Task.sleep(for: .milliseconds(5))
        paced.offer(0) { heard.append("b\($0)") }
        for _ in 0..<100 where paced.held != nil { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertEqual(heard, ["a1.0", "b0.0"])
    }
}
