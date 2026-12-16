import Foundation
import Testing
@testable import PathGlance

/// PATH's three alerts of the night of 2026-12-10, word for word as its feed carried
/// them, and what the app makes of each: where it is, and who is shown it.
@Suite("A station named as a direction is not where the issue is")
struct DirectionWordsTests {
    private let night = Fixture.date("2026-12-11 00:47")

    private func alert(_ title: String, _ subject: String, _ message: String) -> PathGlance.Issue {
        PathGlance.Issue(
            id: title,
            kind: .other,
            title: title,
            updates: [IssueUpdate(
                id: 1,
                date: night,
                subject: subject,
                message: message
            )],
            startedAt: night
        )
    }

    private var newport: PathGlance.Issue {
        alert(
            "Newport - Single-Tracking Down",
            "PATHAlert: All service at Newport temporarily runs from JSQ-bound track",
            "12:33 AM: All service at Newport temporarily runs from JSQ-bound track. We will issue an update when trains resume service from their normal tracks."
        )
    }

    private var fourteenth: PathGlance.Issue {
        alert(
            "14 St Overnight Advisory - Single-Tracking Up",
            "PATHAlert: All 14 St Overnight Service Runs From 33 St-Bound Track",
            "12:19 AM: All service at 14 St operates from 33 St-bound track until 5am. The single entrance to the 33 St-bound track is on the east side of 6 Av, next to 510 6th Av."
        )
    }

    private var newark: PathGlance.Issue {
        alert(
            "NWK-WTC Service Update - Newark and Harrison track/platform changes",
            "NWK-WTC Service Update - Newark and Harrison track/platform changes",
            "11:27 PM: Service to/from Newark runs from Platform B (next to Track 1) and Platform C (next to Track 2), and service to/from Harrison runs from WTC-bound track to accommodate construction. We'll issue an update when trains resume service from their normal tracks."
        )
    }

    // MARK: Where each is

