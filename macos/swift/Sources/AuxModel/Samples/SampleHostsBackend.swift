// The sample backend of the Session Hosts window.

import Foundation

@MainActor
public final class SampleHostsBackend: HostsBackend {
    public var current = HostsSamples.report
    public private(set) var ended: [String] = []
    public private(set) var forgotten: [String] = []

    public init() {}

    public func report() async -> HostsReport { current }
    public func changes() -> AsyncStream<Void> { AsyncStream { _ in } }

    public func end(_ id: String) async {
        ended.append(id)
        current.cards.removeAll { $0.id == id }
    }

    public func forget(_ id: String) async {
        forgotten.append(id)
        current.cards.removeAll { $0.id == id }
    }
}
