import Foundation
import SwiftUI
import Testing
@testable import PathGlance

// What the Trains tab decides, away from its views: `TrainsBoard`, `TrainBanners`,
// `TrainStepper` and `TrainStops`, `DateJump`, `ColumnFit`, where a list stands
// (`TrainList.move`, `reveal`, `header`) and what a row says (`TrainRowContext`,
// `TrainRowWords`).

private let tuesday = Fixture.date("2026-11-24 07:01")

private func train(_ text: String, live: Bool = false, lateBy minutes: Int = 0) -> TrainTime {
    let time = Fixture.date(text)
    return TrainTime(
        time: time,
        downstream: 0,
        isLive: live,
        scheduled: live ? time.addingTimeInterval(TimeInterval(-minutes * 60)) : nil
    )
}

private func issue(
    _ id: String,
    kind: IssueKind = .delay,
    lines: [String] = []
) -> PathGlance.Issue {
    PathGlance.Issue(
        id: id,
        kind: kind,
        title: id,
        updates: [],
        startedAt: tuesday,
        affectedLines: lines
    )
}

@Suite("The Trains tab's board")
struct TrainsBoardTests {
    @Test func theListShowingIsTheOneChosenWhileItIsOffered() {
        let offered: [Station] = [.thirtyThirdStreet, .worldTradeCenter]
        #expect(TrainsBoard.selected(.worldTradeCenter, in: offered) == .worldTradeCenter)
        #expect(
            TrainsBoard.selected(.hoboken, in: offered) == .thirtyThirdStreet,
            "A line since hidden gives way to the first"
        )
        #expect(TrainsBoard.selected(nil, in: offered) == .thirtyThirdStreet)
        #expect(TrainsBoard.selected(.hoboken, in: []) == nil)
    }

    @Test func thereIsOnePagerOfListsForOneStation() {
        // The owner, 2026-12-11: "there should only be one TrainView". The pager is
        // told apart by the station alone, so a change of station swaps it whole.
        let ids = Set(Station.allCases.map { TrainsBoard.pagerID(origin: $0) })
        #expect(ids.count == Station.allCases.count, "Every station has a pager of its own")
        #expect(
            TrainsBoard.pagerID(origin: .hoboken) == TrainsBoard.pagerID(origin: .hoboken),
            "The same station never makes a second one"
        )
    }

    @Test func aTabReadsTheWaitAndItsTone() {
        let none = TrainsBoard.tabWait(next: nil, now: tuesday)
        #expect(none.text == "No trains" && none.tone == .none)
        let onTime = TrainsBoard.tabWait(next: train("2026-11-24 07:05"), now: tuesday)
        #expect(onTime.text == "4 min" && onTime.tone == .onTime)
        let late = TrainsBoard.tabWait(
            next: train("2026-11-24 07:09", live: true, lateBy: 4),
            now: tuesday
        )
        #expect(late.text == "8 min" && late.tone == .late)
        let hardlyLate = TrainsBoard.tabWait(
            next: train("2026-11-24 07:06", live: true, lateBy: 1),
            now: tuesday
        )
        #expect(hardlyLate.tone == .onTime, "A minute behind is within PATH's tolerance")
    }

    @Test func aSuspendedLinesTabOffersNoWait() {
        let next = train("2026-11-24 07:05")
        let suspended = TrainsBoard.tabWait(next: next, now: tuesday, status: .suspended)
        #expect(
            suspended.text == "Suspended" && suspended.tone == .suspended,
            "The same word as the banner over its list, and no count to a train that is not coming"
        )
        #expect(
            suspended.text == TrainBanners.status(
                .suspended,
                target: .thirtyThirdStreet,
                day: 20261124
            ).title
        )
        #expect(
            TrainsBoard.tabWait(next: nil, now: tuesday, status: .suspended).text == "Suspended"
        )
        let quiet = TrainsBoard.tabWait(next: next, now: tuesday, status: .noLive)
        #expect(
            quiet.text == "4 min" && quiet.tone == .onTime,
            "No live trains is the app's guess: the schedule's wait stays"
        )
    }

    /// The header's banners at rest are today's; another day's differ only by a note of its own.
    @Test(
        arguments: [(nil, 20261213, nil, true), (nil, 20261213, "Holiday: weekend schedule", false), ("Holiday: weekend schedule", 20261225, nil, false),
                    ("Runs Sunday's schedule", 20261212, "Runs Sunday's schedule", true), ("Runs Sunday's schedule", 20261213, "Runs Sunday's schedule", false)]
        as [(String?, Int, String?, Bool)]
    )
    func onlyADaysOwnNoteTellsItsBannersFromTheOnesAtRest(
        note: String?,
        day: Int,
        todayNote: String?,
        isRest: Bool
    ) {
        #expect(
            TrainBanners.isRest(
                note: note,
                day: day,
                todayNote: todayNote,
                today: 20261212
            ) == isRest
        )
    }

    @Test func anIssuesBannerIsRenamedInOnePlaceForTheTabAndTheStopsSheet() {
        let now = tuesday
        let suspension = Issue(
            id: "s1",
            kind: .suspension,
            title: "Service Suspended",
            updates: [IssueUpdate(
                id: 1,
                date: now,
                subject: "PATHAlert: Service Suspended",
                message: "JSQ-33 service is suspended."
            )],
            startedAt: now,
            affectedLines: ["JSQ-33"]
        )
        let other = Issue(
            id: "e1",
            kind: .elevator,
            title: "Elevator",
            updates: [IssueUpdate(
                id: 2,
                date: now,
                subject: "PATHAlert: Elevator",
                message: "Elevator out at Journal Square."
            )],
            startedAt: now
        )
        let shown = [other.banner(now: now), suspension.banner(now: now)]
        #expect(
            shown[1].title == "Service Suspended",
            "An issue's own banner has PATH's subject as its title"
        )
        let line = TrainBanners.issues(
            shown,
            status: .suspended,
            target: .thirtyThirdStreet,
            day: 20261124,
            suspension: suspension
        )
        #expect(
            line.map(\.id) == ["e1", "s1"] && line[1].title == "Suspended" && line[1].color == .red && line[0] == shown[0],
            "Renamed where it stands; the others untouched"
        )
        // The tab's stack puts the status first and never shows an id twice: the same item both times.
        let status = TrainBanners.status(
            .suspended,
            target: .thirtyThirdStreet,
            day: 20261124,
            shown: line,
            suspension: suspension
        )
        let paged = TrainBanners.items(
            issues: line,
            status: status,
            note: nil,
            warning: nil
        ) { _ in false }
        #expect(paged.map(\.title) == ["Suspended", "Elevator"] && paged[0] == line[1])
        // Nothing to rename: no status, the app's own guess, no target, or no issue behind it.
        #expect(
            TrainBanners.issues(
                shown,
                status: nil,
                target: .thirtyThirdStreet,
                day: 20261124,
                suspension: suspension
            ) == shown
        )
        #expect(
            TrainBanners.issues(
                shown,
                status: .noLive,
                target: .thirtyThirdStreet,
                day: 20261124,
                suspension: suspension
            ) == shown
        )
        #expect(
            TrainBanners.issues(
                shown,
                status: .suspended,
                target: nil,
                day: 20261124,
                suspension: suspension
            ) == shown
        )
        #expect(
            TrainBanners.issues(
                shown,
                status: .suspended,
                target: .thirtyThirdStreet,
                day: 20261124,
                suspension: nil
            ) == shown
        )
        #expect(
            TrainBanners.issues(
                [shown[0]],
                status: .suspended,
                target: .thirtyThirdStreet,
                day: 20261124,
                suspension: suspension
            ) == [shown[0]],
            "Put away today: nothing to rename"
        )
    }

    @Test func anIssuesColourAndSymbolFollowItsSizeBeforeItsKind() {
        let now = tuesday
        func issue(_ kind: IssueKind, _ message: String) -> PathGlance.Issue {
            Issue(
                id: message,
                kind: kind,
                title: "T",
                updates: [IssueUpdate(
                    id: 1,
                    date: now,
                    subject: "PATHAlert: T",
                    message: message
                )],
                startedAt: now
            )
        }
        let closed = issue(
            .other,
            "Christopher Street station is closed due to a water main break."
        )
        #expect(
            closed.severity == .major && closed.color == .red && closed.symbolName == WarningSign.big,
            "A closed station is a big issue: red, the filled sign, not a grey megaphone"
        )
        #expect(
            closed.banner(
                now: now
            ).color == .red && closed.banner(now: now).symbol == WarningSign.big
        )
        let suspended = issue(.suspension, "JSQ-33 service is suspended.")
        #expect(
            suspended.color == .red && suspended.symbolName == IssueKind.suspension.symbolName,
            "A suspension's own symbol already says it"
        )
        let notice = issue(.other, "The customer service line is closed for the holiday.")
        #expect(
            notice.severity == .minor && notice.color == .gray && notice.symbolName == IssueKind.other.symbolName
        )
        let delay = issue(.delay, "JSQ-33 delayed up to 15 min.")
        #expect(delay.color == .yellow && delay.symbolName == "hourglass")
        let bypass = issue(.delay, "JSQ-33 trains are bypassing Grove Street.")
        #expect(bypass.color == .red && bypass.symbolName == WarningSign.big)
        let elevator = issue(
            .elevator,
            "The elevator at Journal Square station is out of service. The Grove Street entrance is closed."
        )
        #expect(elevator.color == Theme.Colors.brand, "A closed entrance is not a closed station")
    }

    @Test func theNextTrainOfEachLineIsLiveWhereTheFeedHasIt() throws {
        let targets: [Station] = [.thirtyThirdStreet, .worldTradeCenter]
        let scheduled = TrainsBoard.nextTrains(
            station: .journalSquare,
            targets: targets,
            schedule: Fixture.schedule,
            overrides: [:],
            arrivals: [],
            usesRealtime: true,
            now: tuesday
        )
        #expect(Set(scheduled.keys) == Set(targets))
        #expect(scheduled.values.allSatisfy { !$0.isLive && $0.time > tuesday })
        let first = try #require(scheduled[.thirtyThirdStreet])

        let predicted = first.time.addingTimeInterval(4 * 60)
        let arrivals = [Fixture.arrival(.journalSquare, "33rd Street", at: predicted)]
        let live = TrainsBoard.nextTrains(
            station: .journalSquare,
            targets: targets,
            schedule: Fixture.schedule,
            overrides: [:],
            arrivals: arrivals,
            usesRealtime: true,
            now: tuesday
        )
        #expect(
            live[.thirtyThirdStreet]?.isLive == true && live[.thirtyThirdStreet]?.time == predicted
        )
        #expect(
            live[.worldTradeCenter] == scheduled[.worldTradeCenter],
            "The other line keeps its schedule"
        )

        let off = TrainsBoard.nextTrains(
            station: .journalSquare,
            targets: targets,
            schedule: Fixture.schedule,
            overrides: [:],
            arrivals: arrivals,
            usesRealtime: false,
            now: tuesday
        )
        #expect(off == scheduled, "With live times off the feed is not used")
    }

    @Test func aDayLearnedToRunAnotherScheduleChangesTheNextTrain() throws {
        // Weekdays leave on the tens, Sundays seven minutes later (see `Fixture`).
        let asSunday = TrainsBoard.nextTrains(
            station: .journalSquare,
            targets: [.thirtyThirdStreet],
            schedule: Fixture.schedule,
            overrides: [20261124: DayType.sunday.rawValue],
            arrivals: [],
            usesRealtime: false,
            now: tuesday
        )
        let asWeekday = TrainsBoard.nextTrains(
            station: .journalSquare,
            targets: [.thirtyThirdStreet],
            schedule: Fixture.schedule,
            overrides: [:],
            arrivals: [],
            usesRealtime: false,
            now: tuesday
        )
        #expect(
            try #require(asSunday[.thirtyThirdStreet]) != (try #require(
                asWeekday[.thirtyThirdStreet]
            ))
        )
    }

    @Test func aLineIsSuspendedOnlyWhileNoLiveTrainSaysOtherwise() {
        let suspension = issue("s", kind: .suspension, lines: ["JSQ-33"])
        func status(
            _ target: Station?,
            arrivals: [RealtimeArrival] = [],
            issues: [PathGlance.Issue] = [],
            quiet: Set<Station> = []
        ) -> LineStatus? {
            TrainsBoard.status(
                of: target,
                origin: .journalSquare,
                arrivals: arrivals,
                issues: issues,
                quiet: quiet,
                now: tuesday
            )
        }
        #expect(
            status(nil, issues: [suspension], quiet: [.thirtyThirdStreet]) == nil,
            "No line showing, nothing to say"
        )
        #expect(status(.thirtyThirdStreet) == nil)
        #expect(status(.thirtyThirdStreet, issues: [suspension]) == .suspended)
        #expect(
            status(.worldTradeCenter, issues: [suspension]) == nil,
            "A suspension of another line"
        )
        #expect(
            status(
                .thirtyThirdStreet,
                issues: [issue("d", kind: .delay, lines: ["JSQ-33"])]
            ) == nil,
            "A delay is not a suspension"
        )

        let coming = Fixture.arrival(
            .journalSquare,
            "33rd Street",
            at: tuesday.addingTimeInterval(240)
        )
        #expect(
            status(.thirtyThirdStreet, arrivals: [coming], issues: [suspension]) == nil,
            "A live train says the line runs"
        )
        let justGone = Fixture.arrival(
            .journalSquare,
            "33rd Street",
            at: tuesday.addingTimeInterval(-29)
        )
        #expect(status(.thirtyThirdStreet, arrivals: [justGone], issues: [suspension]) == nil)
        let gone = Fixture.arrival(
            .journalSquare,
            "33rd Street",
            at: tuesday.addingTimeInterval(-31)
        )
        #expect(
            status(.thirtyThirdStreet, arrivals: [gone], issues: [suspension]) == .suspended,
            "One that left half a minute ago no longer counts"
        )
        let elsewhere = Fixture.arrival(
            .newport,
            "33rd Street",
            at: tuesday.addingTimeInterval(240)
        )
        #expect(
            status(.thirtyThirdStreet, arrivals: [elsewhere], issues: [suspension]) == .suspended,
            "A train at another station says nothing here"
        )
        let otherLine = Fixture.arrival(
            .journalSquare,
            "World Trade Center",
            at: tuesday.addingTimeInterval(240)
        )
        #expect(
            status(.thirtyThirdStreet, arrivals: [otherLine], issues: [suspension]) == .suspended
        )

        #expect(status(.thirtyThirdStreet, quiet: [.thirtyThirdStreet]) == .noLive)
        #expect(
            status(
                .thirtyThirdStreet,
                issues: [suspension],
                quiet: [.thirtyThirdStreet]
            ) == .suspended,
            "PATH's word comes before the inference"
        )
        #expect(
            status(
                .thirtyThirdStreet,
                arrivals: [coming],
                issues: [suspension],
                quiet: [.thirtyThirdStreet]
            ) == .noLive
        )
    }

    @Test func onlyAFreshLookWithTrainsTeachesTheDayAndOnlyAnAnsweredOneSaysQuiet() {
        let arrivals = [Fixture.arrival(.journalSquare, "33rd Street", at: tuesday)]
        var look = SharedFeed.Look(isFresh: true)
        #expect(!TrainsBoard.learnsDayType(from: nil) && !TrainsBoard.saysQuiet(nil))
        #expect(
            !TrainsBoard.learnsDayType(from: look) && !TrainsBoard.saysQuiet(look),
            "No trains in it"
        )
        look.arrivals = arrivals
        #expect(TrainsBoard.learnsDayType(from: look) && TrainsBoard.saysQuiet(look))
        look.isFresh = false
        #expect(
            !TrainsBoard.learnsDayType(from: look),
            "A look another process made has been learned from already"
        )
        #expect(TrainsBoard.saysQuiet(look))
        look.liveMissing = true
        #expect(!TrainsBoard.saysQuiet(look), "The feed did not answer: its silence means nothing")
    }
}