    @Test func theNewportAlertIsAtNewportAndNotAtJournalSquare() {
        let place = IssueMatcher.place(of: newport)
        #expect(
            place.stations == [.newport],
            "JSQ-bound says which way the track leads, not where the issue is"
        )
        #expect(place.lines.isEmpty, "It names no line code")
    }

    @Test func theFourteenthStreetAlertIsAtFourteenthStreetAndNotAt33rd() {
        let place = IssueMatcher.place(of: fourteenth)
        #expect(place.stations == [.fourteenthStreet] && place.lines.isEmpty)
    }

    @Test func theNewarkAlertIsAtNewarkAndHarrisonOnItsLineAndNotAtWorldTradeCenter() {
        let place = IssueMatcher.place(of: newark)
        #expect(
            place.stations == [.newark, .harrison],
            "Service to and from Newark is at Newark; WTC-bound is a direction"
        )
        #expect(place.lines == ["NWK-WTC"])
    }

    @Test(
        arguments: ["jsq-bound track", "jsq bound", "33 st-bound track", "33 st – bound", "wtc-bound", "newark—bound trains", "journal square-bound",
        "hoboken bound", "14th street-bound", "33rd st -bound"]
    )
    func everyWayOfWritingBoundIsADirection(text: String) {
        #expect(
            IssueMatcher.place(
                in: "All service at Newport runs from \(text)."
            ).stations == [.newport],
            "\(text)"
        )
    }

    @Test func aStationThatIsNotFollowedByBoundIsStillAPlace() {
        #expect(
            IssueMatcher.place(
                in: "JSQ-bound trains are bypassing Grove St. JSQ elevator is out of service."
            ).stations == [.groveStreet, .journalSquare],
            "Named again as a place, it is one"
        )
        #expect(
            IssueMatcher.place(
                in: "Trains bound for Newark are delayed at Harrison."
            ).stations == [.newark, .harrison],
            "Only a station before the word is a direction"
        )
        #expect(
            IssueMatcher.place(
                in: "NJ-bound track at 14 St. New Jersey bound entrance."
            ).stations == [.fourteenthStreet]
        )
        #expect(IssueMatcher.place(in: "Rebound at WTC").stations == [.worldTradeCenter])
        #expect(
            IssueMatcher.withoutDirections("all service at newport") == "all service at newport"
        )
    }

    // MARK: On the Issues tab

    @Test func eachHangsOnItsOwnStopOnly() {
        #expect(IssueBoard.stations(of: newport, on: "JSQ-33").stops == [.newport])
        #expect(IssueBoard.stations(of: newport, on: "HOB-WTC").stops == [.newport])
        #expect(
            !IssueBoard.stations(of: newport, on: "NWK-WTC").isOnLine,
            "Journal Square is no longer named, so the Newark line has nothing"
        )
        #expect(
            IssueBoard.stations(of: fourteenth, on: "JSQ-33").stops == [.fourteenthStreet] && IssueBoard.stations(of: fourteenth, on: "HOB-33").stops == [.fourteenthStreet]
        )
        #expect(IssueBoard.stations(of: newark, on: "NWK-WTC").stops == [.newark, .harrison])
        #expect(
            !IssueBoard.stations(of: newark, on: "HOB-WTC").isOnLine,
            "World Trade Center was only a direction"
        )
    }

    // MARK: From Journal Square

    @Test func fromJournalSquareTheBannerIsOnTheTabWhoseTrainsCallThere() {
        func tabs(_ issue: PathGlance.Issue) -> [Station: IssueRelevance?] {
            Dictionary(
                uniqueKeysWithValues: [Station.thirtyThirdStreet, .worldTradeCenter, .newark].map { ($0, IssueMatcher.relevance(of: issue, station: .journalSquare, target: $0)) }
            )
        }
        #expect(
            tabs(newport) == [.thirtyThirdStreet: .line, .worldTradeCenter: nil, .newark: nil],
            "33rd trains call at Newport; World Trade Center trains do not, and Journal Square itself has no issue"
        )
        #expect(
            tabs(fourteenth) == [.thirtyThirdStreet: .line, .worldTradeCenter: nil, .newark: nil]
        )
        #expect(
            tabs(newark) == [.thirtyThirdStreet: nil, .worldTradeCenter: nil, .newark: .line],
            "PATH names the line NWK-WTC and two of its stops, Newark and Harrison: on the way to Newark, not on the way to World Trade Center (the owner, 2026-12-11)"
        )
        #expect(
            IssueMatcher.relevance(of: newport, station: .journalSquare, target: nil) == nil,
            "No banner as if the station had it"
        )
        #expect(
            IssueMatcher.relevance(
                of: newport,
                station: .newport,
                target: .thirtyThirdStreet
            ) == .station,
            "At Newport it is your station's"
        )
    }

    @Test func theStopsATrainCallsAtAfterYours() {
        #expect(
            IssueMatcher.stops(from: .journalSquare, to: .thirtyThirdStreet)
            == [.groveStreet, .newport, .hoboken, .christopherStreet, .ninthStreet, .fourteenthStreet, .twentyThirdStreet, .thirtyThirdStreet]
        )
        #expect(
            IssueMatcher.stops(
                from: .journalSquare,
                to: .worldTradeCenter
            ) == [.groveStreet, .exchangePlace, .worldTradeCenter]
        )
        #expect(
            IssueMatcher.stops(from: .journalSquare, to: .newark) == [.harrison, .newark],
            "The other way along the line"
        )
        #expect(
            IssueMatcher.stops(
                from: .hoboken,
                to: .worldTradeCenter
            ) == [.newport, .exchangePlace, .worldTradeCenter]
        )
        #expect(
            IssueMatcher.stops(
                from: .newark,
                to: .thirtyThirdStreet
            ).isEmpty && IssueMatcher.stops(from: .newport, to: .newport).isEmpty
        )
    }

    /// The Rectangle from Journal Square with the three alerts open: where the signs are.
    private func board(from station: Station, _ issues: [PathGlance.Issue]) -> Board {
        let targets = BoardRules.widgetTargets(
            from: station,
            hidden: [],
            order: BoardRules.terminals,
            schedule: Fixture.schedule,
            count: 3
        )
        var plan = BoardPlan(
            station: station,
            targets: targets,
            schedule: Fixture.schedule,
            now: Fixture.date("2026-11-24 08:00")
        )
        plan.apply(issues: issues, muted: [])
        return plan.board(at: Fixture.date("2026-11-24 08:00"))
    }

    private func signs(_ board: Board) -> [Station: DelayLevel] {
        Dictionary(board.rows.map { ($0.target, $0.delay) }) { first, _ in first }
    }

    @Test func fromJournalSquareTheSignIsOnThe33rdRowAndNotOnFrom() {
        let one = board(from: .journalSquare, [newport])
        #expect(
            one.stationSign == .none,
            "The owner: only the 33rd gets a warning, not the from station"
        )
        #expect(
            signs(
                one
            )[.thirtyThirdStreet] == .minor && signs(one)[.worldTradeCenter] == DelayLevel.none
        )
        let all = board(from: .journalSquare, [newport, fourteenth, newark])
        #expect(all.stationSign == .none && signs(all)[.thirtyThirdStreet] == .minor)
        #expect(
            signs(all)[.worldTradeCenter] == DelayLevel.none,
            "The Newark alert names NWK-WTC, but its stops, Newark and Harrison, are not between Journal Square and World Trade Center"
        )
        #expect(
            newport.severity == .minor && fourteenth.severity == .minor,
            "PATH's latest words do not say single-tracking; the title does, and the title is not read for size"
        )
    }

    @Test func fromNewportTheSignIsOnFrom() {
        let board = board(from: .newport, [newport])
        #expect(board.stationSign == .minor)
    }

    /// The owner's 12:55 AM train from Hoboken was four minutes late, in yellow on the
    /// Trains tab, with no sign on the widget: a sign starts at ten minutes.
    @Test func aTrainFourMinutesLatePutsNoSignOnTheWidget() {
        #expect(
            BoardPlan.delayLevel(minutes: 4) == DelayLevel.none && BoardPlan.delayLevel(minutes: 9) == DelayLevel.none
        )
        #expect(BoardPlan.delayLevel(minutes: 10) == .minor && BoardPlan.smallDelay == 10)
    }

    /// The owner's lock screen from Hoboken at 1:00 AM: the same two alerts open.
    @Test func fromHobokenTheTwoAlertsMarkTheLinesTheyAreDown() {
        let board = board(from: .hoboken, [newport, fourteenth])
        #expect(board.stationSign == .none, "Neither is at Hoboken")
        #expect(signs(board)[.thirtyThirdStreet] == .minor, "14th Street is on the way to 33rd")
        #expect(
            signs(board)[.worldTradeCenter] == .minor,
            "Newport is on the way to World Trade Center"
        )
    }
}

