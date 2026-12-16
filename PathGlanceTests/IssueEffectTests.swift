import Foundation
import Testing
@testable import PathGlance

/// What an issue does and to whom (`IssueEffect`): one reading of PATH's words that the
/// Trains tab, the stops sheet, the Issues tab and the widgets all ask. The cases are
/// PATH's own alerts word for word (the three of 2026-12-10), the staged scenes, and
/// one sentence for each kind of wording met so far.
@Suite("What an issue does, and to whom")
struct IssueEffectTests {
    typealias Answer = IssueEffect.Answer
    private static let now = Date(timeIntervalSince1970: 1_797_000_000)

    private static func issue(
        _ message: String,
        title: String = "",
        kind: IssueKind = .other,
        lines: [String] = []
    ) -> PathGlance.Issue {
        PathGlance.Issue(
            id: message,
            kind: kind,
            title: title,
            updates: [IssueUpdate(
                id: 1,
                date: now,
                subject: title,
                message: message
            )],
            startedAt: now,
            affectedLines: lines
        )
    }

    static let newport = issue(
        "12:33 AM: All service at Newport temporarily runs from JSQ-bound track. We will issue an update when trains resume service from their normal tracks.",
        title: "Newport - Single-Tracking Down"
    )
    static let fourteenth = issue(
        "12:19 AM: All service at 14 St operates from 33 St-bound track until 5am.",
        title: "14 St Overnight Advisory - Single-Tracking Up"
    )
    static let newark = issue(
        "11:27 PM: Service to/from Newark runs from Platform B (next to Track 1) and Platform C (next to Track 2), and service to/from Harrison runs from WTC-bound track to accommodate construction.",
        title: "NWK-WTC Service Update - Newark and Harrison track/platform changes"
    )
    static let suspended = StagedScene.suspended.issues(now: now)[0]
    static let stopClosed = StagedScene.stopClosed.issues(now: now)[0]
    static let stationClosed = StagedScene.stationClosed.issues(now: now)[0]
    static let between = issue("JSQ-33 is single-tracking between Newport and Christopher Street.")
    static let twoLines = issue(
        "JSQ-33 and HOB-33 delayed up to 20 minutes due to a signal problem.",
        kind: .delay,
        lines: ["JSQ-33", "HOB-33"]
    )
    static let lineAndStop = issue(
        "JSQ-33 delayed. Dispatch has reported a signal problem at Grove St.",
        kind: .delay,
        lines: ["JSQ-33"]
    )
    static let nothingNamed = issue("The customer service line is closed for the holiday.")
    static let directionOnly = issue("Expect crowding on 33 St-bound trains this evening.")
    static let elevator = issue("The elevator at 33rd Street is out of service.", kind: .elevator)
    static let hobokenStop = issue("Hoboken station: the north stairs are closed for repairs.")
    static let measured = PathGlance.Issue(
        id: "live-journalSquare-thirtyThirdStreet-1797000000",
        kind: .delay,
        title: "Delays",
        updates: [IssueUpdate(
            id: 2,
            date: now,
            subject: "",
            message: "Trains are running about 12 minutes late."
        )],
        startedAt: now,
        affectedLines: ["JSQ-33"],
        detected: true
    )

    struct Case: CustomTestStringConvertible, Sendable {
        let name: String
        let issue: PathGlance.Issue
        let from: Station
        let to: Station
        let answer: Answer
        var testDescription: String { "\(name): \(from.rawValue) to \(to.rawValue)" }
    }

