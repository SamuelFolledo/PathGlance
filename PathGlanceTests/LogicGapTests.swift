import Foundation
import Testing
@testable import PathGlance

@Suite("Times across noon, midnight and the end of service")
struct TimeEdgeTests {
    private func at(_ clock: String) -> Date { Fixture.date("2026-11-24 \(clock)") }

    @Test func thePeriodClosesEachSideOfMidnight() {
        let night = [at("23:40"), at("23:55"), Fixture.date(
            "2026-11-25 00:10"
        ), Fixture.date("2026-11-25 00:25")]
        #expect(
            CompactTimes.string(
                night,
                format: .full,
                showsPeriod: true
            ) == "11:40, 11:55 PM, 12:10, 12:25 AM"
        )
        #expect(
            CompactTimes.string(
                night,
                format: .short,
                showsPeriod: true
            ) == "11:40 :55 PM 12:10 :25 AM"
        )
        // Without AM and PM the hour alone carries it.
        #expect(CompactTimes.string(night, format: .short) == "11:40 :55 12:10 :25")
    }

    @Test func anArrivalInTheSameHalfOfTheDaySharesOnePeriod() {
        let times = [at("07:10"), at("07:30")]
        #expect(
            CompactTimes.string(
                times,
                arrivalOfFirst: at("07:33"),
                format: .full,
                showsPeriod: true
            ) == "7:10→7:33, 7:30 AM"
        )
        #expect(
            CompactTimes.string(
                times,
                arrivalOfFirst: at("07:33"),
                format: .short,
                showsPeriod: true
            ) == "7:10→:33 :30 AM"
        )
    }

    @Test func anArrivalAcrossNoonOrMidnightGetsItsOwnPeriod() {
        // Leaves before noon, arrives after: "12:13 AM" would be twelve hours wrong.
        let noon = [at("11:50"), at("12:05")]
        #expect(
            CompactTimes.string(
                noon,
                arrivalOfFirst: at("12:13"),
                format: .full,
                showsPeriod: true
            ) == "11:50 AM→12:13, 12:05 PM"
        )
        #expect(
            CompactTimes.string(
                noon,
                arrivalOfFirst: at("12:13"),
                format: .short,
                showsPeriod: true
            ) == "11:50 AM→12:13 :05 PM"
        )
        let midnight = [at("23:50"), Fixture.date("2026-11-25 00:10")]
        let arrival = Fixture.date("2026-11-25 00:13")
        #expect(
            CompactTimes.string(
                midnight,
                arrivalOfFirst: arrival,
                format: .full,
                showsPeriod: true
            ) == "11:50 PM→12:13, 12:10 AM"
        )
        // A later train still in the morning is marked, since the arrival moved on to PM.
        let late = [at("11:50"), at("11:58"), at("12:05")]
        #expect(
            CompactTimes.string(
                late,
                arrivalOfFirst: at("12:13"),
                format: .full,
                showsPeriod: true
            ) == "11:50 AM→12:13 PM, 11:58 AM, 12:05 PM"
        )
        // With AM and PM off nothing is added.
        #expect(
            CompactTimes.string(
                noon,
                arrivalOfFirst: at("12:13"),
                format: .full
            ) == "11:50→12:13, 12:05"
        )
    }

    @Test func anArrivalInTheNextHourWritesItsHour() {
        let times = [at("07:50"), at("08:10"), at("08:30")]
        #expect(
            CompactTimes.string(
                times,
                arrivalOfFirst: at("08:13"),
                format: .short
            ) == "7:50→8:13 :10 :30"
        )
        #expect(
            CompactTimes.string(
                times,
                arrivalOfFirst: at("08:13"),
                format: .full,
                compress: true
            ) == "7:50→8:13,8:10,8:30"
        )
    }

    @Test func noTimesWriteNothing() {
        #expect(CompactTimes.string([], format: .full, showsPeriod: true) == "")
        #expect(CompactTimes.string([], arrivalOfFirst: at("08:13"), format: .short) == "")
        #expect(CompactTimes.minutes([], from: at("07:00")) == "")
    }

    @Test func minutesAtTheirEdges() {
        let now = at("07:00")
        func after(_ seconds: Double...) -> [Date] { seconds.map { now.addingTimeInterval($0) } }
        // A train that left within the last minute is still on the board, as "Now".
        #expect(CompactTimes.minutes(after(-30, 59), from: now) == "Now, Now")
        #expect(CompactTimes.minutes(after(60, 119, 120), from: now) == "1 min, 1, 2")
        // 59 minutes is a count; 60 is an hour, written out, and "min" stays with the last count.
        #expect(CompactTimes.minutes(after(59 * 60 + 59, 3600), from: now) == "59 min, 1 hr")
        #expect(
            CompactTimes.minutes(after(3600, 4500), from: now) == "1 hr, 1 hr 15",
            "Never a clock time among waits"
        )
        #expect(CompactTimes.minutes(after(30, 3600), from: now) == "Now, 1 hr")
    }

    // MARK: The board late at night

    private func lines(_ station: Station, at now: Date) -> [BoardLine] {
        BoardPlan(station: station, schedule: Fixture.schedule, now: now).board(at: now).lines
    }

    @Test func beforeMidnightTheBoardRunsOnIntoTomorrow() throws {
        let now = at("23:50") // Tuesday
        let board = lines(.journalSquare, at: now)
        let uptown = try #require(board.first { $0.text.hasPrefix("33rd") })
        let downtown = try #require(board.first { $0.text.hasPrefix("WTC") })
        // The evening's last trains have gone: the next ones are Wednesday's first.
        #expect(uptown.times.first == Fixture.date("2026-11-25 00:00"))
        #expect(downtown.times.first == Fixture.date("2026-11-25 00:13"))
        #expect(
            board.allSatisfy { $0.times == $0.times.sorted() && $0.times.allSatisfy { $0 > now.addingTimeInterval(-60) } }
        )
    }

    @Test func saturdayNightRunsOnIntoSundaysTimetable() throws {
        let now = Fixture.date("2026-11-28 23:50") // Saturday
        let uptown = try #require(
            lines(.journalSquare, at: now).first { $0.text.hasPrefix("33rd") }
        )
        // Sunday's trains start 7 minutes past, where Saturday's start 3 past.
        #expect(uptown.times.first == Fixture.date("2026-11-29 00:07"))
        // And Sunday night runs on into Monday's weekday timetable.
        let sunday = Fixture.date("2026-11-29 23:50")
        let monday = try #require(
            lines(.journalSquare, at: sunday).first { $0.text.hasPrefix("33rd") }
        )
        #expect(monday.times.first == Fixture.date("2026-11-30 00:00"))
    }

    @Test func aTimetablePastItsEndDateIsExpired() {
        var schedule = Fixture.schedule
        #expect(!schedule.isExpired(on: at("12:00")), "PATH's page gives no end date")
        schedule.feedEnd = 20261124
        #expect(!schedule.isExpired(on: at("23:59")), "Still good on its last day")
        #expect(schedule.isExpired(on: Fixture.date("2026-11-25 00:01")))
        #expect(schedule.isExpired(on: Fixture.date("2027-01-01 12:00")))
    }
}

