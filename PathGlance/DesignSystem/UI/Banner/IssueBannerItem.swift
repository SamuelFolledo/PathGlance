import SwiftUI

/// What one banner says. Built by the screen that shows it; the banner itself knows
/// nothing about issues.
struct IssueBannerItem: Identifiable, Equatable {
    let id: String
    var symbol: String
    var color: Color
    var title: String
    var subtitle: String
    /// When it was last heard about: "8:40 PM".
    var time: String
}

/// Which banner of a stack shows when the banners change, and the room its dots take.
enum BannerPaging {
    /// From a banner's bottom edge to the top of the dots under it.
    static let dotsGap: CGFloat = 6

    /// The height under the banners that the page dots stand in: the gap and a dot when
    /// there are dots (two banners or more), nothing otherwise. With `reserves`, a
    /// single banner keeps that room too, empty.
    static func dotsRoom(count: Int, reserves: Bool) -> CGFloat {
        count > 1 || (reserves && count == 1) ? dotsGap + PageDotMetrics.dot : 0
    }

    /// A banner was put away: the one after it takes its place, or the one before when
    /// it was the last. `nil` when it was the only one, or is not among them.
    static func page(afterDismissing id: String, in ids: [String]) -> String? {
        guard let at = ids.firstIndex(of: id) else { return nil }
        return ids.indices.contains(at + 1) ? ids[at + 1] : (at > 0 ? ids[at - 1] : nil)
    }

    /// The banners changed under the stack: it stays on its page while that is still
    /// there, and otherwise goes to the first.
    static func page(keeping current: String?, in ids: [String]) -> String? {
        if let current, !ids.contains(current) { return ids.first }
        return current
    }
}