@Suite("The Trains tab's banners")
struct TrainBannersTests {
    @Test func aHolidayNoteIsSplitAtItsColon() {
        let split = TrainBanners.dayNote(
            "Thanksgiving: using 2025's schedule (Sunday) until live trains are seen",
            day: 20261126
        )
        #expect(split.id == "daynote-20261126" && split.title == "Thanksgiving")
        #expect(
            split.subtitle == "Using 2025's schedule (Sunday) until live trains are seen",
            "What follows the colon starts with a capital"
        )
        let whole = TrainBanners.dayNote("Holiday schedule", day: 20261225)
        #expect(whole.title == "Holiday schedule" && whole.subtitle.isEmpty)
        let twoColons = TrainBanners.dayNote("A: b: c", day: 1)
        #expect(
            twoColons.title == "A" && twoColons.subtitle == "B: c",
            "Only the first colon parts them"
        )
    }

    @Test func theScheduleWarningIsOneADay() {
        let item = TrainBanners.scheduleWarning("Last checked Nov 1.", today: 20261124)
        #expect(
            item.id == "schedule-old-20261124" && item.title == "Schedule may be out of date" && item.subtitle == "Last checked Nov 1."
        )
        #expect(
            TrainBanners.scheduleWarning("x", today: 20261125).id != item.id,
            "Put away today, it is back tomorrow"
        )
    }

    @Test func theStripsPageInOneOrderAndLeaveOutThosePutAway() {
        func item(_ id: String) -> IssueBannerItem {
            IssueBannerItem(
                id: id,
                symbol: "",
                color: .orange,
                title: id,
                subtitle: "",
                time: ""
            )
        }
        let issues = [item("i1"), item("i2")]
        func ids(
            dismissed: Set<String> = [],
            status: Bool = true,
            note: Bool = true,
            warning: Bool = true
        ) -> [String] {
            TrainBanners.items(
                issues: issues,
                status: status ? item("status") : nil,
                note: note ? item("note") : nil,
                warning: warning ? item("warning") : nil,
                isDismissed: dismissed.contains
            ).map(\.id)
        }
        #expect(ids() == ["status", "i1", "i2", "note", "warning"])
        #expect(ids(dismissed: ["status", "warning"]) == ["i1", "i2", "note"])
        #expect(ids(dismissed: ["note"]) == ["status", "i1", "i2", "warning"])
        #expect(
            ids(dismissed: ["i1"]) == ["status", "i1", "i2", "note", "warning"],
            "The issues were sifted before, by their own rule"
        )
        #expect(ids(status: false, note: false, warning: false) == ["i1", "i2"])
    }

    /// Scenario: PATH suspends JSQ-33. Until 2026-12-11 the tab showed the app's red
    /// "Suspended" banner and PATH's issue as a second banner about the same thing.
    @Test func aSuspendedLineIsOneBannerAndItIsTheIssues() {
        let suspension = PathGlance.Issue(
            id: "eb-7",
            kind: .suspension,
            title: "Police Activity",
            updates: [IssueUpdate(
                id: 3,
                date: tuesday,
                subject: "PATHAlert",
                message: "JSQ-33 suspended."
            )],
            startedAt: tuesday,
            affectedLines: ["JSQ-33"]
        )
        let its = IssueBannerItem(
            id: "eb-7",
            symbol: "exclamationmark.triangle.fill",
            color: .red,
            title: "Police Activity",
            subtitle: "JSQ-33 suspended.",
            time: "7:00 AM"
        )
        let other = IssueBannerItem(
            id: "eb-9",
            symbol: "x",
            color: .yellow,
            title: "Signal Problem",
            subtitle: "Delays.",
            time: "6:40 AM"
        )
        let own = TrainBanners.status(.suspended, target: .thirtyThirdStreet, day: 20261124)

        let merged: IssueBannerItem? = (TrainBanners.status(
            .suspended,
            target: .thirtyThirdStreet,
            day: 20261124,
            shown: [other, its],
            suspension: suspension
        ))
        #expect(
            merged?.id == "eb-7",
            "The issue's id: a tap opens that issue, the X puts away that issue"
        )
        #expect(
            merged?.title == "Suspended" && merged?.symbol == own.symbol && merged?.color == own.color
        )
        #expect(
            merged?.subtitle == "JSQ-33 suspended." && merged?.time == "7:00 AM",
            "PATH's latest words and their time"
        )
        let banners = TrainBanners.items(
            issues: [other, its],
            status: merged,
            note: nil,
            warning: nil
        ) { _ in false }
        #expect(
            banners.map(\.id) == ["eb-7", "eb-9"],
            "One banner for the suspension, first, and the other issue once"
        )
        #expect(banners.first?.title == "Suspended")
        #expect(
            TrainBanners.opened(
                id: "eb-7",
                here: [],
                onLine: [(suspension, .line)],
                all: [suspension]
            ) == .issue(suspension, .line),
            "It opens the issue, not the status's own sheet"
        )

        // The issue's banner was put away today: there is no "Suspended" banner beside it either.
        #expect(
            TrainBanners.status(
                .suspended,
                target: .thirtyThirdStreet,
                day: 20261124,
                shown: [other],
                suspension: suspension
            ) == nil
        )
        // An issue with no words yet keeps the status's own line under the title.
        var silent = its
        silent.subtitle = ""
        #expect(
            TrainBanners.status(
                .suspended,
                target: .thirtyThirdStreet,
                day: 20261124,
                shown: [silent],
                suspension: suspension
            )?.subtitle == own.subtitle
        )
        // No issue known behind it: the app's own banner, with its own sheet.
        #expect(
            TrainBanners.status(
                .suspended,
                target: .thirtyThirdStreet,
                day: 20261124,
                shown: [other],
                suspension: nil
            ) == own
        )
        // "No live trains" is the app's reading: never an issue's banner.
        let quiet = TrainBanners.status(
            .noLive,
            target: .thirtyThirdStreet,
            day: 20261124,
            shown: [its],
            suspension: suspension
        )
        #expect(quiet == TrainBanners.status(.noLive, target: .thirtyThirdStreet, day: 20261124))
        #expect(
            TrainBanners.opened(
                id: quiet?.id ?? "",
                here: [],
                onLine: [(suspension, .line)],
                all: [suspension]
            ) == .note
        )
    }

    @Test func noBannerShowsTwice() {
        func item(_ id: String) -> IssueBannerItem { IssueBannerItem(
            id: id,
            symbol: "",
            color: .orange,
            title: id,
            subtitle: "",
            time: ""
        ) }
        let twice = TrainBanners.items(
            issues: [item("a"), item("b"), item("a")],
            status: item("b"),
            note: item("n"),
            warning: item("n")
        ) { _ in false }
        #expect(twice.map(\.id) == ["b", "a", "n"])
        // A status that is an issue's banner is not asked about apart: the issue was sifted by its own rule.
        #expect(
            TrainBanners.items(
                issues: [item("a")],
                status: item("a"),
                note: nil,
                warning: nil
            ) { $0 == "a" }.map(\.id) == ["a"]
        )
    }

    @Test func theIssueBehindSuspendedIsTheSuspensionOfThatLinePathSpokeAboutLast() {
        func suspension(_ id: String, _ line: String, minutes: Double) -> PathGlance.Issue {
            PathGlance.Issue(
                id: id,
                kind: .suspension,
                title: id,
                updates: [IssueUpdate(
                    id: 1,
                    date: tuesday.addingTimeInterval(minutes * 60),
                    subject: "",
                    message: "\(line) service is suspended."
                )],
                startedAt: tuesday,
                affectedLines: [line]
            )
        }
        let issues = [suspension("old", "JSQ-33", minutes: 0), suspension("new", "JSQ-33", minutes: 20), suspension("other", "NWK-WTC", minutes: 30),
                      issue("delay", kind: .delay, lines: ["JSQ-33"])]
        #expect(
            TrainsBoard.suspension(
                origin: .journalSquare,
                target: .thirtyThirdStreet,
                issues: issues
            )?.id == "new"
        )
        #expect(
            TrainsBoard.suspension(
                origin: .journalSquare,
                target: .worldTradeCenter,
                issues: issues
            )?.id == "other"
        )
        #expect(
            TrainsBoard.suspension(
                origin: .hoboken,
                target: .worldTradeCenter,
                issues: issues
            ) == nil
        )
    }

    @Test func aTapOpensTheIssueWithWhyItIsShown() {
        let atStation = issue("station"), onLine = issue("line"), unplaced = issue("unplaced")
        func opened(_ id: String) -> TrainBanners.Opened {
            TrainBanners.opened(
                id: id,
                here: [(atStation, .station)],
                onLine: [(atStation, .station), (onLine, .line)],
                all: [atStation, onLine, unplaced]
            )
        }
        #expect(opened("station") == .issue(atStation, .station))
        #expect(opened("line") == .issue(onLine, .line))
        #expect(
            opened("unplaced") == .issue(unplaced, .line),
            "One the text does not place counts as the line's"
        )
        #expect(opened("daynote-20261126") == .note)
    }

    @Test func everyStripThatIsNotAnIssueOpensASheetOfItsOwn() {
        let suspended = TrainBanners.note(
            TrainBanners.status(.suspended, target: .thirtyThirdStreet, day: 20261124)
        )
        #expect(suspended.title == "Suspended")
        #expect(
            suspended.text == "PATH says trains to 33rd Street are not running. The times below are the schedule."
        )
        #expect(
            suspended.detail.contains(
                "PATH has posted an issue"
            ) && suspended.detail.contains("Issues tab")
        )

        let quiet = TrainBanners.note(
            TrainBanners.status(.noLive, target: .thirtyThirdStreet, day: 20261124)
        )
        #expect(quiet.title == "No live trains")
        #expect(
            quiet.text == "PATH's live feed shows no trains to 33rd Street right now. The times below are the schedule."
        )
        #expect(
            quiet.detail.contains(
                "not something PATH has said"
            ) && quiet.detail.contains("four minutes")
        )
        #expect(LiveGap.confirmAfter == 4 * 60, "The sheet says four minutes")

        let old = TrainBanners.note(
            TrainBanners.scheduleWarning(
                "Last checked Nov 26. PATH may have changed it since.",
                today: 20261201
            )
        )
        #expect(old.title == "Schedule may be out of date")
        #expect(old.text == "Last checked Nov 26. PATH may have changed it since.")
        #expect(old.detail.contains("Update schedule now"))

        let holiday = TrainBanners.note(
            TrainBanners.dayNote("Thanksgiving: weekend schedule", day: 20261126)
        )
        #expect(holiday.title == "Holiday schedule")
        #expect(holiday.text == "Thanksgiving: Weekend schedule")
        #expect(
            holiday.detail == "PATH runs a different schedule on some holidays and does not always publish which. The app works it out from the live trains on the day and remembers it for next year."
        )

        // Only the holiday strip says "Holiday schedule", and no two sheets read alike.
        let all = [suspended, quiet, old, holiday]
        #expect(all.filter { $0.title == "Holiday schedule" }.count == 1)
        #expect(Set(all.map(\.title)).count == 4 && Set(all.map(\.detail)).count == 4)
        #expect(
            all.allSatisfy { !$0.detail.contains("timetable") && !$0.detail.contains("alert") && !$0.text.isEmpty }
        )
    }

    @Test func aStripNothingKnowsReadsItsOwnWords() {
        let plain = TrainBanners.note(
            IssueBannerItem(
                id: "other",
                symbol: "",
                color: .orange,
                title: "A title",
                subtitle: "",
                time: ""
            )
        )
        #expect(plain == TrainBanners.Note(title: "A title", text: "A title", detail: ""))
        let under = TrainBanners.note(
            IssueBannerItem(
                id: "other",
                symbol: "",
                color: .orange,
                title: "A title",
                subtitle: "Words under it",
                time: ""
            )
        )
        #expect(under.text == "Words under it" && under.detail.isEmpty)
    }

    @Test func aNoteReadsItsTitleAndWhatIsUnderIt() {
        #expect(
            TrainBanners.noteText(
                TrainBanners.dayNote("Thanksgiving: weekend schedule", day: 1)
            ) == "Thanksgiving: Weekend schedule"
        )
        #expect(
            TrainBanners.noteText(
                TrainBanners.dayNote("Holiday schedule", day: 1)
            ) == "Holiday schedule"
        )
    }
}

