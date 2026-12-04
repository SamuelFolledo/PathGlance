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

/// Which banner of a stack shows when the banners change.
enum BannerPaging {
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
