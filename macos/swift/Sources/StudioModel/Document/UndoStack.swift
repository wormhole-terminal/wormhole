// Every change to the theme, to undo and redo; kept across a save. A step is how the theme stood after the change and what
// the change was, which is what the Edit menu and the toolbar's buttons name.

import Foundation

struct UndoStack<State: Equatable>: Equatable {
    struct Step: Equatable {
        let label: String
        let state: State
        var at: Date
    }

    /// Changes of the same thing closer together than this are one step: a drag of a slider or in the colour panel.
    private static var drag: TimeInterval { 0.6 }

    private var steps: [Step]
    private var cursor = 0

    init(start: State) { steps = [Step(label: "", state: start, at: .distantPast)] }

    /// How many steps undo, and redo, can take (the control line's `state`).
    var undoDepth: Int { cursor }
    var redoDepth: Int { steps.count - 1 - cursor }
    /// What undo would take back, and what redo would do again.
    var undoLabel: String? { undoDepth > 0 ? steps[cursor].label : nil }
    var redoLabel: String? { redoDepth > 0 ? steps[cursor + 1].label : nil }

    /// Records a change. `merging` folds it into the step before when that is the same change going on.
    mutating func record(_ label: String, _ state: State, merging: Bool = false, at now: Date = Date()) {
        guard state != steps[cursor].state else { return }
        steps.removeSubrange((cursor + 1)...)
        let step = Step(label: label, state: state, at: now)
        if merging, cursor > 0, steps[cursor].label == label, now.timeIntervalSince(steps[cursor].at) < Self.drag {
            steps[cursor] = step
        } else {
            steps.append(step)
            cursor += 1
        }
    }

    mutating func undo() -> State? {
        guard undoDepth > 0 else { return nil }
        cursor -= 1
        return steps[cursor].state
    }

    mutating func redo() -> State? {
        guard redoDepth > 0 else { return nil }
        cursor += 1
        return steps[cursor].state
    }
}