@Suite("The stops sheet")
struct TrainStopsTests {
    private let trains = [train(
        "2026-11-24 07:00"
    ), train("2026-11-24 07:10"), train("2026-11-24 07:20")]

    @Test func theArrowsStepThroughTheListAndStopAtItsEnds() {
        let first = TrainStepper(trains: trains, current: trains[0])
        #expect(first.train(by: 1) == trains[1] && first.canStep(1))
        #expect(first.train(by: -1) == nil && !first.canStep(-1))
        let last = TrainStepper(trains: trains, current: trains[2])
        #expect(last.train(by: -1) == trains[1] && !last.canStep(1))
        let stranger = TrainStepper(trains: trains, current: train("2026-11-24 09:00"))
        #expect(
            !stranger.canStep(1) && !stranger.canStep(-1),
            "A train not in the list has no neighbours"
        )
    }

    @Test func aSwipeLandsOnAnotherTrainOrNowhere() {
        let stepper = TrainStepper(trains: trains, current: trains[1])
        #expect(stepper.landed(page: TrainStepper.id(trains[2])) == trains[2])
        #expect(
            stepper.landed(page: TrainStepper.id(trains[1])) == nil,
            "Back on the train showing: nothing changes"
        )
        #expect(stepper.landed(page: nil) == nil)
        #expect(stepper.landed(page: 12) == nil)
    }

    @Test func aScheduledTrainHasLeftAMinuteAfterItsTimeAndALiveOneNever() {
        let scheduled = train("2026-11-24 07:00")
        #expect(!scheduled.hasLeft(now: Fixture.date("2026-11-24 07:00")))
        #expect(!scheduled.hasLeft(now: Fixture.date("2026-11-24 07:00").addingTimeInterval(59)))
        #expect(scheduled.hasLeft(now: Fixture.date("2026-11-24 07:01")))
        #expect(
            !train("2026-11-24 07:00", live: true).hasLeft(now: Fixture.date("2026-11-24 07:30"))
        )
    }

    @Test func aTrainIsLateByItsDelayOnceThatIsWorthSaying() {
        #expect(train("2026-11-24 07:00").lateBy == 0)
        #expect(
            train("2026-11-24 07:00", live: true, lateBy: 1).lateBy == 0,
            "Within PATH's tolerance"
        )
        #expect(train("2026-11-24 07:00", live: true, lateBy: 2).lateBy == 120)
        #expect(train("2026-11-24 07:00", live: true).liveLabel == "Live")
        #expect(train("2026-11-24 07:00", live: true, lateBy: 5).liveLabel == "Live, running late")
    }

    @Test func theSheetIsTitledByDayAndRoute() {
        #expect(
            TrainStops.title(
                train: trains[0],
                origin: .journalSquare,
                target: .thirtyThirdStreet,
                now: tuesday
            )
            == "Today · \(Station.journalSquare.shortName) to \(Station.thirtyThirdStreet.shortName)"
        )
        #expect(
            TrainStops.title(
                train: train("2026-11-25 07:00"),
                origin: .hoboken,
                target: .worldTradeCenter,
                now: tuesday
            ).hasPrefix("Tomorrow · ")
        )
    }

    @Test func aLateTrainSaysSoAndOneThatHasGoneSaysThat() {
        #expect(TrainStops.notice(train: trains[0], hasLeft: false) == nil)
        #expect(TrainStops.notice(train: trains[0], hasLeft: true) == .left)
        let late = train("2026-11-24 07:00", live: true, lateBy: 7)
        #expect(
            TrainStops.notice(train: late, hasLeft: false) == .late(
                "Running +7m late. Later stops are moved by the same amount."
            )
        )
        #expect(
            TrainStops.notice(train: late, hasLeft: true) == TrainStops.notice(
                train: late,
                hasLeft: false
            ),
            "Late comes first"
        )
    }

    @Test func theScheduleTimeIsStruckOnlyForALateTrain() {
        let time = Fixture.date("2026-11-24 07:12")
        #expect(TrainStops.scheduled(time, lateBy: 0) == nil)
        #expect(TrainStops.scheduled(time, lateBy: 180) == Fixture.date("2026-11-24 07:09"))
    }

    @Test func theMenuNamesWhatItWillDo() {
        #expect(
            TrainStops.favoriteAction(.newport, isFavorite: false) == ("Favorite Newport", "star")
        )
        #expect(
            TrainStops.favoriteAction(
                .newport,
                isFavorite: true
            ) == ("Unfavorite Newport", "star.slash")
        )
        #expect(
            TrainStops.periodAction(showsPeriod: true) == "Hide AM and PM" && TrainStops.periodAction(showsPeriod: false) == "Show AM and PM"
        )
    }
}