/// Muting is by kind, and a big issue filed under "Notice" is never silenced with the small ones.
@Suite("Muting notices never hides a big one")
struct MuteLimitTests {
    private let now = Fixture.date("2026-11-24 08:00")

    private func issue(_ kind: IssueKind, _ message: String) -> PathGlance.Issue {
        PathGlance.Issue(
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

    @Test func aClosedStationIsANoticeByKindAndStaysWhenNoticesAreMuted() {
        let closed = issue(.other, "Journal Square station is closed due to police activity.")
        let note = issue(.other, "The customer service line is closed for the holiday.")
        #expect(closed.kind == .other && closed.severity == .major && note.severity == .minor)
        #expect(!closed.isSilenced(by: [.other]), "Big: never silenced by muting notices")
        #expect(note.isSilenced(by: [.other]) && !note.isSilenced(by: [.delay]))
        // On the widget: the closed station still puts the filled sign at From.
        let targets = BoardRules.widgetTargets(
            from: .journalSquare,
            hidden: [],
            order: BoardRules.terminals,
            schedule: Fixture.schedule,
            count: 2
        )
        var plan = BoardPlan(
            station: .journalSquare,
            targets: targets,
            schedule: Fixture.schedule,
            now: now
        )
        plan.apply(issues: [closed, note], muted: [.other])
        #expect(plan.board(at: now).stationSign == .major)
        // On the Issues tab's count.
        #expect(IssueBoard.count(.journalSquare33, issues: [closed], muted: [.other]) == 1)
    }

    @Test func aKindTheRiderNamedIsSilencedBigOrSmall() {
        let suspension = issue(.suspension, "JSQ-33 service is suspended.")
        #expect(
            suspension.severity == .major && suspension.isSilenced(by: [.suspension]),
            "Suspensions are their own kind: muting them is the rider's choice"
        )
        let bypass = issue(.delay, "JSQ-33 trains are bypassing Grove Street.")
        #expect(bypass.isSilenced(by: [.delay]))
        #expect(!suspension.isSilenced(by: [.other, .delay, .elevator, .plannedWork]))
    }

    @Test func theGuideForNoticesSaysWhatIsNeverMuted() {
        guard case .ask(_, let title, let points, _, _) = IssueKind.other.muteStep(isMuted: false) else { Issue.record("Muting asks first"); return }
        #expect(title == "Mute notices?" && points.count == 5)
        #expect(
            points[3] == "Notices are everything PATH posts that is not a delay, a suspension, planned work or an elevator. A big one, such as a station closed or trains bypassing a stop, is never muted."
        )
        guard case .ask(_, _, let delayPoints, _, _) = IssueKind.delay.muteStep(isMuted: false) else { return }
        #expect(delayPoints.count == 4 && IssueKind.delay.muteLimit.isEmpty)
    }

    @Test func anOpenSuspensionsTagIsTheBannersWord() {
        var suspension = issue(.suspension, "JSQ-33 service is suspended.")
        #expect(suspension.kindTag == "Suspended" && suspension.kindTag == LineStatus.suspendedText)
        suspension.endedAt = now
        #expect(suspension.kindTag == "Suspension", "Ended, it is the kind's name")
        #expect(
            issue(
                .other,
                "A note."
            ).kindTag == "Notice" && issue(.delay, "Delays.").kindTag == "Delay"
        )
    }
}
