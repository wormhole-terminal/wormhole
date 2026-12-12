// What the window lists in the palette besides the keymap: the shells a new terminal can run (core's
// `terminal::shells::ShellChoice`).

import Foundation

/// A shell besides the default one (which the plain New terminal opens): what a "New terminal: fish" row starts.
public struct PaletteShell: Sendable, Equatable {
    public var key: String
    public var name: String
    /// What it runs as a line ("/opt/homebrew/bin/fish -l").
    public var commandLine: String

    public init(key: String, name: String, commandLine: String) { (self.key, self.name, self.commandLine) = (key, name, commandLine) }
}