@Suite("The calendar of the train list")
struct DateJumpTests {
    @Test func itOffersAWeekBackToTwoWeeksAhead() {
        let range = DateJump.range(now: tuesday)
        #expect(range.lowerBound == Fixture.date("2026-11-17 00:00"))
        #expect(
            range.upperBound == Fixture.date("2026-12-09 00:00").addingTimeInterval(-1),
            "The whole of the last day"
        )
        #expect(PathTime.ymd(of: range.upperBound) == 20261208)
    }

    @Test func theRangeCountsDaysNotHoursAcrossAClockChange() {
        // Clocks went back on November 1, 2026: that week has a 25-hour day in it.
        let range = DateJump.range(now: Fixture.date("2026-11-03 12:00"))
        #expect(range.lowerBound == Fixture.date("2026-10-27 00:00"))
    }

    @Test func todayLandsOnNowAndAnyOtherDayOnItsStart() {
        let moment = tuesday.addingTimeInterval(42)
        #expect(
            DateJump.landing(
                picked: Fixture.date("2026-11-24 00:00"),
                now: tuesday,
                moment: moment
            ) == moment
        )
        #expect(
            DateJump.landing(
                picked: Fixture.date("2026-11-24 23:59"),
                now: tuesday,
                moment: moment
            ) == moment
        )
        #expect(
            DateJump.landing(
                picked: Fixture.date("2026-11-26 15:30"),
                now: tuesday,
                moment: moment
            ) == Fixture.date("2026-11-26 00:00")
        )
        #expect(
            DateJump.landing(
                picked: Fixture.date("2026-11-20 15:30"),
                now: tuesday,
                moment: moment
            ) == Fixture.date("2026-11-20 00:00")
        )
    }

    @Test func theStayButtonNamesTheDay() {
        #expect(DateJump.stayTitle(Fixture.date("2026-12-04 10:00")) == "Stay on Dec 4")
    }
}

