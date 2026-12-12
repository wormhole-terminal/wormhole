// The profiles Settings can make and delete (core's `ProfileList` behind `profiles.json`): the choices the New profile
// sheet copies from, and which one Wormhole is in.

public struct ProfileChoice: Sendable, Equatable, Identifiable {
    public let id: String
    public let name: String
    public let isDefault: Bool
    public let isActive: Bool
    /// "Delete Work? Its terminals, notes, tasks and settings are removed, …" and "A copy of Work", in the catalogs' words.
    public let deleteQuestion: String
    public let copyLabel: String

    public init(
        id: String, name: String, isDefault: Bool = false, isActive: Bool = false, deleteQuestion: String = "",
        copyLabel: String = ""
    ) {
        (self.id, self.name, self.isDefault, self.isActive) = (id, name, isDefault, isActive)
        (self.deleteQuestion, self.copyLabel) = (deleteQuestion, copyLabel)
    }
}
