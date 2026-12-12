import Testing

@testable import Wormhole

/// The folder picker's recent folders (`app_state/recent_folders.rs`): every folder a terminal is in counts from the first
/// look at the windows, which the app takes when its first window opens, not when the picker is first used.
struct FolderVisitsTests {
    @Test func aTerminalsFolderIsAVisitTheFirstTimeItIsSeenAndEachTimeItChanges() {
        var visits = FolderVisits()
        let first = visits.take([(1, "~/code"), (2, nil)], recorded: true)
        #expect(first.visits == ["~/code"], "the folder a restored terminal starts in counts")
        #expect(visits.take([(1, "~/code"), (2, nil)], recorded: true).visits.isEmpty)
        let moved = visits.take([(1, "~/code/src"), (2, "~/notes")], recorded: true)
        #expect(moved.visits == ["~/code/src", "~/notes"])
    }

    @Test func aWindowOpenedLaterIsCountedFromItsFirstFolder() {
        var visits = FolderVisits()
        _ = visits.take([(1, "~/code")], recorded: true)
        #expect(visits.take([(1, "~/code"), (7, "~/work")], recorded: true).visits == ["~/work"])
    }

    @Test func withTheFlagOffNothingIsRecordedAndTheListIsForgottenOnce() {
        var visits = FolderVisits()
        // No terminal in a folder yet: nothing to forget.
        #expect(!visits.take([(7, nil)], recorded: false).forget)
        #expect(visits.take([(1, "~/code")], recorded: false) == FolderVisits.Outcome(visits: [], forget: true))
        #expect(visits.take([(1, "~/code")], recorded: false) == FolderVisits.Outcome(), "forgotten once, not at every look")
        // Back on: the folder the terminal is in counts again.
        #expect(visits.take([(1, "~/code")], recorded: true).visits == ["~/code"])
    }
}