@Suite("The columns that fit")
struct ColumnFitTests {
    private let columns: [Station] = [.groveStreet, .newport, .christopherStreet, .thirtyThirdStreet]

    private func fit(
        _ columns: [Station],
        hidesTarget: Bool = false,
        width: CGFloat,
        look: TrainsLook = .grouped,
        columnWidth: CGFloat = 76
    ) -> ColumnFit {
        ColumnFit(
            columns: columns,
            hidesTarget: hidesTarget,
            width: width,
            look: look,
            columnWidth: columnWidth
        )
    }

    @Test func aPhoneShowsTheDepartureAndAsManyArrivalsAsFit() {
        // 402 points less 16 + 16 each side leaves 338: four columns of 76, one of them the departure.
        let phone = fit(columns, width: 402)
        #expect(phone.visible == columns && phone.skipped == 1)
        #expect(
            phone.shown == [.newport, .christopherStreet, .thirtyThirdStreet],
            "The first favorites give way; the destination stays"
        )
        #expect(fit(columns, width: 1000).skipped == 0)
    }

    @Test func thereIsAlwaysOneArrivalColumnHoweverNarrow() {
        let narrow = fit(columns, width: 120)
        #expect(narrow.shown == [.thirtyThirdStreet])
        #expect(fit(columns, width: 0).shown == [.thirtyThirdStreet])
        #expect(fit([], width: 402).shown.isEmpty && fit([], width: 402).skipped == 0)
    }

    @Test func largerTextFitsFewerColumns() {
        #expect(fit(columns, width: 402, columnWidth: 76).shown.count == 3)
        #expect(fit(columns, width: 402, columnWidth: 110).shown.count == 2)
        #expect(fit(columns, width: 402, columnWidth: 160).shown.count == 1)
    }

    @Test func aLookWithWiderMarginsHasLessRoom() {
        // The timeline keeps 34 points for its rail where the others keep 16.
        #expect(fit(columns, width: 16 * 4 + 76 * 4, look: .grouped).shown.count == 3)
        #expect(fit(columns, width: 16 * 4 + 76 * 4, look: .timeline).shown.count == 2)
        #expect(
            fit(columns, width: 4 * 2 + 16 * 2 + 76 * 4, look: .plain).shown.count == 3,
            "Plain has the narrow page margin"
        )
    }

    @Test func aHiddenDestinationIsNotDrawnAndTheLastFavoriteTakesItsPlace() {
        let hidden = fit(columns, hidesTarget: true, width: 402)
        #expect(
            hidden.visible == [.groveStreet, .newport, .christopherStreet] && hidden.skipped == 0
        )
        #expect(hidden.shown == [.groveStreet, .newport, .christopherStreet])
    }

    @Test func theLastColumnBesideYourStationCannotBeHidden() {
        #expect(fit(columns, width: 402).canHide)
        #expect(!fit([.thirtyThirdStreet], width: 402).canHide)
        #expect(!fit([.newport, .thirtyThirdStreet], hidesTarget: true, width: 402).canHide)
        #expect(
            ColumnFit.canHide(
                columns: 2,
                hidesTarget: false
            ) && !ColumnFit.canHide(columns: 2, hidesTarget: true)
        )
        #expect(!ColumnFit.canHide(columns: 0, hidesTarget: false))
    }

    @Test func aRowsCellsAreCutToTheSameColumns() {
        let cells: [Int?] = [1, nil, 3, 4]
        #expect(ColumnFit.shown(cells, hidesTarget: false, skipped: 1) == [nil, 3, 4])
        #expect(ColumnFit.shown(cells, hidesTarget: true, skipped: 1) == [nil, 3])
        #expect(ColumnFit.shown(cells, hidesTarget: true, skipped: 9).isEmpty)
        let phone = fit(columns, width: 402)
        #expect(
            ColumnFit.shown(
                columns,
                hidesTarget: phone.hidesTarget,
                skipped: phone.skipped
            ) == phone.shown,
            "Names and rows agree"
        )
    }

    @Test func noTimeIsWiderThanTheSample() {
        #expect(
            TrainList.sampleTime(showsPeriod: true) == "10:00 PM" && TrainList.sampleTime(showsPeriod: false) == "10:00"
        )
    }

    @Test func hiddenColumnsAreThoseThisListWouldShow() {
        let favorites: [Station] = [.groveStreet, .newport, .harrison]
        func hidden(_ set: Set<Station>, schedule: ScheduleData? = Fixture.schedule) -> [Station] {
            TrainList.hiddenColumns(
                schedule: schedule,
                origin: .journalSquare,
                target: .thirtyThirdStreet,
                favorites: favorites,
                hidden: set
            )
        }
        #expect(hidden([]).isEmpty)
        #expect(hidden([.newport]) == [.newport])
        #expect(
            hidden([.harrison]).isEmpty,
            "Harrison is not on the way to 33rd: there was no column to hide"
        )
        #expect(
            hidden([.thirtyThirdStreet, .groveStreet]) == [.groveStreet, .thirtyThirdStreet],
            "In the columns' own order"
        )
        #expect(hidden([.newport], schedule: nil).isEmpty)
    }

    @Test func theMenuOffersEveryColumnButTheDestinations() {
        #expect(
            TrainList.menuColumns(
                columns,
                target: .thirtyThirdStreet
            ) == [.groveStreet, .newport, .christopherStreet]
        )
        #expect(TrainList.menuColumns([.thirtyThirdStreet], target: .thirtyThirdStreet).isEmpty)
    }
}

