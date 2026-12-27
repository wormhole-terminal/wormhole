import Dispatch
import Observation
import Testing

@testable import Wormhole

@MainActor
struct MenuObservationTests {
    @Observable final class Window {
        var selection = 0
    }

    @Test func onlyTheLatestWindowCanRefreshTheMenu() async {
        let observation = MenuObservation()
        let a = Window(), b = Window()
        var updates: [String] = []
        func watch(_ window: Window, name: String) {
            _ = observation.track { window.selection } onChange: { updates.append(name) }
        }

        watch(a, name: "old")
        a.selection += 1  // Already queued when focus changes.
        for _ in 0..<20 {
            watch(a, name: "a")
            watch(b, name: "b")
        }
        a.selection += 1
        b.selection += 1
        await withCheckedContinuation { done in DispatchQueue.main.async { done.resume() } }
        #expect(updates == ["b"])
    }
}
