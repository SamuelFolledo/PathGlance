import SwiftUI

/// The banners over a line's list on the Trains tab: which there are, in what order, what
/// each says, and what a tap on one opens. One banner for one thing: an issue has one
/// banner per destination, and a line's status that an issue explains is that issue's banner.
enum TrainBanners {
    /// The app's own banner over a line's list when the line is suspended or has no live
    /// trains. "Suspended" shows like this only when no issue is known to be behind it.
    static func status(_ status: LineStatus, target: Station, day: Int) -> IssueBannerItem {
        switch status {
        case .suspended:
            return IssueBannerItem(
                id: "suspended-\(target.rawValue)-\(day)",
                symbol: "xmark.octagon.fill",
                color: .red,
                title: LineStatus.suspendedText,
                subtitle: "PATH says trains to \(target.name) are not running. The times below are the schedule.",
                time: ""
            )
        case .noLive:
            return IssueBannerItem(
                id: "nolive-\(target.rawValue)-\(day)",
                symbol: "antenna.radiowaves.left.and.right.slash",
                color: .orange,
                title: LineStatus.noLiveText,
                subtitle: "PATH's live feed shows no trains to \(target.name) right now. The times below are the schedule.",
                time: ""
            )
        }
    }

    /// The holiday note of the day on screen. "Thanksgiving: weekend schedule" is a title
    /// and, under it, "Weekend schedule"; a note with no colon is all title.
    static func dayNote(_ note: String, day: Int) -> IssueBannerItem {
        let parts = note.split(separator: ": ", maxSplits: 1).map(String.init)
        return IssueBannerItem(
            id: "daynote-\(day)",
            symbol: "calendar.badge.exclamationmark",
            color: .orange,
            title: parts.first ?? note,
            subtitle: parts.count > 1 ? parts[1].prefix(1).uppercased() + parts[1].dropFirst() : "",
            time: ""
        )
    }

    /// Whether the banners for the day the list is scrolled to (`note`, on `day`) are
    /// the ones the header has at rest, which are today's: only a day's own note tells
    /// two days' banners apart.
    static func isRest(
        note: String?,
        day: Int,
        todayNote: String?,
        today: Int
    ) -> Bool {
        guard let note else { return todayNote == nil }
        return note == todayNote && day == today
    }

    /// The schedule is old, or the last check for a new one failed.
    static func scheduleWarning(_ warning: String, today: Int) -> IssueBannerItem {
        IssueBannerItem(
            id: "schedule-old-\(today)",
            symbol: "clock.badge.exclamationmark",
            color: .orange,
            title: "Schedule may be out of date",
            subtitle: warning,
            time: ""
        )
    }

    /// The banner for a line's status, or `nil` when it is not to show.
    ///
    /// "Suspended" comes from a PATH issue (`suspension`), so the two are one banner:
    /// the issue's own (`shown` are the issue banners not put away today), under the
    /// status's title, symbol and red, with PATH's latest words and their time. It
    /// keeps the issue's id, so a tap opens that issue and the X puts away that issue.
    /// Put away already, there is no banner for the status either: it is the same thing.
    /// "No live trains" is the app's own reading and has no issue behind it.
    static func status(
        _ status: LineStatus,
        target: Station,
        day: Int,
        shown: [IssueBannerItem],
        suspension: Issue?
    ) -> IssueBannerItem? {
        guard status == .suspended, let suspension else { return TrainBanners.status(
            status,
            target: target,
            day: day
        ) }
        guard var item = shown.first(where: { $0.id == suspension.id }) else { return nil }
        let own = TrainBanners.status(status, target: target, day: day)
        item.symbol = own.symbol
        item.color = own.color
        item.title = own.title
        if item.subtitle.isEmpty { item.subtitle = own.subtitle }
        return item
    }

    /// A line's issue banners as every place shows them (the tab, and a train's stops):
    /// the banner of the issue behind a line's "Suspended" carries the status's title,
    /// symbol and red, in its own place among the others. This is the one place an
    /// issue's banner is renamed; everywhere else a banner has the issue's own title,
    /// which is PATH's subject line.
    static func issues(
        _ shown: [IssueBannerItem],
        status: LineStatus?,
        target: Station?,
        day: Int,
        suspension: Issue?
    ) -> [IssueBannerItem] {
        guard status == .suspended, let target, let suspension,
              let renamed = TrainBanners.status(
                  .suspended,
                  target: target,
                  day: day,
                  shown: shown,
                  suspension: suspension
              ) else { return shown }
        return shown.map { $0.id == renamed.id ? renamed : $0 }
    }

