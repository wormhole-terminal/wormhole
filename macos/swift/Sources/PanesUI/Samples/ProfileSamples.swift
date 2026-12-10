// Sample profiles for previews and snapshots.

import SwiftUI

public enum ProfileSamples {
    public static let profiles: [ProfileChoice] = [
        ProfileChoice(id: "work", name: "Work", letter: "W", colour: .blue, current: true, here: true),
        ProfileChoice(id: "private", name: "Private", letter: "P", colour: .green, current: false, here: false),
    ]
}
