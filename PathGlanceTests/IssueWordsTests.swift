import Foundation
import SwiftUI
import Testing
@testable import PathGlance

// What the Issues tab and an issue's sheet say, away from their views: `PathFormat`,
// the words in `IssueWords.swift`, the archive's days and a tab's count (`IssueBoard`).

private let now = Fixture.date("2026-11-24 16:30")

/// The system writes a narrow space before "PM" in a date with its time; a plain one here.
private func plain(_ text: String?) -> String? {
    text?.replacingOccurrences(of: "\u{202F}", with: " ")
}

private func update(
    _ id: Int,
    _ text: String,
    _ message: String = "JSQ-33 delayed."
) -> IssueUpdate {
    IssueUpdate(
        id: id,
        date: Fixture.date(text),
        subject: "PATHAlert: Signal Problem",
        message: message
    )
}

private func issue(
    _ id: String = "i",
    kind: IssueKind = .delay,
    updates: [IssueUpdate] = [],
    started: String = "2026-11-24 16:12",
    ended: String? = nil,
    lines: [String] = []
) -> PathGlance.Issue {
    PathGlance.Issue(
        id: id,
        kind: kind,
        title: "Signal Problem",
        updates: updates,
        startedAt: Fixture.date(started),
        endedAt: ended.map(Fixture.date),
        affectedLines: lines
    )
}

@Suite("Dates as the app writes them")
struct PathFormatTests {
    @Test(
        arguments: [("2026-11-24 00:00", "Today"), ("2026-11-24 23:59", "Today"), ("2026-11-25 00:00", "Tomorrow"),
        ("2026-11-23 23:59", "Yesterday"), ("2026-11-26 09:00", "Thu, Nov 26"), ("2026-11-21 09:00", "Sat, Nov 21")]
    )
    func aDayNearTodayIsNamedForIt(text: String, reads: String) {
        #expect(PathFormat.relativeDay(Fixture.date(text), now: now) == reads)
    }

    @Test func aDayIsCountedOnPathsClockNotInHours() {
        // Half past eleven at night: thirty-one minutes later is tomorrow.
        let late = Fixture.date("2026-11-24 23:30")
        #expect(PathFormat.relativeDay(Fixture.date("2026-11-25 00:01"), now: late) == "Tomorrow")
        #expect(PathFormat.relativeDay(Fixture.date("2026-11-24 00:01"), now: late) == "Today")
    }

    @Test func anIssuesSpanSaysTheDayOnlyWhenItNeedsTo() {
        #expect(plain(PathFormat.span(issue())) == "Since Nov 24 at 4:12 PM", "Still open")
        #expect(
            PathFormat.span(issue(ended: "2026-11-24 18:13")) == "4:12 PM – 6:13 PM",
            "Begun and ended on one day"
        )
        #expect(
            plain(
                PathFormat.span(issue(ended: "2026-11-25 01:05"))
            ) == "Nov 24 at 4:12 PM – Nov 25 at 1:05 AM",
            "Over midnight both say their day"
        )
    }

    @Test func anUpdatesDayIsOnTheRailOnlyWhenItIsNotTodays() {
        #expect(PathFormat.railDay(Fixture.date("2026-11-24 09:00"), now: now) == nil)
        #expect(PathFormat.railDay(Fixture.date("2026-11-23 09:00"), now: now) == "Yesterday")
        #expect(PathFormat.railDay(Fixture.date("2026-11-20 09:00"), now: now) == "Fri, Nov 20")
    }
}

