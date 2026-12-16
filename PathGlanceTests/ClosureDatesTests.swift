import Foundation
import Testing
@testable import PathGlance

/// When a closure PATH announced with a date holds (`ClosureDates`). The first wording is
/// PATH's own, from the stored alerts (`RealAlerts`); the others are the forms the
/// owner named, 2026-12-12.
@Suite("A closure with a date")
struct ClosureDatesTests {
    private static func at(_ text: String) -> Date { Fixture.date(text) }
    /// Posted Thursday, 3 December 2026, 10:00 in New York.
    static let posted = at("2026-12-03 10:00")

    struct Wording: CustomTestStringConvertible, Sendable {
        let text: String
        /// The window, as "yyyy-MM-dd HH:mm" at each end; `nil` when it is not to be read.
        let window: [String]?
        var posted = ClosureDatesTests.posted
        var testDescription: String { text }
    }

    static let wordings: [Wording] = [
        // PATH, word for word (subject and message of the drill's alert).
        Wording(
            text: "Emergency Response Drill -  9 St & 14 St stations, Sunday, Dec 6, 3-9am. 9 St Station closed Sun, Dec 6, 3-9 AM, for an emergency response drill conducted by the Port Authority and FDNY.",
            window: ["2026-12-06 03:00", "2026-12-06 09:00"]
        ),
        // A day alone: the whole New York day.
        Wording(
            text: "9 St Station closed Sun, Dec 6 for a drill.",
            window: ["2026-12-06 00:00", "2026-12-07 00:00"]
        ),
        Wording(
            text: "Christopher Street station is closed December 12, 2026.",
            window: ["2026-12-12 00:00", "2026-12-13 00:00"]
        ),
        Wording(
            text: "Grove St station closed 12/5.",
            window: ["2026-12-05 00:00", "2026-12-06 00:00"]
        ),
        // A range of days.
        Wording(
            text: "14 St station closed Saturday, Dec 12 through Sunday, Dec 13.",
            window: ["2026-12-12 00:00", "2026-12-14 00:00"]
        ),
        Wording(
            text: "Station closed Dec 12 - Dec 14.",
            window: ["2026-12-12 00:00", "2026-12-15 00:00"]
        ),
        // Times at both ends.
        Wording(
            text: "23 St station closed from 11:59 PM Fri, Dec 11 until 5 AM Mon, Dec 14.",
            window: ["2026-12-11 23:59", "2026-12-14 05:00"]
        ),
        Wording(
            text: "HOB elevator closed 9am Thu 11/26-7am Fri 11/27.",
            window: ["2026-11-26 09:00", "2026-11-27 07:00"],
            posted: at("2026-11-25 15:30")
        ),
        Wording(text: "Station closed 10p Sat, Dec 5 to 5a Sat, Dec 5.", window: nil),
        // With hyphens, as PATH also writes them (its payment outage and its bridge lift, word for word).
        Wording(
            text: "PATH's debit/credit/cash payment for station TAPP vending machines will be out of service from 12-01, 11:00pm to 12-02, 1:00am due to network maintenance.",
            window: ["2026-12-01 23:00", "2026-12-02 01:00"],
            posted: at("2026-11-30 09:00")
        ),
        Wording(
            text: "Mandatory Hack River Bridge lifts scheduled Sat 12-05-2026.",
            window: ["2026-12-05 00:00", "2026-12-06 00:00"]
        ),
        Wording(
            text: "9 St Station closed 12-06, 3-9 AM.",
            window: ["2026-12-06 03:00", "2026-12-06 09:00"]
        ),
        Wording(
            text: "9 St Station closed 12-06-2027.",
            window: ["2027-12-06 00:00", "2027-12-07 00:00"]
        ),
        Wording(text: "9 St Station closed Dec 6, 10-12 AM.", window: nil),                    // 10 to 12 AM ends before it begins; "10-12" is hours, never October 12
        Wording(
            text: "Estimated return to service date: 11-30-2026",
            window: ["2026-11-30 00:00", "2026-12-01 00:00"],
            posted: at("2026-11-25 09:00")
        ),
        // Hours on one day; the first takes the second's half of the day.
        Wording(
            text: "Newport station closed Tue, Dec 8, 10 AM - 2:30 PM.",
            window: ["2026-12-08 10:00", "2026-12-08 14:30"]
        ),
        Wording(
            text: "Newport station closed Dec 8 from 1-4 p.m.",
            window: ["2026-12-08 13:00", "2026-12-08 16:00"]
        ),
        // The year: December's alert about January is next year's; a day just gone stays this year's.
        Wording(
            text: "Harrison station closed Sat, Jan 2.",
            window: ["2027-01-02 00:00", "2027-01-03 00:00"]
        ),
        Wording(
            text: "Harrison station was closed Dec 1.",
            window: ["2026-12-01 00:00", "2026-12-02 00:00"]
        ),
        // Not to be read: never closed by a guess.
        Wording(text: "9 St Station closed Mon, Dec 6.", window: nil),                       // Dec 6, 2026 is a Sunday
        Wording(text: "9 St Station closed Dec 6 and Dec 13.", window: nil),                  // two days, no range
        Wording(text: "9 St Station closed Dec 6, 9 AM - 3 AM.", window: nil),                // ends before it begins
        Wording(text: "9 St Station closed Feb 30.", window: nil),
        Wording(text: "9 St Station closed Dec 6, 13-15 PM.", window: nil),
        Wording(text: "9 St Station closed Dec 6, 3:75-9 AM.", window: nil),
        Wording(text: "9 St Station closed Dec 6 - Dec 6.", window: nil),
        Wording(text: "Closed Dec 12 through Feb 31.", window: nil),
        Wording(
            text: "9 St and 23 St stations close every night from about 11:59 PM to 5:00 AM.",
            window: nil
        ),   // PATH's: no date
        Wording(text: "Journal Square station is closed.", window: nil),
        Wording(
            text: "9 St & 23 St open 24/7 until 11:59p Mon 11/30. March on, market 5.",
            window: ["2026-11-30 00:00", "2026-12-01 00:00"],
            posted: at("2026-11-25 09:00")
        ),
    ]

