import CoreGraphics

/// The page dots' numbers, and what a dot is called. 
enum PageDotMetrics {
    /// A dot's width and height, and the gap between two.
    static let dot: CGFloat = 6
    static let spacing: CGFloat = 6
    /// How far above and below a dot its touch reaches: 44 points in all. More below
    /// than above, where the cards' names are. The room below is laid out; the room
    /// above is not.
    static let reachAbove: CGFloat = 14
    static let reachBelow: CGFloat = 24
    /// How far past the first and last dots the touch reaches.
    static let endReach: CGFloat = 16
    static var hitHeight: CGFloat { reachAbove + dot + reachBelow }
    /// From one dot's leading edge to the next one's: the width each dot's touch has.
    static var pitch: CGFloat { dot + spacing }

    /// "Preset 2 of 17, Packed" on the Rectangle's strip: which page a dot goes to.
    static func label(
        noun: String,
        page: Int,
        count: Int,
        names: [String]
    ) -> String {
        let place = "\(noun) \(page + 1) of \(count)"
        guard names.indices.contains(page), !names[page].isEmpty else { return place }
        return "\(place), \(names[page])"
    }

    /// What the dots say as one, where they are not buttons: "Notice 2 of 3".
    static func place(noun: String, index: Int, count: Int) -> String {
        label(
            noun: noun,
            page: index,
            count: count,
            names: []
        )
    }

    /// The room a dot's touch takes at its sides: half the gap to its neighbour, and at
    /// the row's two ends a little past them.
    static func sidePadding(dot: Int, count: Int) -> (leading: CGFloat, trailing: CGFloat) {
        (dot == 0 ? endReach : spacing / 2, dot == count - 1 ? endReach : spacing / 2)
    }
}