@Suite("What an issue says")
struct IssueWordsTests {
    @Test func aBannerCarriesPathsLatestWordsAndWhenTheyCame() {
        let open = issue(
            "signal",
            updates: [update(1, "2026-11-24 16:12", "JSQ-33 delayed."), update(
                2,
                "2026-11-24 16:20",
                "04:20 PM: Crews on site."
            )]
        )
        let banner = open.banner(now: now)
        #expect(
            banner.id == "signal" && banner.title == "Signal Problem" && banner.symbol == IssueKind.delay.symbolName
        )
        #expect(
            banner.subtitle == "Crews on site." && banner.time == "4:20 PM",
            "The latest update, without PATH's own time in front"
        )
        #expect(banner.color == IssueKind.delay.color)
    }

    @Test func theTimeOfTheLatestWordSaysItsDayWhenItIsNotTodays() {
        #expect(
            plain(
                issue(updates: [update(1, "2026-11-23 22:05")]).latestTime(now: now)
            ) == "Nov 23 at 10:05 PM"
        )
        #expect(
            issue(updates: [], started: "2026-11-24 08:00").latestTime(now: now) == "8:00 AM",
            "With no update, when it began"
        )
        #expect(issue(updates: []).banner(now: now).subtitle.isEmpty)
    }

    @Test func everyKindAndLineHasAColorOfItsOwn() {
        let kinds = IssueKind.allCases.map(\.color)
        #expect(Set(kinds.map { "\($0)" }).count == IssueKind.allCases.count)
        #expect(
            IssueKind.suspension.color == .red && IssueKind.delay.color == .yellow,
            "Red is kept for trains that do not run"
        )
        let lines = PathLines.stations.keys.map(PathLines.color)
        #expect(
            Set(lines.map { "\($0)" }).count == PathLines.stations.count,
            "Each line its map color"
        )
        #expect(PathLines.color("XYZ") == .gray, "A code the app does not know is grey")
    }

    @Test func theSheetTagsTheLinesPathReportsOrFailingThoseTheOnesItNames() {
        #expect(
            issue(lines: ["NWK-WTC", "JSQ-33"]).shownLines == ["JSQ-33", "NWK-WTC"],
            "In alphabetical order"
        )
        let named = issue(
            updates: [update(1, "2026-11-24 16:12", "HOB-WTC trains are leaving from track 2.")]
        )
        #expect(named.shownLines == ["HOB-WTC"])
        #expect(
            issue(
                updates: [update(1, "2026-11-24 16:12", "The customer service line is closed.")]
            ).shownLines.isEmpty
        )
    }

    @Test func theSheetSaysWhenItEnded() {
        #expect(issue().endedText == nil)
        #expect(plain(issue(ended: "2026-11-24 18:13").endedText) == "Ended Nov 24 at 6:13 PM")
    }

    @Test func theRailIsNewestFirstAndOnlyAnOpenIssuesNewestIsFilled() {
        let updates = [update(
            1,
            "2026-11-24 16:12"
        ), update(2, "2026-11-24 16:20"), update(3, "2026-11-24 16:25")]
        let open = issue(updates: updates).rail
        #expect(open.map(\.id) == [3, 2, 1])
        #expect(open.map(\.isNewest) == [true, false, false])
        #expect(
            open.map(
                \.isFirst
            ) == [true, false, false] && open.map(\.isLast) == [false, false, true]
        )
        let ended = issue(updates: updates, ended: "2026-11-24 18:13").rail
        #expect(ended.allSatisfy { !$0.isNewest }, "Once it has ended no update stands out")
        let single = issue(updates: [updates[0]]).rail
        #expect(single.count == 1 && single[0].isFirst && single[0].isLast && single[0].isNewest)
        #expect(issue().rail.isEmpty)
    }

    @Test func whyAnIssueIsShownIsATag() {
        #expect(
            IssueRelevance.station.tag == "Your station" && IssueRelevance.line.tag == "Your line"
        )
    }

    @Test func theMuteButtonNamesWhatItWillDo() {
        #expect(
            IssueKind.delay.muteButton(
                isMuted: false
            ) == ("Mute issues like this", "bell.slash.fill")
        )
        #expect(IssueKind.delay.muteButton(isMuted: true) == ("Unmute delays", "bell.fill"))
        #expect(
            IssueKind.elevator.muteButton(
                isMuted: true
            ).title == "Unmute elevator and escalator notices"
        )
    }

    @Test(arguments: IssueKind.allCases)
    func mutingIsExplainedFirstAndUnmutingJustHappens(kind: IssueKind) {
        guard case .ask(let id, let title, let points, let confirm, let mutes) = kind.muteStep(isMuted: false) else {
            Testing.Issue.record("Muting \(kind) asked nothing")
            return
        }
        #expect(id == "mute-issues" && confirm == "Mute" && mutes)
        #expect(title == "Mute \(kind.pluralTitle.lowercased())?")
        #expect(
            points.count == (kind == .other ? 5 : 4) && (points.last ?? "").contains("Settings")
        )
        #expect(
            points.contains { $0.contains("never muted") } == (kind == .other),
            "Only notices can hold a big issue with no kind of its own"
        )
        #expect(
            points[2].contains("late trains") == (kind == .delay),
            "Only delays also carry the late trains' warning signs"
        )
        if kind != .elevator {
            #expect(kind.muteStep(isMuted: true) == .unmute)
        }
    }

    @Test func unmutingElevatorNoticesIsExplainedSinceTheyStartMutedForAReason() {
        guard case .ask(let id, let title, let points, let confirm, let mutes) = IssueKind.elevator.muteStep(isMuted: true) else {
            Testing.Issue.record("Unmuting elevator notices asked nothing")
            return
        }
        #expect(id == "unmute-elevator" && confirm == "Unmute" && !mutes)
        #expect(title == "Unmute elevator and escalator notices?" && points.count == 2)
    }

    @Test func theSampleIssuesAreOnesTheTabsCanPlace() {
        let samples = PathGlance.Issue.samples(now: now)
        #expect(
            samples.map(\.id) == ["sample-signal", "sample-track"] && samples.allSatisfy(\.isActive)
        )
        #expect(samples[0].affectedLines == ["JSQ-33"] && samples[0].updates.count == 3)
        #expect(
            samples[0].updates.map(\.date) == samples[0].updates.map(\.date).sorted(),
            "Oldest first, as PATH's are kept"
        )
        #expect(
            IssueMatcher.place(of: samples[1]).lines.contains("NWK-WTC"),
            "The second is placed by its wording alone"
        )

        let archived = PathGlance.Issue.archivedSample(now: now)
        #expect(!archived.isActive && archived.endedAt == archived.updates.last?.date)
        #expect(
            now.timeIntervalSince(archived.startedAt) == 50 * 3600,
            "Two days back: under another day in the archive"
        )

        let unplaced = PathGlance.Issue.unplacedSample(now: now)
        #expect(IssueBoard.other([unplaced]) == [unplaced], "It names no line and no station")
    }
}

