import Foundation

/// The Timeline look's rail beside one child of the list: in which line colours it runs
/// from the child's top down to its middle (where a train's dot, or a route note's line,
/// stands), and from there down to its bottom. `nil` is no rail on that half.
///
/// - **A day's rail starts at its first train and stops at its last** (the owner,
///   2026-12-14: "no line above the first, none below the last"): nothing runs above the
///   first train or route note after a day's heading, nor below the last before the next
///   day's heading or the list's end. A day's heading and an empty day's note have none.
/// - **A route note is where the service changes**, so its upper half is in the colours
///   of the service before it and its lower half in the colours of the one after
///   (`Slot.lines`): the half-and-half rail of the combined service runs all the way down
///   to the note's line, and starts again under it. Between two trains with no note
///   (Exchange Place, whose trains take turns between two lines) each train's rail is in
///   its own colours, and the colour changes where one row ends.
struct TimelineRail: Equatable, Sendable {
    /// The colours from the child's top to its middle, or `nil` for no rail there. An
    /// empty list is a service with no line known: the rail is grey.
    var above: [PathLine]?
    /// The colours from the child's middle to its bottom, or `nil` for no rail there.
    var below: [PathLine]?

    /// No rail at all: a day's heading, an empty day's note, an hour's heading.
    static let none = TimelineRail(above: nil, below: nil)

    /// The rail of every child of `slots`, in order: one for each.
    static func rails(_ slots: [TrainList.Slot]) -> [TimelineRail] {
        func isOnRail(_ index: Int) -> Bool {
            guard slots.indices.contains(index) else { return false }
            switch slots[index].kind {
            case .train, .trainDivider: return true
            case .dayDivider, .noTrains, .hour: return false
            }
        }
        return slots.indices.map { index in
            guard isOnRail(index) else { return .none }
            let slot = slots[index]
            let hasAbove = isOnRail(index - 1), hasBelow = isOnRail(index + 1)
            let upper: [PathLine]
            if case .trainDivider = slot.kind {
                // The service until here runs on down to the note's line.
                upper = slots[index - (hasAbove ? 1 : 0)].lines
            } else {
                upper = slot.lines
            }
            return TimelineRail(above: hasAbove ? upper : nil, below: hasBelow ? slot.lines : nil)
        }
    }
}
