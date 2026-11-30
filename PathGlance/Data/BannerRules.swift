import Foundation

/// A banner put away with its X: the day it was done, and the newest update the issue
/// had at the time.
struct BannerDismissal: Codable, Equatable, Sendable {
    /// `yyyymmdd`, as `PathTime.ymd` writes it.
    var day: Int
    /// The id of the issue's latest update when the banner was closed. `nil` for a
    /// banner that is not an issue (a holiday note).
    var update: Int?
}

/// When a closed banner stays closed.
enum BannerRules {
    /// Whether an update only tells the reader the issue is over.
    static func saysOver(_ text: String) -> Bool {
        IssueWording.saysOver(text)
    }

    static func saysOver(_ update: IssueUpdate) -> Bool {
        saysOver("\(update.subject) \(update.message)")
    }

    /// Whether a banner closed with `dismissal` is still hidden on `today`.
    ///
    /// It stays away for the rest of the day it was closed. An issue's banner comes back
    /// the same day when PATH posts something new about it, unless the new update only
    /// says the issue is over. A delay the app noticed itself is re-measured every few
    /// minutes, which is not news: it stays closed.
    static func isHidden(_ dismissal: BannerDismissal?, issue: Issue?, today: Int) -> Bool {
        guard let dismissal, dismissal.day == today else { return false }
        guard let issue, !issue.detected, let latest = issue.updates.last, latest.id != dismissal.update else { return true }
        return saysOver(latest)
    }
}
