import SwiftUI

/// The strips over a line's list on the Trains tab: which there are, in what order, what
/// each says, and what a tap on one opens.
enum TrainBanners {
    /// The strip over a line's list when the line is suspended or has no live trains.
    static func status(_ status: LineStatus, target: Station, day: Int) -> IssueBannerItem {
        switch status {
        case .suspended:
            return IssueBannerItem(id: "suspended-\(target.rawValue)-\(day)", symbol: "xmark.octagon.fill", color: .red, title: LineStatus.suspendedText,
                                   subtitle: "PATH says trains to \(target.name) are not running. The times below are the schedule.", time: "")
        case .noLive:
            return IssueBannerItem(id: "nolive-\(target.rawValue)-\(day)", symbol: "antenna.radiowaves.left.and.right.slash", color: .orange, title: LineStatus.noLiveText,
                                   subtitle: "PATH's live feed shows no trains to \(target.name) right now. The times below are the schedule.", time: "")
        }
    }

    /// The holiday note of the day on screen. "Thanksgiving: weekend schedule" is a title
    /// and, under it, "Weekend schedule"; a note with no colon is all title.
    static func dayNote(_ note: String, day: Int) -> IssueBannerItem {
        let parts = note.split(separator: ": ", maxSplits: 1).map(String.init)
        return IssueBannerItem(id: "daynote-\(day)", symbol: "calendar.badge.exclamationmark", color: .orange,
                               title: parts.first ?? note, subtitle: parts.count > 1 ? parts[1].prefix(1).uppercased() + parts[1].dropFirst() : "", time: "")
    }

    /// The schedule is old, or the last check for a new one failed.
    static func scheduleWarning(_ warning: String, today: Int) -> IssueBannerItem {
        IssueBannerItem(id: "schedule-old-\(today)", symbol: "clock.badge.exclamationmark", color: .orange,
                        title: "Schedule may be out of date", subtitle: warning, time: "")
    }

    /// The strips in the order they page: the line's status first, then the issues, the
    /// holiday note and the schedule warning. `issues` have had the ones put away today
    /// taken out already (theirs come back when PATH posts something new); the other
    /// three are left out while `isDismissed` says so.
    static func items(issues: [IssueBannerItem], status: IssueBannerItem?, note: IssueBannerItem?, warning: IssueBannerItem?,
                      isDismissed: (String) -> Bool) -> [IssueBannerItem] {
        var items = issues
        if let status, !isDismissed(status.id) { items.insert(status, at: 0) }
        if let note, !isDismissed(note.id) { items.append(note) }
        if let warning, !isDismissed(warning.id) { items.append(warning) }
        return items
    }

    /// What a tap on a strip opens.
    enum Opened: Equatable {
        /// An issue, with why it was shown.
        case issue(Issue, IssueRelevance?)
        /// A strip that is not an issue: its own words.
        case note
    }

    /// A banner was tapped: its issue's details, or the note's. The issue is looked for
    /// among those of the station (`here`), then of the line showing (`onLine`), each
    /// with why it is relevant, and last among every open one, which counts as the line's.
    static func opened(id: String, here: [(issue: Issue, relevance: IssueRelevance)], onLine: [(issue: Issue, relevance: IssueRelevance)],
                       all: [Issue]) -> Opened {
        if let found = here.first(where: { $0.issue.id == id }) ?? onLine.first(where: { $0.issue.id == id }) {
            return .issue(found.issue, found.relevance)
        }
        if let issue = all.first(where: { $0.id == id }) {
            return .issue(issue, .line)
        }
        return .note
    }

    /// What the note's sheet reads at its top: the strip's title and what is under it.
    static func noteText(_ item: IssueBannerItem) -> String {
        item.subtitle.isEmpty ? item.title : "\(item.title): \(item.subtitle)"
    }
}
