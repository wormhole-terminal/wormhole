// The first page's fields and the draft the page edits. The record is core's (`profiles.json` through
// `ProfileList::edit`) and goes back whole, the parts no page shows included (name, letter, colour, folders); a text field
// applies when it loses focus or takes Return (`profile_form.rs`). What core refuses, it says in a sentence the page
// shows, and nothing changes.

import Observation

public struct ProfileForm: Sendable, Equatable {
    public struct Login: Sendable, Equatable {
        public var agent: String
        public var name: String
        public var placeholder: String
        public var dir: String

        public init(agent: String, name: String, placeholder: String, dir: String) {
            (self.agent, self.name, self.placeholder, self.dir) = (agent, name, placeholder, dir)
        }
    }

    public var id: String
    public var name: String
    public var avatar: String
    /// A group colour's key (`blue`).
    public var color: String
    public var startDir: String
    public var folders: [String]
    /// `NAME=value`, one per line.
    public var env: String
    public var gitName: String
    public var gitEmail: String
    public var logins: [Login]

    public init(
        id: String, name: String, avatar: String = "", color: String = "blue", startDir: String = "", folders: [String] = [],
        env: String = "", gitName: String = "", gitEmail: String = "", logins: [Login] = []
    ) {
        (self.id, self.name, self.avatar, self.color, self.startDir) = (id, name, avatar, color, startDir)
        (self.folders, self.env, self.gitName, self.gitEmail, self.logins) = (folders, env, gitName, gitEmail, logins)
    }
}

/// The page's copy of the record: edited by the fields, written back by `commit`.
@MainActor @Observable
public final class ProfileDraft {
    public var form: ProfileForm?
    /// Why the last edit was refused; nil after one that stuck.
    public private(set) var problem: String?
    @ObservationIgnored private let host: any SettingsHost

    public init(host: any SettingsHost) {
        self.host = host
        reload()
    }

    /// Reads the record again: the window opened.
    public func reload() { form = host.profileForm() }

    /// Writes the fields; core's sentence stays when it refuses, and the fields keep what was typed.
    public func commit() {
        guard let form else { return }
        problem = host.saveProfile(form)
        if problem == nil { reload() }
    }
}