@Suite("Where a train list stands")
struct TrainListPlaceTests {
    private func list(at now: Date = tuesday, arrivals: [RealtimeArrival] = []) -> TrainList {
        TrainList.build(
            schedule: Fixture.schedule,
            origin: .journalSquare,
            target: .thirtyThirdStreet,
            favorites: [],
            arrivals: arrivals,
            issues: [],
            dayTypes: DayTypeLog(),
            now: now
        )
    }

    @Test func theHeaderIsTheDayAtTheTopAndWhetherItWasScrolledPast() throws {
        let built = list()
        let next = try #require(built.rowID(for: tuesday))
        let resting = try #require(built.header(top: next, now: tuesday))
        #expect(
            resting.title.hasPrefix("Today · ") && !resting.isAhead && resting.day == 20261124 && resting.note == nil
        )
        let later = try #require(built.rowID(for: Fixture.date("2026-11-25 09:00")))
        let ahead = try #require(built.header(top: later, now: tuesday))
        #expect(ahead.title.hasPrefix("Tomorrow · ") && ahead.isAhead && ahead.day == 20261125)
        #expect(
            built.header(top: nil, now: tuesday)?.day == built.days.first?.id,
            "Before the list has a top row it is its first day's"
        )
    }

    @Test func theHeaderBeforeAnyListStandsOnTheAnchorsDay() {
        let resting = TrainListHeader.resting(
            anchor: Fixture.date("2026-11-26 09:00"),
            now: tuesday
        )
        #expect(resting.day == 20261126 && !resting.isAhead && resting.note == nil)
        #expect(resting.title == TrainList.dayTitle(Fixture.date("2026-11-26 09:00"), now: tuesday))
    }

    @Test func theFirstListGoesToWhereTheOthersStand() {
        let anchor = Fixture.date("2026-11-26 09:00")
        #expect(
            TrainList.move(
                from: nil,
                to: list(),
                top: nil,
                anchor: anchor,
                now: tuesday,
                byHour: false
            ) == anchor
        )
    }

    @Test func aListRestingAtThePresentFollowsThePresent() throws {
        let old = list()
        let top = try #require(old.rowID(for: tuesday))
        #expect(
            TrainList.move(
                from: old,
                to: list(),
                top: top,
                anchor: tuesday,
                now: tuesday,
                byHour: false
            ) == nil,
            "Nothing changed: nothing moves"
        )

        // A live train takes the next train's place a few minutes later: the row the list rested on is gone.
        let predicted = Date(timeIntervalSince1970: top).addingTimeInterval(3 * 60)
        let live = list(arrivals: [Fixture.arrival(.journalSquare, "33rd Street", at: predicted)])
        #expect(live.rowID(for: tuesday) != top)
        #expect(
            TrainList.move(
                from: old,
                to: live,
                top: top,
                anchor: tuesday,
                now: tuesday,
                byHour: false
            ) == tuesday
        )
    }

    @Test func aListScrolledAwayStaysUnlessItsTopRowHasGone() throws {
        let old = list()
        let away = try #require(old.rowID(for: Fixture.date("2026-11-25 09:00")))
        #expect(
            TrainList.move(
                from: old,
                to: list(),
                top: away,
                anchor: tuesday,
                now: tuesday,
                byHour: false
            ) == nil
        )
        let gone = away + 61
        #expect(!old.hasRow(gone))
        #expect(
            TrainList.move(
                from: old,
                to: list(),
                top: gone,
                anchor: tuesday,
                now: tuesday,
                byHour: false
            ) == Date(timeIntervalSince1970: gone),
            "It takes the row that stands where the old one was"
        )
        #expect(
            TrainList.move(
                from: old,
                to: list(),
                top: nil,
                anchor: tuesday,
                now: tuesday.addingTimeInterval(30 * 86_400),
                byHour: false
            ) == nil,
            "Nothing at the top and no present in the list: nothing to move to"
        )
    }

    @Test func byTheHourAnHoursHeadingMayLeadTheList() throws {
        let built = list()
        let heading = try #require(
            built.slots(
                byHour: true
            ).first { if case .hour = $0.kind { return true } else { return false } }
        )
        #expect(!built.hasRow(heading.id))
        #expect(
            TrainList.move(
                from: built,
                to: built,
                top: heading.id,
                anchor: tuesday,
                now: tuesday,
                byHour: true
            ) == nil
        )
        #expect(
            TrainList.move(
                from: built,
                to: built,
                top: heading.id,
                anchor: tuesday,
                now: tuesday,
                byHour: false
            ) != nil,
            "In any other look that is a row that has gone"
        )
    }

    @Test func theMarkedTrainsOwnRowIsTheOneThatLeadsTheList() throws {
        let built = list()
        for byHour in [false, true] {
            let slots = built.slots(byHour: byHour)
            let index = try #require(slots.firstIndex { $0.id == built.rowID(for: tuesday) })
            let far = try #require(slots[(index + 40)...].first { $0.isTrain })
            guard case .train(let marked, _, _, _) = far.kind else { return }
            #expect(
                built.lead(chosen: TrainChoice.key(marked), byHour: byHour) == far.id,
                "The train itself, not a row above it"
            )
            #expect(built.lead(chosen: nil, byHour: byHour) == nil, "Nothing marked: nothing moves")
            #expect(built.lead(chosen: 12, byHour: byHour) == nil, "A train of another list")
        }
        // A live train is marked by the time the schedule gives it and leads by its own row.
        let schedule = Fixture.schedule
        let next = try #require(
            schedule.departures(
                from: .journalSquare,
                to: .thirtyThirdStreet,
                after: tuesday,
                limit: 1
            ).first
        )
        let live = RealtimeArrival(
            station: .journalSquare,
            headSign: "33rd Street",
            arrival: next.time.addingTimeInterval(240)
        )
        let withLive = TrainList.build(
            schedule: schedule,
            origin: .journalSquare,
            target: .thirtyThirdStreet,
            favorites: [],
            arrivals: [live],
            issues: [],
            dayTypes: DayTypeLog(),
            now: tuesday
        )
        if let row = withLive.slots(byHour: false).first(
            where: { if case .train(let train, _, _, _) = $0.kind { return train.isLive } else { return false } }
        ),
           case .train(let train, _, _, _) = row.kind {
            #expect(withLive.lead(chosen: TrainChoice.key(train), byHour: false) == row.id)
            #expect(row.id == train.time.timeIntervalSince1970)
        }
    }

    @Test(
        arguments: [(TrainsLook.grouped, 100.0, 44.0), (.grouped, 135.0, 59.0), (.compact, 100.0, 30.0), (.compact, 115.0, 35.0), (.cards, 200.0, 144.0)] as [(TrainsLook, CGFloat, CGFloat)]
    )
    func aRowGrowsWithTheTextAndIsAWholeNumberOfPoints(
        look: TrainsLook,
        scale: CGFloat,
        height: CGFloat
    ) {
        #expect(look.rowHeight(scale: scale) == height)
    }
}

