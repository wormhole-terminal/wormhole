// A data folder's first launch, over the core's flag for it (`FirstRun`): whether it is still to come, and that it happened.

import Foundation
import WormholeBindings

public struct FirstLaunch {
    private let run: FirstRun

    public init(dataDir: URL) throws { run = try FirstRun(agentHome: nil, dataDir: dataDir.path) }

    /// Nothing was saved from this folder yet, and its start animation has not played.
    public var isFirst: Bool { run.shouldShow(savedWindows: 0) }

    /// The start animation played: it does not play by itself again.
    public func seen() { try? run.finish() }
}
