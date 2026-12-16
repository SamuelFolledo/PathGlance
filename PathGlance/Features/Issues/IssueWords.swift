import SwiftUI

// What the Issues tab and an issue's sheet say and decide, away from their views: the
// colors of a kind and of a line, an issue as a banner, the tags and the rail of its
// sheet, and what muting a kind asks first.

extension IssueKind {
    /// Full color is for the app; the lock screen is monochrome.
    var color: Color {
        switch self {
        case .delay: return .yellow
        case .suspension: return .red
        case .plannedWork: return .orange
        case .elevator: return Theme.Colors.brand
        case .other: return .gray
        }
    }
}

extension PathLine {
    /// The line's own colour, as PATH's map has it (`hex`).
    var color: Color { Color(hex: hex) }
}

extension PathLines {
    /// The colour PATH's map gives the line with this code; grey for a code the app
    /// does not know.
    static func color(_ code: String) -> Color {
        PathLine(rawValue: code)?.color ?? .gray
    }
}

extension IssueStrip {
    /// The lines whose colours the strip's rail and rings are drawn in. Journal Square
    /// – 33rd Street drawn with Hoboken on it is the combined service by way of
    /// Hoboken: both colours, its own first.
    var lines: [PathLine] {
        guard let line = PathLine(rawValue: code) else { return [] }
        let service: PathService = line == .journalSquare33 && stops.contains { $0.station == .hoboken } ? .journalSquare33ViaHoboken : .line(line)
        return service.lines(viewed: line)
    }
}

extension Issue {
    /// When PATH last said something about it: the time today, else the day too.
    func latestTime(now: Date) -> String {
        let date = updates.last?.date ?? startedAt
        return PathTime.ymd(of: date) == PathTime.ymd(of: now) ? CompactTimes.clockWithPeriod(date) : PathFormat.dayTime(date)
    }

    /// The symbol and colour the issue is drawn with, in a banner and on the Issues tab.
    /// They follow its **size** first: an issue PATH's latest words make a big one
    /// (`severity`: trains suspended, not running, bypassing a station, a station
    /// closed) is red, with the filled warning sign unless its kind has a symbol that
    /// already says so (a suspension's). A small issue keeps its kind's symbol and
    /// colour. Until 2026-12-11 only the kind was read, so "Station Closed", whose
    /// subject names no kind, was a grey megaphone.
    var symbolName: String {
        severity == .major && kind != .suspension ? WarningSign.big : kind.symbolName
    }

    var color: Color {
        severity == .major ? .red : kind.color
    }

    /// The tag in the issue's sheet that says what kind it is. An open suspension reads
    /// "Suspended", the banner's own word (`LineStatus.suspendedText`), so a suspended
    /// line is called one thing everywhere; ended, it is the kind's name again.
    var kindTag: String {
        kind == .suspension && isActive ? LineStatus.suspendedText : kind.title
    }

    /// The issue as a banner: its title, PATH's latest words, and when they came.
    func banner(now: Date) -> IssueBannerItem {
        IssueBannerItem(
            id: id,
            symbol: symbolName,
            color: color,
            title: title,
            subtitle: updates.last?.body ?? "",
            time: latestTime(now: now)
        )
    }

    /// The line codes its sheet tags it with: the ones PATH's latest update reports, or
    /// failing those the ones its wording places it on, in alphabetical order.
    var shownLines: [String] {
        (affectedLines.isEmpty ? Array(IssueMatcher.place(of: self).lines) : affectedLines).sorted()
    }

    /// The tag that says whether it is over: "Ended Nov 21 at 4:12 PM", or `nil` while it
    /// is still open.
    var endedText: String? {
        endedAt.map { "Ended \(PathFormat.dayTime($0))" }
    }

    /// One update on the sheet's time rail.
    struct RailUpdate: Equatable, Identifiable {
        let update: IssueUpdate
        /// The filled dot: PATH's latest word on an issue still open.
        let isNewest: Bool
        let isFirst: Bool
        let isLast: Bool
        var id: IssueUpdate.ID { update.id }
    }

    /// Its updates newest first, as PATH's own page lists them.
    var rail: [RailUpdate] {
        let newest = Array(updates.reversed())
        return newest.enumerated().map { index, update in
            RailUpdate(
                update: update,
                isNewest: update.id == updates.last?.id && isActive,
                isFirst: index == 0,
                isLast: index == newest.count - 1
            )
        }
    }
}

extension IssueRelevance {
    /// The tag that says why an issue is shown.
    var tag: String {
        switch self {
        case .station: return "Your station"
        case .line: return "Your line"
        }
    }
}

extension IssueKind {
    /// The button at the foot of an issue's sheet.
    func muteButton(isMuted: Bool) -> (title: String, symbol: String) {
        isMuted ? ("Unmute \(pluralTitle.lowercased())", "bell.fill") : ("Mute issues like this", "bell.slash.fill")
    }

    /// What a tap on a kind's mute does.
    enum MuteStep: Equatable {
        /// Unmuting just happens.
        case unmute
        /// A guide explains it first, then mutes (`mutes`) or unmutes.
        case ask(
            id: String,
            title: String,
            points: [String],
            confirm: String,
            mutes: Bool
        )
    }

    /// What muting this kind does not hide, said plainly in its guide. "Notice" is
    /// whatever PATH posts that names no other kind, a closed station among them.
    var muteLimit: [String] {
        self == .other ? ["Notices are everything PATH posts that is not a delay, a suspension, planned work or an elevator. A big one, such as a station closed or trains bypassing a stop, is never muted."] : []
    }

    /// Muting is explained first, since it hides things. Unmuting just happens, except
    /// for elevator notices, which start muted for a reason.
    func muteStep(isMuted: Bool) -> MuteStep {
        if isMuted {
            guard self == .elevator else { return .unmute }
            return .ask(
                id: "unmute-elevator",
                title: "Unmute elevator and escalator notices?",
                points: [
                    "PATH posts these often, and several are usually open at once.",
                    "Each will count on the Issues badge, show as a banner on Trains and put a warning sign on the lock screen widgets.",
                ],
                confirm: "Unmute",
                mutes: false
            )
        }
        return .ask(
            id: "mute-issues",
            title: "Mute \(pluralTitle.lowercased())?",
            points: [
                "Issues of this kind will still be listed in the Issues tab.",
                "They will no longer count on the Issues badge or show as banners on Trains.",
                "They will no longer show on the lock screen widgets." + (self == .delay ? " That includes the warning signs for late trains." : ""),
            ] + muteLimit + [
                "Unmute here or in Settings, under Muted issues.",
            ],
            confirm: "Mute",
            mutes: true
        )
    }
}

extension AppModel {
    /// Mutes or unmutes a kind of issue (`IssueKind.muteStep`).
    func toggleMute(_ kind: IssueKind) {
        switch kind.muteStep(isMuted: mutedKinds.contains(kind)) {
        case .unmute:
            setMuted(kind, false)
        case .ask(let id, let title, let points, let confirm, let mutes):
            ask(
                Guide(
                    id: id,
                    title: title,
                    points: points,
                    confirm: confirm
                ) { self.setMuted(kind, mutes) }
            )
        }
    }
}
