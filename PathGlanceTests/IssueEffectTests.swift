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

    private static func issue(_ message: String, title: String = "", kind: IssueKind = .other, lines: [String] = []) -> PathGlance.Issue {
        PathGlance.Issue(id: message, kind: kind, title: title, updates: [IssueUpdate(id: 1, date: now, subject: title, message: message)],
                         startedAt: now, affectedLines: lines)
    }

    static let newport = issue("12:33 AM: All service at Newport temporarily runs from JSQ-bound track. We will issue an update when trains resume service from their normal tracks.",
                               title: "Newport - Single-Tracking Down")
    static let fourteenth = issue("12:19 AM: All service at 14 St operates from 33 St-bound track until 5am.", title: "14 St Overnight Advisory - Single-Tracking Up")
    static let newark = issue("11:27 PM: Service to/from Newark runs from Platform B (next to Track 1) and Platform C (next to Track 2), and service to/from Harrison runs from WTC-bound track to accommodate construction.",
                              title: "NWK-WTC Service Update - Newark and Harrison track/platform changes")
    static let suspended = StagedScene.suspended.issues(now: now)[0]
    static let stopClosed = StagedScene.stopClosed.issues(now: now)[0]
    static let stationClosed = StagedScene.stationClosed.issues(now: now)[0]
    static let between = issue("JSQ-33 is single-tracking between Newport and Christopher Street.")
    static let twoLines = issue("JSQ-33 and HOB-33 delayed up to 20 minutes due to a signal problem.", kind: .delay, lines: ["JSQ-33", "HOB-33"])
    static let lineAndStop = issue("JSQ-33 delayed. Dispatch has reported a signal problem at Grove St.", kind: .delay, lines: ["JSQ-33"])
    static let nothingNamed = issue("The customer service line is closed for the holiday.")
    static let directionOnly = issue("Expect crowding on 33 St-bound trains this evening.")
    static let elevator = issue("The elevator at 33rd Street is out of service.", kind: .elevator)
    static let hobokenStop = issue("Hoboken station: the north stairs are closed for repairs.")
    static let measured = PathGlance.Issue(id: "live-journalSquare-thirtyThirdStreet-1797000000", kind: .delay, title: "Delays",
                                           updates: [IssueUpdate(id: 2, date: now, subject: "", message: "Trains are running about 12 minutes late.")],
                                           startedAt: now, affectedLines: ["JSQ-33"], detected: true)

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
        Case(name: "suspended", issue: suspended, from: .journalSquare, to: .thirtyThirdStreet, answer: .lineSuspended),
        Case(name: "suspended", issue: suspended, from: .thirtyThirdStreet, to: .journalSquare, answer: .lineSuspended),
        Case(name: "suspended", issue: suspended, from: .journalSquare, to: .worldTradeCenter, answer: .nothing),
        Case(name: "suspended, the stop it names seen from another line", issue: suspended, from: .hoboken, to: .worldTradeCenter, answer: .nothing),
        // GUESS: Hoboken to 33rd Street is on JSQ-33's list too, so it reads suspended (the live feed then decides).
        Case(name: "suspended, via Hoboken", issue: suspended, from: .hoboken, to: .thirtyThirdStreet, answer: .lineSuspended),
        // A closed stop: on the way, at the far end, or where you are.
        Case(name: "stop closed", issue: stopClosed, from: .journalSquare, to: .thirtyThirdStreet, answer: .stopClosed),
        Case(name: "stop closed", issue: stopClosed, from: .hoboken, to: .thirtyThirdStreet, answer: .stopClosed),
        Case(name: "stop closed", issue: stopClosed, from: .thirtyThirdStreet, to: .hoboken, answer: .stopClosed),
        Case(name: "stop closed", issue: stopClosed, from: .christopherStreet, to: .thirtyThirdStreet, answer: .originClosed),
        Case(name: "stop closed", issue: stopClosed, from: .journalSquare, to: .worldTradeCenter, answer: .nothing),
        Case(name: "stop closed", issue: stopClosed, from: .newport, to: .hoboken, answer: .nothing),
        Case(name: "station closed", issue: stationClosed, from: .journalSquare, to: .thirtyThirdStreet, answer: .originClosed),
        Case(name: "station closed", issue: stationClosed, from: .journalSquare, to: .newark, answer: .originClosed),
        Case(name: "station closed", issue: stationClosed, from: .thirtyThirdStreet, to: .journalSquare, answer: .destinationClosed),
        Case(name: "station closed", issue: stationClosed, from: .newark, to: .worldTradeCenter, answer: .stopClosed),
        Case(name: "station closed", issue: stationClosed, from: .hoboken, to: .worldTradeCenter, answer: .nothing),
        // PATH's three alerts of 2026-12-10.
        Case(name: "Newport", issue: newport, from: .journalSquare, to: .thirtyThirdStreet, answer: .information),
        Case(name: "Newport", issue: newport, from: .journalSquare, to: .worldTradeCenter, answer: .nothing),
        Case(name: "Newport", issue: newport, from: .hoboken, to: .worldTradeCenter, answer: .information),
        Case(name: "Newport, at Newport: the station's own", issue: newport, from: .newport, to: .thirtyThirdStreet, answer: .nothing),
        Case(name: "14 St", issue: fourteenth, from: .hoboken, to: .thirtyThirdStreet, answer: .information),
        Case(name: "14 St", issue: fourteenth, from: .journalSquare, to: .worldTradeCenter, answer: .nothing),
        // A line named with stops off the rider's stretch (the owner, 2026-12-11).
        Case(name: "Newark and Harrison", issue: newark, from: .journalSquare, to: .worldTradeCenter, answer: .nothing),
        Case(name: "Newark and Harrison", issue: newark, from: .journalSquare, to: .newark, answer: .information),
        Case(name: "Newark and Harrison", issue: newark, from: .worldTradeCenter, to: .newark, answer: .information),
        Case(name: "Newark and Harrison, a terminal that is your own station", issue: newark, from: .newark, to: .worldTradeCenter, answer: .information),
        Case(name: "Newark and Harrison", issue: newark, from: .hoboken, to: .thirtyThirdStreet, answer: .nothing),
        // "Between X and Y": the two and every stop between, on the line named.
        Case(name: "between", issue: between, from: .journalSquare, to: .thirtyThirdStreet, answer: .information),
        Case(name: "between", issue: between, from: .hoboken, to: .thirtyThirdStreet, answer: .information),
        Case(name: "between", issue: between, from: .journalSquare, to: .worldTradeCenter, answer: .nothing),
        // GUESS: PATH named JSQ-33 only, so Hoboken to World Trade Center, which also calls at Newport, is left out.
        Case(name: "between, another line through the same stop", issue: between, from: .hoboken, to: .worldTradeCenter, answer: .nothing),
        // Two lines, no stop: the whole of both.
        Case(name: "two lines", issue: twoLines, from: .journalSquare, to: .thirtyThirdStreet, answer: .delays),
        Case(name: "two lines", issue: twoLines, from: .hoboken, to: .thirtyThirdStreet, answer: .delays),
        Case(name: "two lines", issue: twoLines, from: .hoboken, to: .worldTradeCenter, answer: .nothing),
        // A line and one stop: only riders whose stretch has the stop.
        Case(name: "line and stop", issue: lineAndStop, from: .journalSquare, to: .thirtyThirdStreet, answer: .delays),
        Case(name: "line and stop", issue: lineAndStop, from: .thirtyThirdStreet, to: .journalSquare, answer: .delays),
        // GUESS: a delay PATH puts at Grove Street is not shown from Hoboken towards 33rd, though PATH says the line is delayed.
        Case(name: "line and stop, stop off the stretch", issue: lineAndStop, from: .hoboken, to: .thirtyThirdStreet, answer: .nothing),
        Case(name: "line and stop", issue: lineAndStop, from: .journalSquare, to: .worldTradeCenter, answer: .nothing),
        // Nothing named, or only a direction: no line's.
        Case(name: "nothing named", issue: nothingNamed, from: .journalSquare, to: .thirtyThirdStreet, answer: .nothing),
        Case(name: "direction only", issue: directionOnly, from: .journalSquare, to: .thirtyThirdStreet, answer: .nothing),
        // A stop-only issue: down the line it is the line's, at the stop itself the station's.
        Case(name: "elevator at a terminal", issue: elevator, from: .journalSquare, to: .thirtyThirdStreet, answer: .information),
        Case(name: "elevator at a terminal, your own", issue: elevator, from: .thirtyThirdStreet, to: .journalSquare, answer: .nothing),
        // GUESS: JSQ-33 lists Hoboken, where it calls only at nights and weekends: an issue there marks Journal Square to 33rd on a weekday too.
        Case(name: "Hoboken, via or not", issue: hobokenStop, from: .journalSquare, to: .thirtyThirdStreet, answer: .information),
        Case(name: "a delay the app measured", issue: measured, from: .journalSquare, to: .thirtyThirdStreet, answer: .delays),
        Case(name: "a delay the app measured", issue: measured, from: .journalSquare, to: .worldTradeCenter, answer: .nothing),
    ]

    @Test(arguments: cases)
    func forARiderFromOneStationToAnother(_ c: Case) {
        #expect(IssueEffect(c.issue).answer(from: c.from, to: c.to) == c.answer)
    }

    @Test func itIsReadOnceFromTheWords() {
        #expect(IssueEffect(Self.suspended) == IssueEffect(kind: .suspended, lines: ["JSQ-33"], stops: [.fourteenthStreet]))
        #expect(IssueEffect(Self.stopClosed) == IssueEffect(kind: .closed, lines: ["JSQ-33", "HOB-33"], stops: [.christopherStreet]))
        #expect(IssueEffect(Self.stationClosed) == IssueEffect(kind: .closed, stops: [.journalSquare]))
        #expect(IssueEffect(Self.newport) == IssueEffect(kind: .information, stops: [.newport], toward: .journalSquare), "The direction is kept, and is not a place")
        #expect(IssueEffect(Self.newark).stops == [.newark, .harrison] && IssueEffect(Self.newark).lines == ["NWK-WTC"])
        let between = IssueEffect(Self.between)
        #expect(between.stretch == [.newport, .christopherStreet] && between.stops == [.newport, .hoboken, .christopherStreet], "Every stop between the two, on the line named")
        #expect(IssueEffect(Self.twoLines).kind == .delayed && IssueEffect(Self.measured) == IssueEffect(kind: .delayed, lines: ["JSQ-33"], stops: [.journalSquare]))
        #expect(IssueEffect(Self.nothingNamed) == IssueEffect(kind: .information), "A closed phone line closes no station")
        #expect(IssueEffect(Self.directionOnly).toward == .thirtyThirdStreet && IssueEffect(Self.directionOnly).stops.isEmpty)
        #expect(IssueEffect.stretch(in: "Delays between Grove St and Grove St") == [] && IssueEffect.stretch(in: "between you and me") == [])
        #expect(IssueEffect.between(.newark, .hoboken, lines: []) == [.newark, .hoboken], "On no one line: just the two")
        #expect(IssueEffect.toward(in: "WTC-bound and 33 St-bound trains") == nil, "Two directions are no direction")
    }

    @Test func aResolvedSuspensionIsNoLongerOne() {
        // PATH's line list empties when the latest word no longer reports the line.
        var over = Self.suspended
        over.affectedLines = []
        #expect(IssueEffect(over).kind == .delayed && IssueEffect(over).answer(from: .journalSquare, to: .thirtyThirdStreet) != .lineSuspended)
    }

    @Test func everyStopOfASuspendedLineIsSuspendedAndAClosedStationIsClosedOnEveryLine() {
        let suspended = IssueEffect(Self.suspended), closed = IssueEffect(Self.stopClosed)
        for stop in PathLines.stations["JSQ-33"] ?? [] { #expect(suspended.status(at: stop, on: ["JSQ-33"]) == .suspended) }
        #expect(suspended.status(at: .journalSquare, on: ["NWK-WTC"]) == nil, "Journal Square on another line is not suspended")
        #expect(suspended.suspends("JSQ-33") && !suspended.suspends("HOB-33") && !closed.suspends("JSQ-33"))
        #expect(closed.status(at: .christopherStreet, on: ["HOB-33"]) == .closed && closed.status(at: .ninthStreet, on: ["HOB-33"]) == nil)
        #expect(IssueEffect(Self.lineAndStop).status(at: .groveStreet, on: ["JSQ-33"]) == nil, "A delay closes nothing")
        #expect([suspended, closed].status(at: .christopherStreet, on: ["JSQ-33"]) == .suspended, "Suspended outweighs closed")
        #expect([IssueEffect]().status(at: .newport, on: ["JSQ-33"]) == nil && [IssueEffect]().answer(from: .newark, to: .worldTradeCenter) == .nothing)
        #expect(IssueEffect.StopStatus.suspended.word == "Suspended" && IssueEffect.StopStatus.closed.word == "Closed")
    }

    @Test func theHeaviestAnswerWinsAndSaysWhatStandsOnTheTab() {
        let both = [IssueEffect(Self.stopClosed), IssueEffect(Self.suspended), IssueEffect(Self.newport)]
        #expect(both.answer(from: .journalSquare, to: .thirtyThirdStreet) == .lineSuspended)
        #expect(Answer.lineSuspended.statusWord == "Suspended" && Answer.originClosed.statusWord == "Closed" && Answer.destinationClosed.statusWord == "Closed")
        #expect(Answer.stopClosed.statusWord == nil && Answer.delays.statusWord == nil && Answer.information.statusWord == nil && Answer.nothing.statusWord == nil)
        #expect(Answer.lineSuspended.dimsTrains && Answer.originClosed.dimsTrains && !Answer.destinationClosed.dimsTrains && !Answer.stopClosed.dimsTrains)
        #expect(IssueEffect.Kind.information < .delayed && IssueEffect.Kind.delayed < .closed && IssueEffect.Kind.closed < .suspended)
        #expect(IssueEffect(kind: .closed, stops: [.newark]).answer(from: .newark, to: .hoboken) == .originClosed, "No line runs between the two: the station's own answer")
        #expect(IssueEffect(kind: .delayed, stops: [.newark]).answer(from: .newark, to: .hoboken) == .delays && IssueEffect(kind: .information, stops: [.newark]).answer(from: .newark, to: .hoboken) == .information)
        #expect(IssueEffect(kind: .information).answer(from: .newark, to: .hoboken) == .nothing)
        #expect(IssueEffect.trip(from: .thirtyThirdStreet, to: .hoboken, on: "HOB-33").first == .thirtyThirdStreet && IssueEffect.trip(from: .newark, to: .hoboken, on: "HOB-33").isEmpty)
        // A suspension that names another line but a stop on mine reads as delays there.
        #expect(IssueEffect(kind: .suspended, lines: ["HOB-33"], stops: [.christopherStreet]).answer(from: .hoboken, to: .worldTradeCenter) == .nothing)
    }

    @Test func theTrainsTabSaysClosedAndGreysTheRowsOfAClosedStation() {
        let closed = [Self.stationClosed]
        #expect(TrainsBoard.answer(origin: .journalSquare, target: .thirtyThirdStreet, issues: closed) == .originClosed)
        #expect(TrainsBoard.answer(origin: .journalSquare, target: nil, issues: closed) == .nothing)
        #expect(TrainsBoard.tabWait(next: nil, now: Self.now, closure: .originClosed) == ("Closed", .suspended))
        #expect(TrainsBoard.tabWait(next: nil, now: Self.now, closure: .destinationClosed) == ("Closed", .suspended), "The destination closed says so on its tab")
        #expect(TrainsBoard.tabWait(next: nil, now: Self.now, closure: .stopClosed) == ("No trains", .none), "A stop on the way leaves the wait")
        #expect(TrainsBoard.tabWait(next: nil, now: Self.now, status: .suspended, closure: .originClosed).text == "Suspended")
        #expect(TrainsBoard.dimsTrains(status: nil, answer: .originClosed) && TrainsBoard.dimsTrains(status: .noLive, answer: .nothing))
        #expect(!TrainsBoard.dimsTrains(status: nil, answer: .destinationClosed) && !TrainsBoard.dimsTrains(status: nil, answer: .stopClosed))
    }

    @Test func aTrainsStopsCarryTheStatusAndWhatComesAfterAClosedStopIsOnlyTheSchedules() {
        let at = { (minutes: Double) in Self.now.addingTimeInterval(minutes * 60) }
        let stops: [(station: Station, time: Date)] = [(.groveStreet, at(3)), (.newport, at(6)), (.christopherStreet, at(12)), (.ninthStreet, at(14)), (.thirtyThirdStreet, at(20))]
        func rows(_ issues: [PathGlance.Issue], live: Bool = false) -> [TrainStops.Row] {
            TrainStops.rows(origin: .journalSquare, departs: Self.now, stops: stops, target: .thirtyThirdStreet, effects: issues.map(IssueEffect.init), isLive: live)
        }
        let plain = rows([])
        #expect(plain.map(\.station) == [.journalSquare, .groveStreet, .newport, .christopherStreet, .ninthStreet, .thirtyThirdStreet])
        #expect(plain.allSatisfy { $0.status == nil && !$0.isScheduleOnly } && plain.map(\.isEnd) == [true, false, false, false, false, true])
        let closed = rows([Self.stopClosed])
        #expect(closed.map(\.status) == [nil, nil, nil, .closed, nil, nil])
        #expect(closed.map(\.isScheduleOnly) == [false, false, false, false, true, true], "After the closed stop the times are the schedule's, and say so")
        #expect(closed.map(\.time) == plain.map(\.time), "No time is made up")
        #expect(rows([Self.stopClosed], live: true).allSatisfy { !$0.isScheduleOnly }, "A live train's times are PATH's")
        #expect(rows([Self.suspended]).allSatisfy { $0.status == .suspended && !$0.isScheduleOnly })
        let own = rows([Self.stationClosed])
        #expect(own[0].status == .closed && own.dropFirst().allSatisfy { $0.status == nil && $0.isScheduleOnly })
        #expect(TrainStops.spoken(closed[3], time: "6:12 PM") == "Christopher Street, Closed, scheduled 6:12 PM")
        #expect(TrainStops.spoken(closed[4], time: "6:14 PM") == "9th Street, 6:14 PM, scheduled" && TrainStops.spoken(plain[1], time: "6:03 PM") == "Grove Street, 6:03 PM")
        #expect(TrainStops.scheduledWord == "Scheduled")
    }

    @Test func onTheIssuesTabASuspendedLineIsOneCardAboveItsStopsWithEveryStopMarked() {
        let strip = IssueBoard.strip("JSQ-33", issues: [Self.suspended])
        #expect(strip.wholeLine.map(\.id) == [Self.suspended.id], "Not hung on 14th Street, which the text only names as the cause")
        #expect(strip.stops.allSatisfy { $0.issues.isEmpty && $0.status == .suspended && $0.statusWord(muted: []) == "Suspended" })
        #expect(strip.stops.first?.marked(muted: [])?.id == Self.suspended.id && strip.stops.first?.marked(muted: [.suspension]) == nil)
        #expect(strip.stops.first?.statusWord(muted: [.suspension]) == nil, "Muted: no word")
        let other = IssueBoard.strip("NWK-WTC", issues: [Self.suspended])
        #expect(other.wholeLine.isEmpty && other.stops.allSatisfy { $0.status == nil })
        let closed = IssueBoard.strip("HOB-33", issues: [Self.stopClosed])
        #expect(closed.wholeLine.isEmpty, "A closed station stays on its stop")
        #expect(closed.stops.filter { $0.status == .closed }.map(\.station) == [.christopherStreet])
        #expect(closed.stops.first { $0.station == .christopherStreet }?.issues.map(\.id) == [Self.stopClosed.id])
    }

    @Test func theWordsForAClosedStation() {
        #expect(IssueWording.saysClosed("Christopher Street station is closed due to a water main break."))
        #expect(IssueWording.saysClosed("Trains are bypassing Journal Square.") && IssueWording.saysClosed("Journal Square station remains closed."))
        #expect(!IssueWording.saysClosed("The elevator at Grove Street is closed.") && !IssueWording.saysClosed("JSQ-33 is single-tracking."))
        #expect(!IssueWording.saysClosed("JSQ-33 service is suspended."))
    }
}
