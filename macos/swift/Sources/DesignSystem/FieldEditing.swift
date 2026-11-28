// A field that opens with its whole text selected, so typing replaces it (a name being renamed, a new group's name).
// A field asked for the keys gets its editor a turn of the main loop later, or several when its view was only just made,
// so "select all" sent at once went to whatever had the keys then: the terminal, which has its own Select All. This waits
// for a field's editor and tells only that.

import AppKit

@MainActor
public enum FieldEditing {
    /// Selects the whole text of the field that is taking the keys, once its editor has them; gives up after `tries` turns
    /// of the main loop.
    public static func selectAll(tries: Int = 20) {
        DispatchQueue.main.async {
            if let editor = editor() {
                editor.selectAll(nil)
            } else if tries > 0 {
                selectAll(tries: tries - 1)
            }
        }
    }

    /// The field editor that has the keys: the key window's, or where no window is key (a test instance behind the
    /// person's windows) the one window's whose first responder is one.
    private static func editor() -> NSTextView? {
        func editor(of window: NSWindow) -> NSTextView? {
            guard let text = window.firstResponder as? NSTextView, text.isFieldEditor else { return nil }
            return text
        }
        if let key = NSApp.keyWindow { return editor(of: key) }
        return NSApp.windows.lazy.compactMap(editor).first
    }
}
