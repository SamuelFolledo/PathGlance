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

extension PathLines {
    /// The colours PATH's map gives its lines.
    static func color(_ code: String) -> Color {
        switch code {
        case "NWK-WTC": return .red
        case "JSQ-33": return .orange
        case "HOB-33": return Theme.Colors.brand
        case "HOB-WTC": return .green
        default: return .gray
        }
    }
}

extension Issue {
    /// When PATH last said something about it: the time today, else the day too.
    func latestTime(now: Date) -> String {
        let date = updates.last?.date ?? startedAt
        return PathTime.ymd(of: date) == PathTime.ymd(of: now) ? CompactTimes.clockWithPeriod(date) : PathFormat.dayTime(date)
    }

    /// The issue as a banner: its title, PATH's latest words, and when they came.
    func banner(now: Date) -> IssueBannerItem {
        IssueBannerItem(id: id, symbol: kind.symbolName, color: kind.color, title: title,
                        subtitle: updates.last?.body ?? "",
                        time: latestTime(now: now))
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
            RailUpdate(update: update, isNewest: update.id == updates.last?.id && isActive, isFirst: index == 0, isLast: index == newest.count - 1)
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
        case ask(id: String, title: String, points: [String], confirm: String, mutes: Bool)
    }

    /// Muting is explained first, since it hides things. Unmuting just happens, except
    /// for elevator notices, which start muted for a reason.
    func muteStep(isMuted: Bool) -> MuteStep {
        if isMuted {
            guard self == .elevator else { return .unmute }
            return .ask(id: "unmute-elevator", title: "Unmute elevator and escalator notices?", points: [
                "PATH posts these often, and several are usually open at once.",
                "Each will count on the Issues badge, show as a banner on Trains and put a warning sign on the lock screen widgets.",
            ], confirm: "Unmute", mutes: false)
        }
        return .ask(id: "mute-issues", title: "Mute \(pluralTitle.lowercased())?", points: [
            "Issues of this kind will still be listed in the Issues tab.",
            "They will no longer count on the Issues badge or show as banners on Trains.",
            "They will no longer show on the lock screen widgets." + (self == .delay ? " That includes the warning signs for late trains." : ""),
            "Unmute here or in Settings, under Muted issues.",
        ], confirm: "Mute", mutes: true)
    }
}

extension AppModel {
    /// Mutes or unmutes a kind of issue (`IssueKind.muteStep`).
    func toggleMute(_ kind: IssueKind) {
        switch kind.muteStep(isMuted: mutedKinds.contains(kind)) {
        case .unmute:
            setMuted(kind, false)
        case .ask(let id, let title, let points, let confirm, let mutes):
            ask(Guide(id: id, title: title, points: points, confirm: confirm) { self.setMuted(kind, mutes) })
        }
    }
}