    static let cases: [Case] = [
        // A suspended line is suspended along all of it, wherever the cause is.
        Case(
            name: "suspended",
            issue: suspended,
            from: .journalSquare,
            to: .thirtyThirdStreet,
            answer: .lineSuspended
        ),
        Case(
            name: "suspended",
            issue: suspended,
            from: .thirtyThirdStreet,
            to: .journalSquare,
            answer: .lineSuspended
        ),
        Case(
            name: "suspended",
            issue: suspended,
            from: .journalSquare,
            to: .worldTradeCenter,
            answer: .nothing
        ),
        Case(
            name: "suspended, the stop it names seen from another line",
            issue: suspended,
            from: .hoboken,
            to: .worldTradeCenter,
            answer: .nothing
        ),
        // GUESS: Hoboken to 33rd Street is on JSQ-33's list too, so it reads suspended (the live feed then decides).
        Case(
            name: "suspended, via Hoboken",
            issue: suspended,
            from: .hoboken,
            to: .thirtyThirdStreet,
            answer: .lineSuspended
        ),
        // A closed stop: on the way, at the far end, or where you are.
        Case(
            name: "stop closed",
            issue: stopClosed,
            from: .journalSquare,
            to: .thirtyThirdStreet,
            answer: .stopClosed
        ),
        Case(
            name: "stop closed",
            issue: stopClosed,
            from: .hoboken,
            to: .thirtyThirdStreet,
            answer: .stopClosed
        ),
        Case(
            name: "stop closed",
            issue: stopClosed,
            from: .thirtyThirdStreet,
            to: .hoboken,
            answer: .stopClosed
        ),
        Case(
            name: "stop closed",
            issue: stopClosed,
            from: .christopherStreet,
            to: .thirtyThirdStreet,
            answer: .originClosed
        ),
        Case(
            name: "stop closed",
            issue: stopClosed,
            from: .journalSquare,
            to: .worldTradeCenter,
            answer: .nothing
        ),
        Case(
            name: "stop closed",
            issue: stopClosed,
            from: .newport,
            to: .hoboken,
            answer: .nothing
        ),
        Case(
            name: "station closed",
            issue: stationClosed,
            from: .journalSquare,
            to: .thirtyThirdStreet,
            answer: .originClosed
        ),
        Case(
            name: "station closed",
            issue: stationClosed,
            from: .journalSquare,
            to: .newark,
            answer: .originClosed
        ),
        Case(
            name: "station closed",
            issue: stationClosed,
            from: .thirtyThirdStreet,
            to: .journalSquare,
            answer: .destinationClosed
        ),
        Case(
            name: "station closed",
            issue: stationClosed,
            from: .newark,
            to: .worldTradeCenter,
            answer: .stopClosed
        ),
        Case(
            name: "station closed",
            issue: stationClosed,
            from: .hoboken,
            to: .worldTradeCenter,
            answer: .nothing
        ),
        // PATH's three alerts of 2026-12-10.
        Case(
            name: "Newport",
            issue: newport,
            from: .journalSquare,
            to: .thirtyThirdStreet,
            answer: .information
        ),
        Case(
            name: "Newport",
            issue: newport,
            from: .journalSquare,
            to: .worldTradeCenter,
            answer: .nothing
        ),
        Case(
            name: "Newport",
            issue: newport,
            from: .hoboken,
            to: .worldTradeCenter,
            answer: .information
        ),
        Case(
            name: "Newport, at Newport: the station's own",
            issue: newport,
            from: .newport,
            to: .thirtyThirdStreet,
            answer: .nothing
        ),
        Case(
            name: "14 St",
            issue: fourteenth,
            from: .hoboken,
            to: .thirtyThirdStreet,
            answer: .information
        ),
        Case(
            name: "14 St",
            issue: fourteenth,
            from: .journalSquare,
            to: .worldTradeCenter,
            answer: .nothing
        ),
        // A line named with stops off the rider's stretch (the owner, 2026-12-11).
        Case(
            name: "Newark and Harrison",
            issue: newark,
            from: .journalSquare,
            to: .worldTradeCenter,
            answer: .nothing
        ),
        Case(
            name: "Newark and Harrison",
            issue: newark,
            from: .journalSquare,
            to: .newark,
            answer: .information
        ),
        Case(
            name: "Newark and Harrison",
            issue: newark,
            from: .worldTradeCenter,
            to: .newark,
            answer: .information
        ),
        Case(
            name: "Newark and Harrison, a terminal that is your own station",
            issue: newark,
            from: .newark,
            to: .worldTradeCenter,
            answer: .information
        ),
        Case(
            name: "Newark and Harrison",
            issue: newark,
            from: .hoboken,
            to: .thirtyThirdStreet,
            answer: .nothing
        ),
        // "Between X and Y": the two and every stop between, on the line named.
        Case(
            name: "between",
            issue: between,
            from: .journalSquare,
            to: .thirtyThirdStreet,
            answer: .information
        ),
        Case(
            name: "between",
            issue: between,
            from: .hoboken,
            to: .thirtyThirdStreet,
            answer: .information
        ),
        Case(
            name: "between",
            issue: between,
            from: .journalSquare,
            to: .worldTradeCenter,
            answer: .nothing
        ),
        // GUESS: PATH named JSQ-33 only, so Hoboken to World Trade Center, which also calls at Newport, is left out.
        Case(
            name: "between, another line through the same stop",
            issue: between,
            from: .hoboken,
            to: .worldTradeCenter,
            answer: .nothing
        ),
        // Two lines, no stop: the whole of both.
        Case(
            name: "two lines",
            issue: twoLines,
            from: .journalSquare,
            to: .thirtyThirdStreet,
            answer: .delays
        ),
        Case(
            name: "two lines",
            issue: twoLines,
            from: .hoboken,
            to: .thirtyThirdStreet,
            answer: .delays
        ),
        Case(
            name: "two lines",
            issue: twoLines,
            from: .hoboken,
            to: .worldTradeCenter,
            answer: .nothing
        ),
        // A line and one stop: only riders whose stretch has the stop.
        Case(
            name: "line and stop",
            issue: lineAndStop,
            from: .journalSquare,
            to: .thirtyThirdStreet,
            answer: .delays
        ),
        Case(
            name: "line and stop",
            issue: lineAndStop,
            from: .thirtyThirdStreet,
            to: .journalSquare,
            answer: .delays
        ),
        // GUESS: a delay PATH puts at Grove Street is not shown from Hoboken towards 33rd, though PATH says the line is delayed.
        Case(
            name: "line and stop, stop off the stretch",
            issue: lineAndStop,
            from: .hoboken,
            to: .thirtyThirdStreet,
            answer: .nothing
        ),
        Case(
            name: "line and stop",
            issue: lineAndStop,
            from: .journalSquare,
            to: .worldTradeCenter,
            answer: .nothing
        ),
        // Nothing named, or only a direction: no line's.
        Case(
            name: "nothing named",
            issue: nothingNamed,
            from: .journalSquare,
            to: .thirtyThirdStreet,
            answer: .nothing
        ),
        Case(
            name: "direction only",
            issue: directionOnly,
            from: .journalSquare,
            to: .thirtyThirdStreet,
            answer: .nothing
        ),
        // A stop-only issue: down the line it is the line's, at the stop itself the station's.
        Case(
            name: "elevator at a terminal",
            issue: elevator,
            from: .journalSquare,
            to: .thirtyThirdStreet,
            answer: .information
        ),
        Case(
            name: "elevator at a terminal, your own",
            issue: elevator,
            from: .thirtyThirdStreet,
            to: .journalSquare,
            answer: .nothing
        ),
        // GUESS: JSQ-33 lists Hoboken, where it calls only at nights and weekends: an issue there marks Journal Square to 33rd on a weekday too.
        Case(
            name: "Hoboken, via or not",
            issue: hobokenStop,
            from: .journalSquare,
            to: .thirtyThirdStreet,
            answer: .information
        ),
        Case(
            name: "a delay the app measured",
            issue: measured,
            from: .journalSquare,
            to: .thirtyThirdStreet,
            answer: .delays
        ),
        Case(
            name: "a delay the app measured",
            issue: measured,
            from: .journalSquare,
            to: .worldTradeCenter,
            answer: .nothing
        ),
    ]