@Suite("What a train's row says")
struct TrainRowWordsTests {
    private func context(
        _ train: TrainTime,
        wait: String? = nil,
        ride: Int? = nil,
        route: String = "",
        cells: [Date?] = [],
        stops: [Station] = []
    ) -> TrainRowContext {
        TrainRowContext(
            look: .countdown,
            train: train,
            cells: cells,
            stops: stops,
            origin: .journalSquare,
            sample: "",
            clock: { _ in "" },
            wait: wait,
            ride: ride,
            route: route,
            isChosen: false
        )
    }

    private let onTime = train("2026-11-24 07:10")
    private let late = train("2026-11-24 07:13", live: true, lateBy: 3)

    @Test func theCardsSecondLineJoinsWhatThereIsToSay() {
        #expect(context(onTime).cardDetail.isEmpty)
        #expect(context(onTime, ride: 23, route: "33rd").cardDetail == "To 33rd · 23 min ride")
        #expect(
            context(
                late,
                ride: 23,
                route: "33rd via Hob"
            ).cardDetail == "To 33rd via Hob · 23 min ride · +3m late"
        )
        #expect(context(late, ride: 0).cardDetail == "+3m late", "No ride worth naming")
        #expect(context(onTime, ride: 75).cardDetail == "1 hr 15 min ride")
    }

    @Test func underTheLargeDepartureIsTheRouteUnlessThereIsAWaitOrADelay() {
        #expect(context(onTime, route: "33rd").countdownRoute == "To 33rd")
        #expect(context(onTime).countdownRoute == " ", "A space keeps the line's height")
        #expect(context(onTime, wait: "in 4 min", route: "33rd").countdownRoute == nil)
        #expect(context(late, route: "33rd").countdownRoute == nil, "The struck time stands there")
    }

    @Test func aLateTrainsScheduleTimeIsItsOwnLessTheDelay() {
        let arrival = Fixture.date("2026-11-24 07:36")
        #expect(context(onTime).scheduled(arrival) == nil && context(onTime).delay == 0)
        #expect(
            context(late).scheduled(arrival) == Fixture.date(
                "2026-11-24 07:33"
            ) && context(late).delay == 180
        )
    }

    @Test func underAnArrivalIsTheRideThere() {
        #expect(context(onTime).rideNote(to: Fixture.date("2026-11-24 07:33")) == "23 min")
        #expect(context(onTime).rideNote(to: onTime.time) == " ", "No ride to where it already is")
    }

    @Test func aColumnsNameAndPlaceComeFromTheContext() {
        let row = context(
            onTime,
            cells: [nil, Fixture.date("2026-11-24 07:33")],
            stops: [.newport, .thirtyThirdStreet]
        )
        #expect(
            row.header(at: 0) == Station.newport.shortName && row.header(at: 1) == Station.thirtyThirdStreet.shortName
        )
        #expect(row.header(at: 2).isEmpty, "More cells than names never reads past the end")
        #expect(!row.isLast(0) && row.isLast(1))
    }

    @Test func aRowIsGreyedWhenGoneOrScheduledOnALineThatIsNotRunning() {
        #expect(TrainRowWords.isDimmed(isPast: true, dims: .none, isLive: false))
        #expect(TrainRowWords.isDimmed(isPast: false, dims: .scheduled, isLive: false))
        #expect(
            !TrainRowWords.isDimmed(isPast: false, dims: .scheduled, isLive: true),
            "A live train is running, whatever the line says"
        )
        #expect(
            TrainRowWords.isDimmed(isPast: false, dims: .all, isLive: true) && TrainRowWords.isDimmed(isPast: false, dims: .all, isLive: false),
            "From a closed station the live trains are greyed too"
        )
        #expect(
            !TrainRowWords.isDimmed(isPast: false, dims: .none, isLive: false) && !TrainRowWords.isDimmed(isPast: false, dims: .none, isLive: true)
        )
    }

    @Test func theRailsDotSaysLiveGoneOrToCome() {
        #expect(TrainRowWords.railMark(train: onTime, isPast: false) == .upcoming)
        #expect(TrainRowWords.railMark(train: onTime, isPast: true) == .past)
        #expect(TrainRowWords.railMark(train: late, isPast: false) == .live(isLate: true))
        #expect(
            TrainRowWords.railMark(
                train: train("2026-11-24 07:10", live: true),
                isPast: true
            ) == .live(isLate: false),
            "Live comes first"
        )
    }

    @Test func voiceOverReadsTheDepartureThenEachStopItCallsAt() {
        let columns: [Station] = [.newport, .thirtyThirdStreet]
        let cells: [Date?] = [nil, Fixture.date("2026-11-24 07:33")]
        #expect(
            TrainRowWords.spoken(
                onTime,
                columns: columns,
                cells: cells,
                isPast: false
            ) == "Departs 7:10 AM, 33rd Street 7:33 AM"
        )
        #expect(
            TrainRowWords.spoken(
                onTime,
                columns: columns,
                cells: cells,
                isPast: true
            ).hasPrefix("Departed 7:10 AM")
        )
        #expect(
            TrainRowWords.spoken(
                train("2026-11-24 07:10", live: true),
                columns: [],
                cells: [],
                isPast: false
            ) == "Departs 7:10 AM, live"
        )
        #expect(
            TrainRowWords.spoken(
                late,
                columns: [.newport],
                cells: [Fixture.date("2026-11-24 07:21")],
                isPast: false
            )
            == "Departs 7:13 AM, live, 3 minutes late, Newport 7:21 AM"
        )
    }

    @Test func theRouteNoteReadsAndSpeaks() {
        let note = TrainRowWords.routeNote("33rd via Hob")
        #expect(
            note.text == "From here: to 33rd via Hob" && note.spoken == "From here, trains run to 33rd via Hob"
        )
    }

    @Test func aReportSaysWhichTrainAndWhichSchedule() {
        let scheduled = TrainRowWords.report(
            train: onTime,
            origin: .journalSquare,
            target: .thirtyThirdStreet,
            feedVersion: "Effective November 16, 2026"
        )
        #expect(scheduled.subject == "\(AppInfo.name): wrong time, Journal Square to 33rd Street")
        #expect(
            scheduled.details == ["Train: Tue, Nov 24, 2026 7:10 AM from Journal Square to 33rd Street", "Schedule: Effective November 16, 2026"]
        )
        let live = TrainRowWords.report(
            train: late,
            origin: .journalSquare,
            target: .thirtyThirdStreet,
            feedVersion: nil
        )
        #expect(
            live.details == ["Train: Tue, Nov 24, 2026 7:13 AM from Journal Square to 33rd Street (live time)", "Schedule: unknown"]
        )
    }
}