    /// The banners in the order they page: the line's status first, then the issues, the
    /// holiday note and the schedule warning. `issues` have had the ones put away today
    /// taken out already (theirs come back when PATH posts something new); the other
    /// three are left out while `isDismissed` says so, unless the status is an issue's
    /// own banner (`status(_:target:day:shown:suspension:)`). No id shows twice: an
    /// issue the status stands for is not listed again, and neither is anything else.
    static func items(
        issues: [IssueBannerItem],
        status: IssueBannerItem?,
        note: IssueBannerItem?,
        warning: IssueBannerItem?,
        isDismissed: (String) -> Bool
    ) -> [IssueBannerItem] {
        var items: [IssueBannerItem] = []
        if let status, issues.contains(
            where: { $0.id == status.id }
        ) || !isDismissed(status.id) { items.append(status) }
        items += issues
        if let note, !isDismissed(note.id) { items.append(note) }
        if let warning, !isDismissed(warning.id) { items.append(warning) }
        var seen = Set<String>()
        return items.filter { seen.insert($0.id).inserted }
    }

    /// What a tap on a banner opens.
    enum Opened: Equatable {
        /// An issue, with why it was shown.
        case issue(Issue, IssueRelevance?)
        /// A banner that is not an issue: a sheet of its own (`note`).
        case note
    }

    /// A banner was tapped: its issue's details, or the note's. The issue is looked for
    /// among those of the station (`here`), then of the line showing (`onLine`), each
    /// with why it is relevant, and last among every open one, which counts as the line's.
    static func opened(
        id: String,
        here: [(issue: Issue, relevance: IssueRelevance)],
        onLine: [(issue: Issue, relevance: IssueRelevance)],
        all: [Issue]
    ) -> Opened {
        let found = here.first { $0.issue.id == id } ?? onLine.first { $0.issue.id == id }
        if let found {
            return .issue(found.issue, found.relevance)
        }
        if let issue = all.first(where: { $0.id == id }) {
            return .issue(issue, .line)
        }
        return .note
    }

    /// What the note's sheet reads at its top: the banner's title and what is under it.
    static func noteText(_ item: IssueBannerItem) -> String {
        item.subtitle.isEmpty ? item.title : "\(item.title): \(item.subtitle)"
    }

    /// The sheet a banner that is not an issue opens: its title, the banner's own words,
    /// and what they mean.
    struct Note: Equatable {
        var title: String
        /// The banner's words, in bold at the top.
        var text: String
        /// Why the banner is there and what makes it go. Empty when there is nothing to add.
        var detail: String
    }

    /// The sheet for a banner, told by the banner's id (`status`, `dayNote` and
    /// `scheduleWarning` make them). Each banner has a sheet of its own. Until 2026-12-05
    /// every one of them opened the holiday note's, titled "Holiday schedule".
    static func note(_ item: IssueBannerItem) -> Note {
        if item.id.hasPrefix("suspended-") {
            return Note(
                title: LineStatus.suspendedText,
                text: item.subtitle,
                detail: "PATH has posted an issue that says this line is suspended, and its live feed lists no train for it from your station. The schedule's times stay in the list, greyed, so you can see what would be running. This goes when PATH's issue ends or a live train for the line appears. PATH's own words are on the Issues tab."
            )
        }
        if item.id.hasPrefix("nolive-") {
            return Note(
                title: LineStatus.noLiveText,
                text: item.subtitle,
                detail: "This is the app's reading, not something PATH has said. The schedule has trains due soon, and for four minutes or more PATH's live feed has listed none for this line while it lists other trains at your station. The line may have stopped, or the feed may only be missing them. The schedule's times stay in the list, greyed. This goes as soon as the feed lists a train for the line."
            )
        }
        if item.id.hasPrefix("schedule-old-") {
            return Note(
                title: item.title,
                text: item.subtitle,
                detail: "PATH changes its schedule without notice, so the app checks for a new one by itself when it is opened. To check now, open Settings from the Widget tab and choose Update schedule now."
            )
        }
        if item.id.hasPrefix("daynote-") {
            return Note(
                title: "Holiday schedule",
                text: noteText(item),
                detail: "PATH runs a different schedule on some holidays and does not always publish which. The app works it out from the live trains on the day and remembers it for next year."
            )
        }
        return Note(
            title: item.title,
            text: item.subtitle.isEmpty ? item.title : item.subtitle,
            detail: ""
        )
    }
}
