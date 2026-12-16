import CoreGraphics
import Foundation

/// A row dragged up or down a list by its handle: where it wants to be, the order that
/// makes, and how far the row is drawn from the place the layout has given it.
enum ReorderDrag {
    /// The place the finger has carried the row to: its place when the drag began plus
    /// a row for every row's height travelled, kept inside the list.
    static func wanted(
        start: Int,
        translation: CGFloat,
        rowHeight: CGFloat,
        count: Int
    ) -> Int {
        min(max(start + Int((translation / rowHeight).rounded()), 0), count - 1)
    }

    /// `order` with `item` at place `wanted`, or `nil` when it is there already or is
    /// not in the list.
    static func moved<Item: Equatable>(_ order: [Item], _ item: Item, to wanted: Int) -> [Item]? {
        guard let current = order.firstIndex(of: item), wanted != current, order.indices.contains(wanted) else { return nil }
        var changed = order
        changed.remove(at: current)
        changed.insert(item, at: wanted)
        return changed
    }

    /// How far a dragged row is drawn from where the layout put it. The row has already
    /// moved `index - start` places in the layout; the rest of the finger's travel is
    /// made up here.
    static func offset(
        translation: CGFloat,
        index: Int,
        start: Int,
        rowHeight: CGFloat
    ) -> CGFloat {
        translation - CGFloat(index - start) * rowHeight
    }

    /// `order` with `item` one place up (-1) or down (1): what VoiceOver's "Move up" and
    /// "Move down" do. `nil` at the list's end, or when the item is not in it.
    static func stepped<Item: Equatable>(_ order: [Item], _ item: Item, by step: Int) -> [Item]? {
        guard let current = order.firstIndex(of: item), order.indices.contains(
            current + step
        ) else { return nil }
        var changed = order
        changed.swapAt(current, current + step)
        return changed
    }
}
