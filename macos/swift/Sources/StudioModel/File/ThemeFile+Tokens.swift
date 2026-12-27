// A token's value in a file, by name. In a pair a value at the top is both versions'; one set while a version is shown is that
// version's alone, and the other keeps what it had.

import Foundation

extension ThemeFile {
    /// The value the file sets itself for `token` while `version` is edited: the version's, else the top's.
    public func own(_ token: String, in version: String? = nil) -> String? {
        let path = TokenPath(token)
        return versionIndex(version).flatMap { layer(at: $0).value(of: path) } ?? layer(at: nil).value(of: path)
    }

    /// Sets (or with `nil` removes) the value for `version`.
    public mutating func set(_ token: String, _ value: String?, version: String? = nil) {
        let path = TokenPath(token)
        var top = layer(at: nil)
        guard let index = versionIndex(version) else {
            top.set(path, value)
            return store(top, at: nil)
        }
        var target = layer(at: index)
        if let shared = top[path] {
            // A style keeps its bold and italic in the version too.
            if target[path] == nil { target[path] = shared }
            if value == nil {
                for other in versions.indices where other != index {
                    var layer = layer(at: other)
                    if layer[path] == nil { layer[path] = shared; store(layer, at: other) }
                }
                top = layer(at: nil)
                top[path] = nil
                store(top, at: nil)
            }
        }
        target.set(path, value)
        store(target, at: index)
    }

    func versionIndex(_ version: String?) -> Int? { version.flatMap { versions.firstIndex(of: $0) } }

    /// The tokens whose own value differs between two files (for "primary, git.branch +2" in Versions).
    public static func changedTokens(_ old: ThemeFile, _ new: ThemeFile, among names: [String]) -> [String] {
        let shown = new.versions.first
        return names.filter { old.own($0, in: shown) != new.own($0, in: shown) }
    }
}