    @Test(arguments: cases)
    func forARiderFromOneStationToAnother(_ c: Case) {
        #expect(IssueEffect(c.issue).answer(from: c.from, to: c.to) == c.answer)
    }

    @Test func itIsReadOnceFromTheWords() {
        #expect(
            IssueEffect(Self.suspended) == IssueEffect(
                kind: .suspended,
                lines: ["JSQ-33"],
                stops: [.fourteenthStreet]
            )
        )
        #expect(
            IssueEffect(Self.stopClosed) == IssueEffect(
                kind: .closed,
                lines: ["JSQ-33", "HOB-33"],
                stops: [.christopherStreet]
            )
        )
        #expect(
            IssueEffect(Self.stationClosed) == IssueEffect(kind: .closed, stops: [.journalSquare])
        )
        #expect(
            IssueEffect(Self.newport) == IssueEffect(
                kind: .information,
                stops: [.newport],
                toward: .journalSquare
            ),
            "The direction is kept, and is not a place"
        )
        #expect(
            IssueEffect(Self.newark).stops == [.newark, .harrison] && IssueEffect(Self.newark).lines == ["NWK-WTC"]
        )
        let between = IssueEffect(Self.between)
        #expect(
            between.stretch == [.newport, .christopherStreet] && between.stops == [.newport, .hoboken, .christopherStreet],
            "Every stop between the two, on the line named"
        )
        #expect(
            IssueEffect(Self.twoLines).kind == .delayed && IssueEffect(Self.measured) == IssueEffect(kind: .delayed, lines: ["JSQ-33"], stops: [.journalSquare])
        )
        #expect(
            IssueEffect(Self.nothingNamed) == IssueEffect(kind: .information),
            "A closed phone line closes no station"
        )
        #expect(
            IssueEffect(Self.directionOnly).toward == .thirtyThirdStreet && IssueEffect(Self.directionOnly).stops.isEmpty
        )
        #expect(
            IssueEffect.stretches(
                in: "Delays between Grove St and Grove St"
            ) == [] && IssueEffect.stretches(in: "between you and me") == []
        )
        #expect(
            IssueEffect.between(.newark, .hoboken, lines: []) == [.newark, .hoboken],
            "On no one line: just the two"
        )
        #expect(
            IssueEffect.toward(in: "WTC-bound and 33 St-bound trains") == nil,
            "Two directions are no direction"
        )
    }

    @Test func aResolvedSuspensionIsNoLongerOne() {
        // PATH's line list empties when the latest word no longer reports the line.
        var over = Self.suspended
        over.affectedLines = []
        #expect(
            IssueEffect(over).kind == .delayed && IssueEffect(over).answer(
                from: .journalSquare,
                to: .thirtyThirdStreet
            ) != .lineSuspended
        )
    }

    @Test func everyStopOfASuspendedLineIsSuspendedAndAClosedStationIsClosedOnEveryLine() {
        let suspended = IssueEffect(Self.suspended), closed = IssueEffect(Self.stopClosed)
        for stop in PathLines.stations["JSQ-33"] ?? [] { #expect(
            suspended.status(at: stop, on: ["JSQ-33"]) == .suspended
        ) }
        #expect(
            suspended.status(at: .journalSquare, on: ["NWK-WTC"]) == nil,
            "Journal Square on another line is not suspended"
        )
        #expect(
            suspended.suspends(
                "JSQ-33"
            ) && !suspended.suspends("HOB-33") && !closed.suspends("JSQ-33")
        )
        #expect(
            closed.status(
                at: .christopherStreet,
                on: ["HOB-33"]
            ) == .closed && closed.status(at: .ninthStreet, on: ["HOB-33"]) == nil
        )
        #expect(
            IssueEffect(Self.lineAndStop).status(at: .groveStreet, on: ["JSQ-33"]) == nil,
            "A delay closes nothing"
        )
        #expect(
            [suspended, closed].status(at: .christopherStreet, on: ["JSQ-33"]) == .suspended,
            "Suspended outweighs closed"
        )
        #expect(
            [IssueEffect]().status(at: .newport, on: ["JSQ-33"]) == nil && [IssueEffect]().answer(from: .newark, to: .worldTradeCenter) == .nothing
        )
        #expect(
            IssueEffect.StopStatus.suspended.word == "Suspended" && IssueEffect.StopStatus.closed.word == "Closed"
        )
        #expect(
            IssueEffect(
                kind: .suspended,
                lines: ["NO-SUCH"]
            ).status(at: .newark, on: ["NO-SUCH"]) == nil,
            "A code that is no line has no stops"
        )
        // A delay the app measured carries its trip in its id; an id that is not one says nothing.
        let odd = PathGlance.Issue(
            id: "live-nowhere",
            kind: .delay,
            title: "Delays",
            updates: [],
            startedAt: Self.now,
            detected: true
        )
        #expect(
            IssueMatcher.place(of: odd) == IssuePlace() && IssueEffect(odd) == IssueEffect(
                kind: .delayed
            )
        )
    }

    @Test func theHeaviestAnswerWinsAndSaysWhatStandsOnTheTab() {
        let both = [IssueEffect(
            Self.stopClosed
        ), IssueEffect(Self.suspended), IssueEffect(Self.newport)]
        #expect(both.answer(from: .journalSquare, to: .thirtyThirdStreet) == .lineSuspended)
        #expect(
            Answer.lineSuspended.statusWord == "Suspended" && Answer.originClosed.statusWord == "Closed" && Answer.destinationClosed.statusWord == "Closed"
        )
        #expect(
            Answer.stopClosed.statusWord == nil && Answer.delays.statusWord == nil && Answer.information.statusWord == nil && Answer.nothing.statusWord == nil
        )
        #expect(
            Answer.lineSuspended.dimsTrains && Answer.originClosed.dimsTrains && !Answer.destinationClosed.dimsTrains && !Answer.stopClosed.dimsTrains
        )
        #expect(
            IssueEffect.Kind.information < .delayed && IssueEffect.Kind.delayed < .closed && IssueEffect.Kind.closed < .suspended
        )
        #expect(
            IssueEffect(
                kind: .closed,
                stops: [.newark]
            ).answer(from: .newark, to: .hoboken) == .originClosed,
            "No line runs between the two: the station's own answer"
        )
        #expect(
            IssueEffect(kind: .delayed, stops: [.newark]).answer(from: .newark, to: .hoboken) == .delays && IssueEffect(kind: .information, stops: [.newark]).answer(from: .newark, to: .hoboken) == .information
        )
        #expect(IssueEffect(kind: .information).answer(from: .newark, to: .hoboken) == .nothing)
        #expect(
            IssueEffect.trip(from: .thirtyThirdStreet, to: .hoboken, on: "HOB-33").first == .thirtyThirdStreet && IssueEffect.trip(from: .newark, to: .hoboken, on: "HOB-33").isEmpty
        )
        // A suspension that names another line but a stop on mine reads as delays there.
        #expect(
            IssueEffect(
                kind: .suspended,
                lines: ["HOB-33"],
                stops: [.christopherStreet]
            ).answer(from: .hoboken, to: .worldTradeCenter) == .nothing
        )
    }

    @Test func theTrainsTabSaysClosedAndGreysTheRowsOfAClosedStation() {
        let closed = [Self.stationClosed]
        #expect(
            TrainsBoard.answer(
                origin: .journalSquare,
                target: .thirtyThirdStreet,
                issues: closed
            ) == .originClosed
        )
        #expect(TrainsBoard.answer(origin: .journalSquare, target: nil, issues: closed) == .nothing)
        #expect(
            TrainsBoard.tabWait(
                next: nil,
                now: Self.now,
                closure: .originClosed
            ) == ("Closed", .suspended)
        )
        #expect(
            TrainsBoard.tabWait(
                next: nil,
                now: Self.now,
                closure: .destinationClosed
            ) == ("Closed", .suspended),
            "The destination closed says so on its tab"
        )
        #expect(
            TrainsBoard.tabWait(
                next: nil,
                now: Self.now,
                closure: .stopClosed
            ) == ("No trains", .none),
            "A stop on the way leaves the wait"
        )
        #expect(
            TrainsBoard.tabWait(
                next: nil,
                now: Self.now,
                status: .suspended,
                closure: .originClosed
            ).text == "Suspended"
        )
        #expect(
            TrainsBoard.dimsTrains(status: nil, answer: .originClosed) == .all,
            "The owner, 2026-12-11: live trains at your own closed station are greyed like the rest"
        )
        #expect(TrainsBoard.dimsTrains(status: .suspended, answer: .originClosed) == .all)
        #expect(
            TrainsBoard.dimsTrains(status: .noLive, answer: .nothing) == .scheduled && TrainsBoard.dimsTrains(status: nil, answer: .lineSuspended) == .scheduled
        )
        #expect(
            TrainsBoard.dimsTrains(status: nil, answer: .destinationClosed) == .none && TrainsBoard.dimsTrains(status: nil, answer: .stopClosed) == .none
        )
    }

    @Test func aTrainsStopsCarryTheStatusAndWhatComesAfterAClosedStopIsOnlyTheSchedules() {
        let at = { (minutes: Double) in Self.now.addingTimeInterval(minutes * 60) }
        let stops: [(station: Station, time: Date)] = [(.groveStreet, at(3)), (.newport, at(6)), (.christopherStreet, at(12)), (.ninthStreet, at(14)), (.thirtyThirdStreet, at(20))]
        func rows(_ issues: [PathGlance.Issue], live: Bool = false) -> [TrainStops.Row] {
            TrainStops.rows(
                origin: .journalSquare,
                departs: Self.now,
                stops: stops,
                target: .thirtyThirdStreet,
                effects: issues.map(IssueEffect.init),
                isLive: live
            )
        }
        let plain = rows([])
        #expect(
            plain.map(\.station) == [.journalSquare, .groveStreet, .newport, .christopherStreet, .ninthStreet, .thirtyThirdStreet]
        )
        #expect(
            plain.allSatisfy { $0.status == nil && !$0.isScheduleOnly } && plain.map(\.isEnd) == [true, false, false, false, false, true]
        )
        let closed = rows([Self.stopClosed])
        #expect(closed.map(\.status) == [nil, nil, nil, .closed, nil, nil])
        #expect(
            closed.map(\.isScheduleOnly) == [false, false, false, false, true, true],
            "After the closed stop the times are the schedule's, and say so"
        )
        #expect(closed.map(\.time) == plain.map(\.time), "No time is made up")
        #expect(
            rows([Self.stopClosed], live: true).allSatisfy { !$0.isScheduleOnly },
            "A live train's times are PATH's"
        )
        #expect(rows([Self.suspended]).allSatisfy { $0.status == .suspended && !$0.isScheduleOnly })
        let own = rows([Self.stationClosed])
        #expect(
            own[0].status == .closed && own.dropFirst().allSatisfy { $0.status == nil && $0.isScheduleOnly }
        )
        #expect(
            TrainStops.spoken(
                closed[3],
                time: "6:12 PM"
            ) == "Christopher Street, Closed, scheduled 6:12 PM"
        )
        #expect(
            TrainStops.spoken(closed[4], time: "6:14 PM") == "9th Street, 6:14 PM, scheduled" && TrainStops.spoken(plain[1], time: "6:03 PM") == "Grove Street, 6:03 PM"
        )
        #expect(TrainStops.scheduledWord == "Scheduled")
    }

    @Test func onTheIssuesTabASuspendedLineIsOneCardAboveItsStopsWithEveryStopMarked() {
        let strip = IssueBoard.strip("JSQ-33", issues: [Self.suspended])
        #expect(
            strip.wholeLine.map(\.id) == [Self.suspended.id],
            "Not hung on 14th Street, which the text only names as the cause"
        )
        #expect(
            strip.stops.allSatisfy { $0.issues.isEmpty && $0.status == .suspended && $0.statusWord(muted: []) == "Suspended" }
        )
        #expect(
            strip.stops.first?.marked(muted: [])?.id == Self.suspended.id && strip.stops.first?.marked(muted: [.suspension]) == nil
        )
        #expect(strip.stops.first?.statusWord(muted: [.suspension]) == nil, "Muted: no word")
        let other = IssueBoard.strip("NWK-WTC", issues: [Self.suspended])
        #expect(other.wholeLine.isEmpty && other.stops.allSatisfy { $0.status == nil })
        let closed = IssueBoard.strip("HOB-33", issues: [Self.stopClosed])
        #expect(closed.wholeLine.isEmpty, "A closed station stays on its stop")
        #expect(closed.stops.filter { $0.status == .closed }.map(\.station) == [.christopherStreet])
        #expect(
            closed.stops.first { $0.station == .christopherStreet }?.issues.map(\.id) == [Self.stopClosed.id]
        )
    }

    @Test func theWordsForAClosedStation() {
        #expect(
            IssueWording.saysClosed(
                "Christopher Street station is closed due to a water main break."
            )
        )
        #expect(
            IssueWording.saysClosed("Trains are bypassing Journal Square.") && IssueWording.saysClosed("Journal Square station remains closed.")
        )
        #expect(
            !IssueWording.saysClosed(
                "The elevator at Grove Street is closed."
            ) && !IssueWording.saysClosed("JSQ-33 is single-tracking.")
        )
        #expect(!IssueWording.saysClosed("JSQ-33 service is suspended."))
    }

    // MARK: Stretches

    /// PATH's own words of 2026-11 (the Dock Bridge incident and a signal problem), then one sentence for each other way a stretch can be written.
    static let dockBridge = issue(
        "PATHAlert Update: NWK-HAR suspended. HAR-WTC, JSQ-33 via HOB operating. Amtrak investigating signal issue on Dock Bridge between NWK, HAR. NJT rail is cross honoring PATH at HOB, NWK, NYPS.",
        title: "PATHAlert Update - Amtrak Dock Bridge",
        kind: .suspension
    )
    static let signalBetween = issue(
        "09:19 AM: NWK-WTC delayed. Dispatch has reported signal problem between HAR, JSQ.\n\nAlternate Travel: https://www.panynj.gov/path_alt",
        title: "PATHAlert: Signal Problem",
        kind: .delay,
        lines: ["NWK-WTC"]
    )

    struct Wording: CustomTestStringConvertible, Sendable {
        let text: String
        let stretches: [[Station]]
        var testDescription: String { text }
    }

    static let wordings: [Wording] = [
        Wording(
            text: "Dispatch has reported signal problem between HAR, JSQ.",
            stretches: [[.harrison, .journalSquare]]
        ),
        Wording(
            text: "NWK-HAR suspended. HAR-WTC, JSQ-33 via HOB operating.",
            stretches: [[.newark, .harrison], [.harrison, .worldTradeCenter]]
        ),
        Wording(
            text: "JSQ-33 is single-tracking between Newport and Christopher Street.",
            stretches: [[.newport, .christopherStreet]]
        ),
        Wording(
            text: "Delays at all stations between Grove St & Exchange Place.",
            stretches: [[.groveStreet, .exchangePlace]]
        ),
        Wording(
            text: "No service between Journal Square station and Newark.",
            stretches: [[.journalSquare, .newark]]
        ),
        Wording(
            text: "Trains are running with delays from Hoboken to 33rd Street.",
            stretches: [[.hoboken, .thirtyThirdStreet]]
        ),
        Wording(
            text: "Service is suspended Christopher St through 14 St.",
            stretches: [[.christopherStreet, .fourteenthStreet]]
        ),
        Wording(
            text: "9 St thru 23 St stations affected.",
            stretches: [[.ninthStreet, .twentyThirdStreet]]
        ),
        Wording(text: "Suspended: Newport – Hoboken.", stretches: [[.newport, .hoboken]]),
        Wording(
            text: "Delays EXPL-WTC and between WTC and Exchange Pl.",
            stretches: [[.worldTradeCenter, .exchangePlace]]
        ),
        Wording(
            text: "33 St-bound trains from Newport are delayed.",
            stretches: [[.newport, .thirtyThirdStreet]]
        ),
        Wording(
            text: "WTC bound service from Harrison is delayed; also Grove St to Newport.",
            stretches: [[.harrison, .worldTradeCenter], [.groveStreet, .newport]]
        ),
        // Not stretches.
        Wording(text: "JSQ-33 delayed. NWK-WTC running.", stretches: []),
        Wording(
            text: "All service at Newport temporarily runs from JSQ-bound track.",
            stretches: []
        ),
        Wording(
            text: "PATH Journal Square elevator between mezzanine and tracks 1 and 2 (trains to 33 St and World Trade Center) is temporarily out of service.",
            stretches: []
        ),
        Wording(text: "NJT rail is cross honoring PATH at HOB, NWK, NYPS.", stretches: []),
        Wording(text: "9 St and 23 St stations usually closed, will remain open.", stretches: []),
        Wording(
            text: "Elevators at HOB & EXPL will be closed due to severe weather.",
            stretches: []
        ),
        Wording(text: "Service to/from Newark runs from Platform B.", stretches: []),
    ]

    @Test(arguments: wordings)
    func aStretchIsReadHoweverPathWritesIt(_ wording: Wording) {
        #expect(IssueEffect.stretches(in: wording.text) == wording.stretches)
    }

    static let stretchCases: [Case] = [
        // "NWK-HAR suspended": only trips that run along it are suspended.
        Case(
            name: "a stretch suspended",
            issue: dockBridge,
            from: .journalSquare,
            to: .newark,
            answer: .lineSuspended
        ),
        Case(
            name: "a stretch suspended",
            issue: dockBridge,
            from: .newark,
            to: .worldTradeCenter,
            answer: .lineSuspended
        ),
        Case(
            name: "a stretch suspended",
            issue: dockBridge,
            from: .harrison,
            to: .newark,
            answer: .lineSuspended
        ),
        Case(
            name: "a stretch suspended, touched at one end only",
            issue: dockBridge,
            from: .harrison,
            to: .worldTradeCenter,
            answer: .delays
        ),
        Case(
            name: "a stretch suspended, the rest of the line",
            issue: dockBridge,
            from: .journalSquare,
            to: .worldTradeCenter,
            answer: .nothing
        ),
        Case(
            name: "a stretch suspended, another line",
            issue: dockBridge,
            from: .journalSquare,
            to: .thirtyThirdStreet,
            answer: .nothing
        ),
        Case(
            name: "a stretch suspended, Hoboken is only the way round",
            issue: dockBridge,
            from: .hoboken,
            to: .worldTradeCenter,
            answer: .nothing
        ),
        // "between HAR, JSQ" on a delayed line: riders whose way shares a stop with it.
        Case(
            name: "a stretch delayed",
            issue: signalBetween,
            from: .journalSquare,
            to: .newark,
            answer: .delays
        ),
        Case(
            name: "a stretch delayed",
            issue: signalBetween,
            from: .newark,
            to: .worldTradeCenter,
            answer: .delays
        ),
        Case(
            name: "a stretch delayed, sharing its end",
            issue: signalBetween,
            from: .journalSquare,
            to: .worldTradeCenter,
            answer: .delays
        ),
        Case(
            name: "a stretch delayed",
            issue: signalBetween,
            from: .groveStreet,
            to: .worldTradeCenter,
            answer: .nothing
        ),
        Case(
            name: "a stretch delayed, another line at the same station",
            issue: signalBetween,
            from: .journalSquare,
            to: .thirtyThirdStreet,
            answer: .nothing
        ),
    ]

    @Test(arguments: stretchCases)
    func aStretchAffectsTheRidersWhoseWaySharesIt(_ c: Case) {
        #expect(IssueEffect(c.issue).answer(from: c.from, to: c.to) == c.answer)
    }

    @Test func aStretchIsEveryStopBetweenItsEndsOnEachLineThatHasBoth() {
        let dock = IssueEffect(Self.dockBridge)
        #expect(
            dock == IssueEffect(
                kind: .suspended,
                lines: ["NWK-WTC"],
                stops: [.newark, .harrison],
                stretches: [[.newark, .harrison]],
                isPartial: true
            ),
            "Only the sentence that says suspended gives the stretch: HAR-WTC is operating, and the fare notes name no place"
        )
        #expect(
            dock.stretch == [.newark, .harrison] && !dock.suspends("NWK-WTC"),
            "Not the whole line: no whole-line card"
        )
        #expect(
            dock.status(at: .harrison, on: ["NWK-WTC"]) == .suspended && dock.status(
                at: .journalSquare,
                on: ["NWK-WTC"]
            ) == nil
        )
        #expect(
            IssueEffect(Self.signalBetween).stops == [.harrison, .journalSquare] && IssueEffect(kind: .information).stretch.isEmpty
        )
        // Journal Square to Grove Street is on two lines; a named line keeps it to that one, and both give the same stops here.
        #expect(
            IssueEffect.between(
                .journalSquare,
                .exchangePlace,
                lines: ["NWK-WTC"]
            ) == [.journalSquare, .groveStreet, .exchangePlace]
        )
        #expect(
            IssueEffect.between(.hoboken, .thirtyThirdStreet, lines: []).count == 6,
            "On HOB-33 and JSQ-33 alike"
        )
        #expect(
            IssueEffect.between(
                .newport,
                .christopherStreet,
                lines: ["NWK-WTC"]
            ) == [.newport, .hoboken, .christopherStreet],
            "The line named has neither: any line that has both"
        )
        // Ends no line joins fall back to the two stations as places.
        #expect(IssueEffect.between(.newark, .hoboken, lines: []) == [.newark, .hoboken])
        let apart = IssueEffect(Self.issue("Delays between Newark and Hoboken.", kind: .delay))
        #expect(apart.stretches == [[.newark, .hoboken]] && apart.stops == [.newark, .hoboken])
        // An ended incident is not a suspension of anything, and an older stretch is kept when the latest word has none.
        var ended = Self.dockBridge
        ended.endedAt = Self.now
        #expect(IssueEffect(ended).kind != .suspended)
        var later = Self.signalBetween
        later.updates.append(
            IssueUpdate(
                id: 2,
                date: Self.now,
                subject: "PATHAlert Update: Signal Problem",
                message: "NWK-WTC delays continue."
            )
        )
        #expect(IssueEffect(later).stretches == [[.harrison, .journalSquare]])
        #expect(IssueEffect.sentences(of: "One. Two\nThree.  ") == ["One", "Two", "Three"])
        #expect(
            IssueEffect.regex("(").numberOfCaptureGroups == 0 && IssueEffect.regex("(a)(b)").numberOfCaptureGroups == 2,
            "A pattern that cannot be compiled finds nothing"
        )
    }

    @Test func whatIsNotWhereTheIssueIsIsLeftOut() {
        func stations(_ text: String) -> Set<Station> { IssueMatcher.place(in: text).stations }
        #expect(
            stations(
                "JSQ-33 via HOB delayed. Train experiencing network communication problems at JSQ."
            ) == [.journalSquare],
            "Via Hoboken is how it runs"
        )
        #expect(
            stations(
                "PATH Newport elevator between mezzanine and Platform A (trains to 33 St and Hoboken) is temporarily out of service."
            ) == [.newport]
        )
        #expect(
            stations(
                "NWK-WTC delays continue. NJT rail is cross honoring PATH at HOB, NYPS, NWK."
            ).isEmpty
        )
        #expect(
            stations(
                "HOB-33 resuming with delays. Crews have corrected the discovered track condition at HOB. NWK-WTC, JSQ-33 via HOB NJT Rail: HOB, NY Penn HBLR: HOB, NWPT, EXPL"
            ) == [.hoboken]
        )
        #expect(
            stations(
                "9 St and 23 St stations close every night. Please use Christopher St, 14 St, or 33 St stations."
            ) == [.ninthStreet, .twentyThirdStreet]
        )
        #expect(
            stations(
                "Signal problem between HAR, JSQ. Alternate Travel: NWPT"
            ) == [.harrison, .journalSquare]
        )
        #expect(
            stations(
                "Elevators at HOB & EXPL, and at Ex Pl"
            ) == [.hoboken, .exchangePlace] && stations("Delays at NWPT") == [.newport],
            "PATH's short forms"
        )
    }

    @Test func aClosureWithADateIsPlannedAndClosesNothingNow() {
        let drill = Self.issue(
            "9 St Station closed Sun, Dec 6, 3-9 AM, for an emergency response drill conducted by the Port Authority and FDNY.",
            title: "Emergency Response Drill -  9 St & 14 St stations, Sunday, Dec 6, 3-9am"
        )
        #expect(
            IssueEffect(drill).kind == .information && IssueEffect(drill).answer(
                from: .ninthStreet,
                to: .thirtyThirdStreet
            ) != .originClosed
        )
        #expect(
            IssueWording.namesDate("Closures resume 11:59pm Monday, November 30, 2026.") && IssueWording.namesDate("Sept. 4") && !IssueWording.namesDate("Journal Square station is closed.") && !IssueWording.namesDate("March on")
        )
    }

    @Test func aSuspensionThatHasMovedOnToDelaysIsDelays() {
        var issue = Self.suspended
        issue.updates.append(
            IssueUpdate(
                id: 903,
                date: Self.now,
                subject: "PATHAlert Update",
                message: "JSQ-33 resuming with delays."
            )
        )
        issue.affectedLines = ["JSQ-33"]
        #expect(
            IssueEffect(issue).kind == .delayed && IssueEffect(issue).answer(
                from: .journalSquare,
                to: .thirtyThirdStreet
            ) == .delays
        )
        let bare = PathGlance.Issue(
            id: "bare",
            kind: .suspension,
            title: "Suspended",
            updates: [],
            startedAt: Self.now,
            affectedLines: ["JSQ-33"]
        )
        #expect(
            IssueEffect(bare).kind == .suspended,
            "With no update to read, the kind is all there is"
        )
    }

    // MARK: Every real alert

    /// One line for one reading: the incident, which update it stood at, and what the model made of it.
    static func reading(_ alert: RealAlerts.Alert, through count: Int) -> String {
        let updates = alert.updates.prefix(count).enumerated().map { IssueUpdate(
            id: $0.offset,
            date: now.addingTimeInterval(Double($0.offset) * 60),
            subject: $0.element.subject,
            message: $0.element.message
        ) }
        let issue = PathGlance.Issue(
            id: alert.id,
            kind: alert.kind,
            title: alert.title,
            updates: updates,
            startedAt: now,
            affectedLines: PathLines.affected(in: updates.last?.message ?? "")
        )
        // At a fixed moment, so a dated closure reads the same whenever the test runs.
        let effect = IssueEffect(issue, now: now)
        func names(
            _ stations: [Station]
        ) -> String { stations.map(\.rawValue).joined(separator: ",") }
        let stops = names(Station.allCases.filter(effect.stops.contains))
        let stretches = effect.stretches.map { names($0) }.joined(separator: ";")
        return "\(alert.id)#\(count) \(effect.kind)\(effect.isPartial ? " partial" : "") lines=[\(effect.lines.sorted().joined(separator: ","))] stops=[\(stops)] stretches=[\(stretches)] toward=\(effect.toward?.rawValue ?? "-")"
    }

    static var readings: [String] {
        RealAlerts.all.flatMap { alert in (1...alert.updates.count).map { reading(
            alert,
            through: $0
        ) } }
    }

    @Test func everyStoredAlertOfPathsReadsAsItDidWhenItWasLookedOver() {
        let now = Self.readings
        try? now.joined(separator: "\n").write(
            toFile: "/tmp/pathglance-shots/real-readings.txt",
            atomically: true,
            encoding: .utf8
        )
        #expect(
            RealAlerts.all.count == 100 && now.count == 134 && RealAlertReadings.all.count == 134
        )
        for (read, kept) in zip(now, RealAlertReadings.all) where read != kept {
            Testing.Issue.record(
                "An alert of PATH's now reads differently.\n  was: \(kept)\n  now: \(read)"
            )
        }
    }
}
