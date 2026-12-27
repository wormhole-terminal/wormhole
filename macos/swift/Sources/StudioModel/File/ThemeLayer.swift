// One layer of a theme file: the top (shared by every version) or one entry of `variants`. Reads and writes a
// token's own value as typed (`#7aa2f7`, `primary / 15%`, `6`), leaving every other key as it was.

import Foundation

struct ThemeLayer {
    var fields: [String: JSONValue]
    /// The layer is of a file of the new format: its keys are spelled as `StudioKeys` says.
    var v1 = false

    /// The value as the file holds it: a syntax key may be a style with its bold and italic.
    subscript(path: TokenPath) -> JSONValue? {
        get {
            let (section, key) = path.location(v1: v1)
            return section == "terminal.ansi" ? fields["terminal"]?.object?["ansi"]?.object?[key] : fields[section]?.object?[key]
        }
        set {
            let (section, key) = path.location(v1: v1)
            if section == "terminal.ansi" {
                update("terminal") { terminal in
                    var ansi = terminal["ansi"]?.object ?? [:]
                    ansi[key] = newValue
                    terminal["ansi"] = ansi.isEmpty ? nil : .object(ansi)
                }
            } else {
                update(section) { $0[key] = newValue }
            }
        }
    }

    func value(of path: TokenPath) -> String? {
        switch self[path] {
        case .string(let text)?: text
        case .number(let number)?: JSONValue.number(number).pretty().trimmingCharacters(in: .newlines)
        case .object(let style)?: style["color"]?.string
        default: nil
        }
    }

    /// Sets the value, or removes it with `nil`; an emptied section goes with it, a syntax key keeps its bold and italic.
    mutating func set(_ path: TokenPath, _ value: String?) {
        if case .object(var style)? = self[path], case .syntax = path {
            style["color"] = value.map(JSONValue.string)
            self[path] = style.isEmpty ? nil : .object(style)
        } else if case .metric = path {
            self[path] = value.flatMap { Double($0.replacingOccurrences(of: "px", with: "").trimmingCharacters(in: .whitespaces)) }.map(JSONValue.number)
        } else {
            self[path] = value.map(JSONValue.string)
        }
    }

    private mutating func update(_ section: String, _ change: (inout [String: JSONValue]) -> Void) {
        var object = fields[section]?.object ?? [:]
        change(&object)
        fields[section] = object.isEmpty ? nil : .object(object)
    }
}