extension StoredState {
    @MainActor @Suite("Muting a kind of issue") struct MuteTests {
        @Test func aTapAsksFirstAndTheGuidesButtonMutes() {
            StoredState.fresh {
                let model = AppModel()
                model.toggleMute(.delay)
                #expect(
                    !model.mutedKinds.contains(.delay),
                    "Nothing is muted until the guide is confirmed"
                )
                #expect(model.guide?.id == "mute-issues" && model.guide?.title == "Mute delays?")
                model.guide?.action()
                #expect(model.mutedKinds.contains(.delay))
                model.guide = nil
                model.toggleMute(.delay)
                #expect(
                    !model.mutedKinds.contains(.delay) && model.guide == nil,
                    "Unmuting asks nothing"
                )
            }
        }

        @Test func elevatorNoticesStartMutedAndAskBeforeTheyAreNot() {
            StoredState.fresh {
                let model = AppModel()
                #expect(model.mutedKinds.contains(.elevator))
                model.toggleMute(.elevator)
                #expect(
                    model.mutedKinds.contains(.elevator) && model.guide?.id == "unmute-elevator"
                )
                model.guide?.action()
                #expect(!model.mutedKinds.contains(.elevator))
            }
        }
    }
}

@Suite("The Issues tab's words and its archive")
struct IssueBoardWordsTests {
    @Test(arguments: [(0, "Good"), (1, "1 issue"), (2, "2 issues"), (11, "11 issues")])
    func aTabReadsHowManyIssuesItsLinesHave(count: Int, reads: String) {
        #expect(IssueBoard.countText(count) == reads)
    }

    @Test func theArchiveRowReadsHowManyAreInIt() {
        #expect(IssueBoard.archivedText(0) == "None" && IssueBoard.archivedText(7) == "7")
    }

    @Test func yourLinesAreTheOnesNotHiddenInYourOrder() {
        let order: [Station] = [.worldTradeCenter, .thirtyThirdStreet, .hoboken]
        #expect(
            IssueBoard.shownTargets(
                order: order,
                hidden: [.thirtyThirdStreet]
            ) == [.worldTradeCenter, .hoboken]
        )
        #expect(IssueBoard.shownTargets(order: order, hidden: []) == order)
    }

    @Test func theArchiveIsByDayMostRecentDayAndEndFirst() {
        let morning = issue("morning", started: "2026-11-23 07:00", ended: "2026-11-23 08:00")
        let evening = issue("evening", started: "2026-11-23 17:00", ended: "2026-11-23 19:00")
        let overnight = issue("overnight", started: "2026-11-22 23:00", ended: "2026-11-23 00:30")
        let older = issue("older", started: "2026-11-20 10:00", ended: "2026-11-20 11:00")
        let days = IssueBoard.archiveDays([older, morning, overnight, evening])
        #expect(days.map(\.day) == [20261123, 20261120])
        #expect(
            days[0].issues.map(\.id) == ["evening", "morning", "overnight"],
            "An issue is filed under the day it ended"
        )
        #expect(days[1].issues.map(\.id) == ["older"])
        #expect(IssueBoard.archiveDays([]).isEmpty)
    }

    @Test func anIssueWithNoEndIsFiledUnderTheDayItBegan() {
        let open = issue("open", started: "2026-11-21 10:00")
        #expect(IssueBoard.archiveDays([open]).map(\.day) == [20261121])
    }

    @Test func aDayOfTheArchiveIsHeadedWithItsYear() {
        #expect(IssueBoard.archiveTitle(day: 20261121) == "Sat, Nov 21, 2026")
    }

    @Test func aStopsMarkerIsForItsFirstIssueThatIsNotMuted() {
        let elevator = issue("e", kind: .elevator), delay = issue("d", kind: .delay)
        let stop = IssueStop(station: .newport, issues: [elevator, delay])
        #expect(stop.marked(muted: [.elevator]) == delay)
        #expect(stop.marked(muted: []) == elevator)
        #expect(
            stop.marked(muted: [.elevator, .delay]) == elevator,
            "All muted: the first still marks the stop"
        )
        #expect(IssueStop(station: .newport, issues: []).marked(muted: []) == nil)
    }
}