    @Test(arguments: wordings)
    func theWindowIsReadFromTheWordsOrNotAtAll(_ wording: Wording) {
        let read = ClosureDates.windows(in: wording.text, posted: wording.posted)
        let wanted = wording.window.map { [DateInterval(
            start: Self.at($0[0]),
            end: Self.at($0[1])
        )] }
        #expect(read == wanted)
    }

    @Test func theClosureHoldsOnlyWhileItsWindowIsOpen() {
        let text = "9 St Station closed Sun, Dec 6, 3-9 AM, for an emergency response drill."
        func isOn(_ now: String) -> Bool { ClosureDates.isOn(
            text,
            posted: Self.posted,
            now: Self.at(now)
        ) }
        #expect(!isOn("2026-12-03 10:00") && !isOn("2026-12-06 02:59"), "Planned before it")
        #expect(isOn("2026-12-06 03:00") && isOn("2026-12-06 08:59"))
        #expect(!isOn("2026-12-06 09:00") && !isOn("2026-12-07 04:00"), "Over after it")
        #expect(
            !ClosureDates.isOn(
                "9 St Station closed Mon, Dec 6.",
                posted: Self.posted,
                now: Self.at("2026-12-06 04:00")
            ),
            "A date that does not add up closes nothing"
        )
        #expect(
            ClosureDates.days(in: "Sun, Dec 6 and 11/30, September 4, 2027") == [
                ClosureDates.Day(
                    month: 12,
                    day: 6,
                    year: nil,
                    weekday: 1
                ), ClosureDates.Day(
                    month: 11,
                    day: 30,
                    year: nil,
                    weekday: nil
                ), ClosureDates.Day(
                    month: 9,
                    day: 4,
                    year: 2027,
                    weekday: nil
                ),
            ]
        )
        #expect(
            ClosureDates.date(
                ClosureDates.Day(month: 12, day: 6),
                posted: Self.posted,
                minutes: nil
            ) == nil
        )
    }

    @Test func theModelShowsClosedOnTheDayAndPlannedBeforeAndAfter() {
        let drill = PathGlance.Issue(
            id: "drill",
            kind: .other,
            title: "Emergency Response Drill -  9 St & 14 St stations, Sunday, Dec 6, 3-9am",
            updates: [IssueUpdate(
                id: 1,
                date: Self.posted,
                subject: "Emergency Response Drill -  9 St & 14 St stations, Sunday, Dec 6, 3-9am",
                message: "9 St Station closed Sun, Dec 6, 3-9 AM, for an emergency response drill conducted by the Port Authority and FDNY. 14 St remains open; all trains are on the NJ-bound track."
            )],
            startedAt: Self.posted
        )
        let before = IssueEffect(drill, now: Self.at("2026-12-05 12:00")), during = IssueEffect(drill, now: Self.at("2026-12-06 04:00")), after = IssueEffect(drill, now: Self.at("2026-12-06 10:00"))
        #expect(before.kind == .information && after.kind == .information)
        #expect(during.kind == .closed)
        #expect(
            during.answer(from: .ninthStreet, to: .thirtyThirdStreet) == .originClosed && during.answer(from: .journalSquare, to: .thirtyThirdStreet) == .stopClosed
        )
        #expect(before.answer(from: .ninthStreet, to: .thirtyThirdStreet) != .originClosed)
        #expect(IssueEffect(drill).kind == .information, "Today is long after it")
        // With no update to date it, the issue's own start is when it was posted.
        let bare = PathGlance.Issue(
            id: "bare",
            kind: .other,
            title: "9 St Station closed Sun, Dec 6",
            updates: [],
            startedAt: Self.posted
        )
        #expect(
            IssueEffect(bare, now: Self.at("2026-12-06 12:00")).kind == .closed && IssueEffect(bare, now: Self.at("2026-12-05 12:00")).kind == .information
        )
        #expect(
            IssueWording.namesDate("Closures resume 11:59pm Monday, November 30, 2026.") && IssueWording.namesDate("closed 11/26") && !IssueWording.namesDate("Journal Square station is closed.") && !IssueWording.namesDate("open 24/7")
        )
    }
}