@Suite("Live arrivals feed")
struct RealtimeFeedTests {
    let now = Fixture.date("2026-11-24 07:00")

    private func arrivals(_ json: String) -> [RealtimeArrival] {
        RealtimeFeed.arrivals(in: Data(json.utf8), now: now)
    }

    @Test func readsEachTrainWithItsStationSignAndTime() {
        let found = arrivals(
            #"""
            {"results":[
              {"consideredStation":"JSQ","destinations":[
                {"label":"ToNY","messages":[{"headSign":"33rd Street","secondsToArrival":"120"},{"headSign":"World Trade Center","secondsToArrival":300}]},
                {"label":"ToNJ","messages":[{"headSign":"Newark","secondsToArrival":" 45 "}]}]},
              {"consideredStation":"HOB","destinations":[{"messages":[{"headSign":"33rd Street","secondsToArrival":"600"}]}]}
            ]}
            """#
        )
        #expect(found.map(\.station) == [.journalSquare, .journalSquare, .journalSquare, .hoboken])
        #expect(
            found.map(\.headSign) == ["33rd Street", "World Trade Center", "Newark", "33rd Street"]
        )
        // Seconds come as text or as numbers, sometimes padded.
        #expect(found.map { $0.arrival.timeIntervalSince(now) } == [120, 300, 45, 600])
    }

    @Test func aTrainAlreadyDueArrivesNowNotInThePast() {
        let found = arrivals(
            #"{"results":[{"consideredStation":"JSQ","destinations":[{"messages":[{"headSign":"33rd Street","secondsToArrival":"-40"}]}]}]}"#
        )
        #expect(found.first?.arrival == now)
    }

    @Test func whatCannotBeReadIsLeftOutAndTheRestKept() {
        let found = arrivals(
            #"""
            {"results":[
              {"consideredStation":"XYZ","destinations":[{"messages":[{"headSign":"33rd Street","secondsToArrival":"60"}]}]},
              {"consideredStation":"GRV"},
              {"consideredStation":"NEW","destinations":[{}]},
              {"consideredStation":"JSQ","destinations":[{"messages":[
                {"secondsToArrival":"60"},
                {"headSign":"Newark"},
                {"headSign":"Newark","secondsToArrival":"soon"},
                {"headSign":"Newark","secondsToArrival":true},
                {"headSign":"Hoboken","secondsToArrival":"90"}]}]}
            ]}
            """#
        )
        #expect(found.count == 1)
        #expect(found.first?.headSign == "Hoboken" && found.first?.station == .journalSquare)
    }

    @Test func anAnswerThatIsNotTheFeedGivesNothing() {
        #expect(arrivals("").isEmpty)
        #expect(arrivals("<html>Service unavailable</html>").isEmpty)
        #expect(arrivals(#"{"error":"busy"}"#).isEmpty)
        #expect(arrivals(#"{"results":[]}"#).isEmpty)
    }

    @Test func everyStationHasItsOwnFeedCode() {
        #expect(Set(Station.allCases.map(\.realtimeCode)).count == Station.allCases.count)
    }

    @Test func aSignThatDroppedViaHobokenStillMatchesOvernight() {
        // No regular line runs from Hoboken to Journal Square: only the overnight routing does.
        #expect(RealtimeFeed.serves(headSign: "Journal Square", from: .hoboken, to: .newport))
        #expect(RealtimeFeed.serves(headSign: "Journal Square", from: .hoboken, to: .journalSquare))
        #expect(
            !RealtimeFeed.serves(
                headSign: "Journal Square",
                from: .hoboken,
                to: .christopherStreet
            ),
            "That is behind it"
        )
        #expect(RealtimeFeed.serves(headSign: "33rd via HOB", from: .groveStreet, to: .hoboken))
        #expect(
            !RealtimeFeed.serves(headSign: "33rd Street", from: .groveStreet, to: .hoboken),
            "The direct train does not call there"
        )
        #expect(!RealtimeFeed.serves(headSign: "Out of service", from: .groveStreet, to: .newport))
    }

    @Test func aBoardIgnoresLiveTrainsItCannotPlace() {
        var plan = BoardPlan(station: .journalSquare, schedule: Fixture.schedule, now: now)
        let scheduled = plan.board(at: now).lines.map(\.text)
        plan.apply(
            realtime: [
                Fixture.arrival(.journalSquare, "Out of service", at: now.addingTimeInterval(120)),
                Fixture.arrival(.hoboken, "33rd Street", at: now.addingTimeInterval(120)),
            ],
            now: now
        )
        #expect(plan.board(at: now).lines.map(\.text) == scheduled)
        #expect(plan.groups.allSatisfy { $0.trains.allSatisfy { !$0.isLive } })
    }
}

@Suite("Timetable page checks")
struct TimetablePageTests {
    /// The fixture page with every piece of table HTML on the weekday page passed through
    /// `edit`. (The fixture also holds an old one-off page the importer ignores.)
    private func page(editingTables edit: (String) -> String) throws -> Data {
        func walk(_ value: Any) -> Any {
            if let text = value as? String { return text.contains("<table") ? edit(text) : text }
            if let dictionary = value as? [String: Any] { return dictionary.mapValues(walk) }
            if let array = value as? [Any] { return array.map(walk) }
            return value
        }
        let weekday = "/path/en/schedules-maps/weekday-schedules"
        return try page { pages in pages[weekday] = pages[weekday].map(walk) }
    }

    /// The fixture page with its pages (by path) passed through `edit`.
    private func page(editingPages edit: (inout [String: Any]) -> Void) throws -> Data {
        var root = try #require(
            try JSONSerialization.jsonObject(with: Fixture.pageModel()) as? [String: Any]
        )
        var pages = try #require(root[":children"] as? [String: Any])
        edit(&pages)
        root[":children"] = pages
        return try JSONSerialization.data(withJSONObject: root)
    }

    private func failure(_ data: Data) -> String? {
        do {
            _ = try WebTimetableImporter.build(pageModel: data)
            return nil
        } catch {
            return (error as? WebTimetableError)?.errorDescription ?? "another error: \(error)"
        }
    }

    @Test func theUneditedPageStillReads() throws {
        #expect(failure(try page { $0 }) == nil)
    }

    @Test func aMissingPageIsNamed() throws {
        let noWeekend = try page { $0.removeValue(
            forKey: "/path/en/schedules-maps/weekend-schedules"
        ) }
        #expect(
            failure(noWeekend) == "PATH's schedule page has changed (missing /schedules-maps/weekend-schedules)."
        )
        let noWeekday = try page { $0.removeValue(
            forKey: "/path/en/schedules-maps/weekday-schedules"
        ) }
        #expect(failure(noWeekday)?.contains("missing /schedules-maps/weekday-schedules") == true)
    }

    @Test func aWeekendListThatIsNeitherSaturdayNorSundayIsRejected() {
        let renamed = String(decoding: Fixture.pageModel(), as: UTF8.self).replacingOccurrences(
            of: "Sunday Schedule:",
            with: "Holiday Schedule:"
        )
        #expect(
            failure(
                Data(renamed.utf8)
            ) == "PATH's schedule page has changed (unknown day \"Holiday Schedule:\")."
        )
    }

    @Test func aDayWithHardlyAnyTrainsIsRejected() throws {
        // Sunday's list is gone, so Sunday would silently have no trains at all.
        let noSunday = try page { pages in
            guard var weekend = pages["/path/en/schedules-maps/weekend-schedules"] as? [String: Any],
                  var items = weekend[":items"] as? [String: Any], var root = items["root"] as? [String: Any],
                  var lists = root[":items"] as? [String: Any] else { return }
            lists.removeValue(forKey: "sunday")
            root[":items"] = lists
            items["root"] = root
            weekend[":items"] = items
            pages["/path/en/schedules-maps/weekend-schedules"] = weekend
        }
        #expect(
            failure(
                noSunday
            ) == "PATH's schedule page has changed (only 0 trains for day type sunday)."
        )
    }

    @Test func aRowThatLostACellIsRejected() throws {
        var done = false
        let broken = try page { html in
            guard !done, let cell = html.range(of: "<td>6:00 AM</td>") else { return html }
            done = true
            return html.replacingCharacters(in: cell, with: "")
        }
        #expect(done)
        let message = try #require(failure(broken))
        #expect(message.hasPrefix("PATH's schedule page has changed (row with "))
    }

    @Test func aTimeThatCannotBeReadIsRejectedAndNamed() throws {
        var done = false
        let broken = try page { html in
            guard !done, let cell = html.range(of: "<td>6:00 AM</td>") else { return html }
            done = true
            return html.replacingCharacters(in: cell, with: "<td>soon</td>")
        }
        #expect(failure(broken) == "PATH's schedule page has changed (unreadable time \"soon\").")
    }

    @Test func aDashInACellIsASkippedStopNotAnError() throws {
        // Every dash PATH uses: hyphen, en dash, em dash, and an empty cell.
        for dash in ["-", "–", "—", "---", ""] {
            var done = false
            let page = try page { html in
                guard !done, let cell = html.range(of: "<td>6:04 AM</td>") else { return html }
                done = true
                return html.replacingCharacters(in: cell, with: "<td>\(dash)</td>")
            }
            #expect(done && failure(page) == nil, "\"\(dash)\" should read as a skipped stop")
        }
    }

    @Test func downloadErrorsSayWhatHappened() {
        #expect(
            WebTimetableError.download(
                503
            ).errorDescription == "Schedule download failed (HTTP 503)."
        )
        #expect(
            WebTimetableError.unexpectedFormat("no pages").errorDescription == "PATH's schedule page has changed (no pages)."
        )
        #expect(failure(Data("[1, 2]".utf8)) == "PATH's schedule page has changed (no pages).")
    }
}

@Suite("Alert feed entries")
struct AlertEntryTests {
    private func alert(_ fields: String) throws -> PathAlert {
        try JSONDecoder().decode(PathAlert.self, from: Data("{\(fields)}".utf8))
    }

    @Test func theIncidentIDReadsAsANumberOrAsText() throws {
        let number = try alert(#""messageid":1,"ebid":4200,"sentdate2":"/Date(1795306769581)/""#)
        let text = try alert(#""messageid":2,"ebid":"4200","sentdate2":"/Date(1795306769581)/""#)
        #expect(
            number.incidentID == "4200" && text.incidentID == "4200",
            "Updates about one incident must group either way"
        )
        #expect(number.sent == Date(timeIntervalSince1970: 1_795_306_769.581))
    }

    @Test func missingTextIsEmptyAndAnythingButOpenIsClosed() throws {
        let bare = try alert(#""messageid":1,"ebid":1,"sentdate2":"/Date(1795306769581)/""#)
        #expect(
            bare.subject.isEmpty && bare.message.isEmpty && bare.template.isEmpty && !bare.isOpen
        )
        #expect(
            try alert(
                #""messageid":1,"ebid":1,"state":"OPEN","sentdate2":"/Date(1795306769581)/""#
            ).isOpen
        )
        #expect(
            try !alert(
                #""messageid":1,"ebid":1,"state":"Closed","sentdate2":"/Date(1795306769581)/""#
            ).isOpen
        )
    }

    @Test func anEntryWithNoUsableDateOrIDIsRefused() {
        #expect(throws: DecodingError.self) { try alert(
            #""messageid":1,"ebid":1,"sentdate2":"/Date()/""#
        ) }
        #expect(throws: DecodingError.self) { try alert(#""messageid":1,"ebid":1"#) }
        #expect(throws: DecodingError.self) { try alert(
            #""messageid":1,"sentdate2":"/Date(1795306769581)/""#
        ) }
        #expect(throws: DecodingError.self) { try alert(
            #""ebid":1,"sentdate2":"/Date(1795306769581)/""#
        ) }
    }

    @Test func kindsAreNamedInThePluralForSettings() {
        #expect(
            IssueKind.allCases.map(\.pluralTitle) == ["Delays", "Suspensions", "Planned work", "Elevator and escalator notices", "Notices"]
        )
        #expect(Set(IssueKind.allCases.map(\.symbolName)).count == IssueKind.allCases.count)
    }

    @Test func anIssueAffectsOnlyTripsOnItsLines() {
        let issue = Issue(
            id: "1",
            kind: .delay,
            title: "T",
            updates: [],
            startedAt: Date(),
            affectedLines: ["HOB-WTC", "NOT-A-LINE"]
        )
        #expect(issue.affects(from: .hoboken, to: .worldTradeCenter))
        #expect(issue.affects(from: .exchangePlace, to: .newport), "Either direction")
        #expect(!issue.affects(from: .hoboken, to: .thirtyThirdStreet))
        #expect(
            !issue.affects(from: .journalSquare, to: .worldTradeCenter),
            "Same end, another line"
        )
        #expect(issue.latestMessage.isEmpty)
    }
}

@Suite("What the folded Train Format, Line Format and Layout sections say")
struct ShowSummaryTests {
    @Test func theRectangleNamesOnlyWhatHasAnEffect() {
        #expect(WidgetStyle().trainSummary == "All that fit")
        var style = WidgetStyle(timeFormat: .short, showArrival: true, maxTimes: 2)
        style.showsPeriod = true
        style.skipNext = true
        style.compress = true
        // The Time Format section has its own summary, so nothing about clock times is named here.
        #expect(style.trainSummary == "Up to 2, skip next, compact")
        style.showsMinutes = true
        #expect(style.trainSummary == "Up to 2, skip next, compact")
        #expect(style.layoutSummary == "Station")
        style.showsHeader = false
        #expect(style.layoutSummary == "No station")
    }

    @Test func theRectangleNamesTheLinesItDraws() {
        var style = WidgetStyle(showsHeader: false, lines: 3)
        #expect(style.lineSummary == "3 lines")
        style.density = .large
        #expect(style.lineSummary == "2 lines")
        style.density = .compact
        style.showsHeader = true
        #expect(
            style.lineSummary == "2 lines",
            "The third line waits, unseen, for the station row to go"
        )
        style.lines = 1
        #expect(style.lineSummary == "1 line, filling the room")
        style.fillsRoom = false
        #expect(style.lineSummary == "1 line")
    }

    @Test func theRoundSummaryFollowsWhatTheFaceCanShow() {
        #expect(
            RoundLook().trainSummary == "1 train" && RoundLook().layoutSummary == "Station, background"
        )
        #expect(RoundLook(content: .nextTwo).trainSummary == "Up to 2")
        #expect(
            RoundLook(
                content: .arrival,
                skipNext: true,
                maxTrains: 2
            ).trainSummary == "1 train, skip next",
            "Arrival follows one train"
        )
        #expect(
            RoundLook(content: .twoLines, showsFrom: true).layoutSummary == "Station, background"
        )
        // The lines drawn, not the number set: the station keeps the circle at one.
        #expect(
            RoundLook(content: .twoLines, showsFrom: true).lineSummary == "1 line" && RoundLook(content: .twoLines, showsFrom: false).lineSummary == "2 lines"
        )
        #expect(
            RoundLook(
                showsFrom: false,
                showsCircle: false
            ).layoutSummary == "No station, no background"
        )
    }

    @Test func theInlineSummary() {
        #expect(InlineLook().trainSummary == "Up to 2" && InlineLook().lineSummary == "1 line")
        #expect(InlineLook().layoutSummary == "Station, warning sign")
        let look = InlineLook(
            showsFrom: false,
            showsMinutes: true,
            skipNext: true,
            showsIssueMark: false,
            maxTrains: 1,
            lines: 2
        )
        #expect(
            look.trainSummary == "1 train, skip next" && look.lineSummary == "2 lines" && look.layoutSummary == "No station, no warning sign"
        )
    }
}

@Suite("Which round options apply")
struct RoundOptionMatrixTests {
    /// Every kind of face older builds had is now a set of ordinary settings, and what
    /// each draws is worked out from them alone.
    @Test(arguments: RoundContent.allCases)
    func whatIsDrawnFollowsFromTheSettingsAlone(content: RoundContent) {
        var look = RoundLook(content: content, showsMinutes: true, showsFrom: true)
        // "Arrival" was clock times through and through, and reads that way.
        let arrives = content == .arrival
        #expect(look.countsMinutes == !arrives && look.drawsArrival == arrives)
        // The station takes priority: one line, and no row for a ride.
        #expect(look.lineCount == 1 && !look.drawsRide && !look.drawsLineBelow)
        #expect(look.drawsPeriod == false, "AM and PM waits for the tick")
        look.showsPeriod = true
        #expect(look.drawsPeriod == arrives, "No AM or PM while minutes are counted")

        look.showsFrom = false
        let named = content == .twoLines
        #expect(look.lineCount == (named ? 2 : 1))
        #expect(
            look.drawsUnitStyle == (!arrives && !named),
            "Beside a line's name the unit is one letter"
        )
        #expect(look.drawsLineBelow == (content == .bigNumber))
        look.showsRide = true
        look.maxTrains = 1
        #expect(
            look.drawsRide == (content == .minutes || content == .clock || content == .nextTwo || content == .twoLines)
        )
        look.maxTrains = 2
        #expect(!look.drawsRide, "A ride time belongs to one train")
        #expect(look.trainCount == (arrives || named ? 1 : 2))
        look.maxTrains = 9
        #expect(look.trains == RoundLook.mostTrains && look.trainCount <= RoundLook.mostTrains)

        look.showsMinutes = false
        #expect(!look.drawsRide && !look.drawsUnitStyle)
        #expect(
            look.drawsPeriod == !named,
            "Clock times have room for AM or PM, except beside a line's name"
        )
        look.showsFrom = true
        #expect(
            look.drawsPeriod,
            "With the station shown there is one line, and it sits beside the time"
        )
    }

    @Test func aRoundLooksBoardSkipsAndAddsArrivalOnlyWhenAsked() {
        #expect(RoundLook().boardStyle == WidgetStyle())
        let look = RoundLook(content: .arrival, skipNext: true)
        #expect(look.boardStyle.skipNext && look.boardStyle.showArrival)
        // The Inline widget drops the arrival once it counts minutes.
        #expect(InlineLook(showArrival: true).boardStyle.showArrival)
        #expect(!InlineLook(showsMinutes: true, showArrival: true).boardStyle.showArrival)
    }
}

@Suite("The Inline widget at its edges")
struct InlineEdgeTests {
    let now = Fixture.date("2026-11-24 07:01")

    private func board(_ minutes: [Double], delay: DelayLevel = .none) -> Board {
        Board(
            station: .journalSquare,
            rows: [
                BoardRow(
                    label: "33rd",
                    target: .thirtyThirdStreet,
                    delay: delay,
                    times: minutes.map { now.addingTimeInterval($0 * 60) }
                ),
            ]
        )
    }

    @Test func aBoardWithNoTrainsHasNoFace() {
        #expect(
            InlineFace.make(
                board: Board(station: .journalSquare, rows: []),
                look: InlineLook(),
                line: nil,
                now: now
            ) == nil
        )
        #expect(
            InlineFace.make(
                board: board([]),
                look: InlineLook(),
                line: nil,
                now: now
            ) == nil
        )
    }

    @Test func itNeverNamesMoreTrainsThanThereAreNorFewerThanOne() throws {
        let one = try #require(
            InlineFace.make(
                board: board([4]),
                look: InlineLook(maxTrains: 4),
                line: nil,
                now: now
            )
        )
        #expect(one.candidates == ["JSQ → 33rd 7:05"])
        let zero = try #require(
            InlineFace.make(
                board: board([4, 14]),
                look: InlineLook(maxTrains: 0),
                line: nil,
                now: now
            )
        )
        #expect(zero.candidates == ["JSQ → 33rd 7:05"])
        // The fullest line first, then one train fewer each time.
        let three = try #require(
            InlineFace.make(
                board: board([4, 14, 24]),
                look: InlineLook(showsFrom: false, maxTrains: 3),
                line: nil,
                now: now
            )
        )
        #expect(three.candidates == ["33rd 7:05, 7:15, 7:25", "33rd 7:05, 7:15", "33rd 7:05"])
    }

    @Test func minutesSayInOnlyBeforeACount() throws {
        let look = InlineLook(showsFrom: false, showsMinutes: true)
        #expect(
            try #require(
                InlineFace.make(
                    board: board([4, 24]),
                    look: look,
                    line: nil,
                    now: now
                )
            ).candidates.first == "33rd in 4 min, 24"
        )
        #expect(
            try #require(
                InlineFace.make(
                    board: board([0.5, 10]),
                    look: look,
                    line: nil,
                    now: now
                )
            ).candidates.first == "33rd Now, 10 min"
        )
        #expect(
            try #require(
                InlineFace.make(
                    board: board([75]),
                    look: look,
                    line: nil,
                    now: now
                )
            ).candidates.first == "33rd in 1 hr 15 min"
        )
    }

    @Test func aDelayLeadsTheLineWithItsSignAndAddsNoWord() throws {
        let minor = try #require(
            InlineFace.make(
                board: board([4], delay: .minor),
                look: InlineLook(),
                line: nil,
                now: now
            )
        )
        #expect(minor.symbol == WarningSign.small && minor.candidates == ["JSQ → 33rd 7:05"])
        let major = try #require(
            InlineFace.make(
                board: board([4], delay: .major),
                look: InlineLook(),
                line: nil,
                now: now
            )
        )
        #expect(major.symbol == WarningSign.big && major.candidates == ["JSQ → 33rd 7:05"])
        // With "Show a warning sign" off the line carries nothing: no sign, no "!".
        let plain = try #require(
            InlineFace.make(
                board: board([4], delay: .major),
                look: InlineLook(showsIssueMark: false),
                line: nil,
                now: now
            )
        )
        #expect(plain.symbol == nil && plain.candidates == ["JSQ → 33rd 7:05"])
        #expect(major.spokenText == "JSQ to 33rd 7:05, big issue or long delay")
        #expect(plain.spokenText == "JSQ to 33rd 7:05")
    }
}