@Suite("The Timeline look's rail")
struct TimelineRailTests {
    private typealias Slot = TrainList.Slot
    private let yellow: [PathLine] = [.journalSquare33], viaHoboken: [PathLine] = [.journalSquare33, .hoboken33]
    private let green: [PathLine] = [.hobokenWorldTrade], red: [PathLine] = [.newarkWorldTrade]

    private func day(_ id: Double) -> Slot { Slot(
        id: id,
        kind: .dayDivider(title: "Day", isToday: false)
    ) }
    private func run(_ id: Double, _ lines: [PathLine]) -> Slot {
        Slot(
            id: id,
            kind: .train(
                train("2026-11-24 07:10"),
                cells: [],
                ride: nil,
                route: ""
            ),
            lines: lines
        )
    }
    private func note(_ id: Double, _ lines: [PathLine]) -> Slot { Slot(
        id: id,
        kind: .trainDivider("33rd"),
        lines: lines
    ) }

    @Test func aDaysRailStartsAtItsFirstTrainAndStopsAtItsLast() {
        let rails = TimelineRail.rails(
            [day(0), run(1, yellow), run(2, yellow), run(3, yellow), day(4), run(5, yellow)]
        )
        #expect(
            rails == [.none, TimelineRail(above: nil, below: yellow), TimelineRail(
                above: yellow,
                below: yellow
            ),
            TimelineRail(above: yellow, below: nil), .none, TimelineRail(above: nil, below: nil)],
            "Nothing above the first train of a day, nothing below its last, and a day's only train is a dot alone"
        )
    }

    @Test func aRouteNoteKeepsTheServiceBeforeItDownToItsLine() {
        let rails = TimelineRail.rails(
            [day(0), run(1, viaHoboken), note(2, yellow), run(3, yellow), run(4, yellow)]
        )
        #expect(rails[1] == TimelineRail(above: nil, below: viaHoboken))
        #expect(
            rails[2] == TimelineRail(above: viaHoboken, below: yellow),
            "The half-and-half rail runs all the way to the note's line"
        )
        #expect(
            rails[3] == TimelineRail(
                above: yellow,
                below: yellow
            ) && rails[4] == TimelineRail(above: yellow, below: nil)
        )
    }

    @Test func withoutANoteEachTrainKeepsItsOwnColoursToItsRowsEdge() {
        // Exchange Place: trains take turns between two lines, with no note between them.
        let rails = TimelineRail.rails([day(0), run(1, green), run(2, red), run(3, green)])
        #expect(rails[1] == TimelineRail(above: nil, below: green))
        #expect(rails[2] == TimelineRail(above: red, below: red))
        #expect(rails[3] == TimelineRail(above: green, below: nil))
    }

    @Test func aNoteThatStartsADayAndAnEmptyDayHaveNoRailAboveOrNone() {
        let slots = [day(0), note(1, yellow), run(2, yellow), day(3), Slot(
            id: 3.5,
            kind: .noTrains
        )]
        let rails = TimelineRail.rails(slots)
        #expect(rails[1] == TimelineRail(above: nil, below: yellow))
        #expect(rails[2] == TimelineRail(above: yellow, below: nil))
        #expect(rails[4] == .none)
    }

    @Test func theTimelineLookAloneHasARailAndEveryLookWithACardItsEdges() {
        let slots = [day(0), run(1, yellow), run(2, yellow), day(3), run(4, yellow)]
        let timeline = SlotLayout(
            slots: slots,
            look: .timeline
        ), plain = SlotLayout(slots: slots, look: .plain)
        #expect(timeline.rails.count == slots.count && plain.rails.isEmpty)
        #expect(
            timeline.sectionEnds == [2] && timeline.sectionStarts == [1, 4] && plain.sectionEnds.isEmpty
        )
    }
}
