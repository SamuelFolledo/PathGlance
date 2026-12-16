import Foundation
import Testing
@testable import PathGlance

/// Each train's line, recorded when the schedule is imported (2026-12-12). The page
/// these tests import is `Fixture`'s made-up one, whose headers are written in the
/// shape the importer reads; PATH's real page has not been fed to them.
@Suite("Each train's line")
struct ScheduleLineTests {
    let schedule = Fixture.schedule
    /// A Tuesday morning, with every daytime line running.
    let morning = Fixture.date("2026-11-24 08:00")
    /// The same night, when Journal Square's trains run by way of Hoboken.
    let night = Fixture.date("2026-11-24 23:10")

    // MARK: The header

    static let jsq33: [Station] = [.journalSquare, .groveStreet, .newport, .christopherStreet, .ninthStreet, .fourteenthStreet, .twentyThirdStreet, .thirtyThirdStreet]
    static let via: [Station] = [.journalSquare, .groveStreet, .newport, .hoboken, .christopherStreet, .ninthStreet, .fourteenthStreet, .twentyThirdStreet, .thirtyThirdStreet]

    static let headers: [([Station], ScheduleLine?)] = [
        ([.newark, .harrison, .journalSquare, .groveStreet, .exchangePlace, .worldTradeCenter], .newarkWorldTrade),
        (jsq33, .journalSquare33),
        (via, .journalSquare33ViaHoboken),
        ([.hoboken, .christopherStreet, .ninthStreet, .fourteenthStreet, .twentyThirdStreet, .thirtyThirdStreet], .hoboken33),
        ([.hoboken, .newport, .exchangePlace, .worldTradeCenter], .hobokenWorldTrade),
        // Any other table has no line: the colour rule stays as it was for its trains.
        ([.newark, .harrison, .journalSquare, .thirtyThirdStreet], nil),
        ([.hoboken, .journalSquare, .thirtyThirdStreet], nil),
        ([.newark, .newport, .worldTradeCenter], nil),
        ([.journalSquare, .groveStreet], nil),
        ([], nil),
    ]

    @Test(arguments: headers)
    func aTablesHeaderSaysItsLineInEitherDirection(header: [Station], line: ScheduleLine?) {
        #expect(ScheduleLine.of(header: header) == line)
        #expect(ScheduleLine.of(header: header.reversed()) == line)
    }

    @Test func theStoredNumbersAndTheCodesAreFixed() {
        #expect(
            ScheduleLine.allCases.map(\.rawValue) == [0, 1, 2, 3, 4],
            "These numbers are in every stored schedule: never renumber"
        )
        #expect(
            ScheduleLine.allCases.map(
                \.code
            ) == ["NWK-WTC", "JSQ-33", "JSQ-33", "HOB-33", "HOB-WTC"],
            "The combined service is JSQ-33 to the issue model, which lists that line with Hoboken"
        )
    }

    // MARK: The importer

    private func lines(
        from origin: Station,
        to target: Station,
        after date: Date,
        limit: Int = 12
    ) -> Set<ScheduleLine?> {
        Set(
            schedule.departures(
                from: origin,
                to: target,
                after: date,
                limit: limit
            ).map(\.line)
        )
    }

    @Test func theImporterWritesEveryDeparturesLine() {
        for (station, list) in schedule.departures {
            #expect(list.allSatisfy { $0.line != nil }, "\(station)")
        }
        #expect(
            Set(
                schedule.departures.values.joined().compactMap(\.line)
            ) == Set(ScheduleLine.allCases)
        )
    }

    @Test func theThreeTripsOnceDrawnInOneColourHaveTheirTrainsOwnLines() {
        #expect(
            lines(
                from: .exchangePlace,
                to: .worldTradeCenter,
                after: morning
            ) == [.newarkWorldTrade, .hobokenWorldTrade]
        )
        #expect(
            lines(
                from: .christopherStreet,
                to: .thirtyThirdStreet,
                after: morning
            ) == [.journalSquare33, .hoboken33]
        )
        #expect(
            lines(
                from: .hoboken,
                to: .thirtyThirdStreet,
                after: morning,
                limit: 4
            ) == [.hoboken33]
        )
        #expect(
            lines(
                from: .hoboken,
                to: .thirtyThirdStreet,
                after: night,
                limit: 2
            ) == [.journalSquare33ViaHoboken]
        )
        #expect(
            lines(
                from: .christopherStreet,
                to: .thirtyThirdStreet,
                after: night,
                limit: 2
            ) == [.journalSquare33ViaHoboken]
        )
    }

    // MARK: The stored file

    @Test func aDepartureIsThreeNumbersOrFourWithItsLine() throws {
        let stored = try JSONEncoder().encode(
            [Departure(minute: 5, service: 0, downstream: 3), Departure(
                minute: 6,
                service: 1,
                downstream: 2,
                line: .hobokenWorldTrade
            )]
        )
        #expect(String(decoding: stored, as: UTF8.self) == "[[5,0,3],[6,1,2,4]]")
        let read = try JSONDecoder().decode(
            [Departure].self,
            from: Data("[[5,0,3],[6,1,2,4],[7,0,1,99]]".utf8)
        )
        #expect(
            read.map(\.line) == [nil, .hobokenWorldTrade, nil],
            "An older build's three numbers, a line, and a number this build does not know"
        )
        #expect(read.map(\.minute) == [5, 6, 7] && read.map(\.downstream) == [3, 2, 1])
    }

    /// The fixture as a build before 2026-12-12 stored it: no line on any departure.
    private var old: ScheduleData {
        var old = schedule
        old.departures = old.departures.mapValues { $0.map { Departure(
            minute: $0.minute,
            service: $0.service,
            downstream: $0.downstream
        ) } }
        return old
    }

    @Test func aScheduleStoredWithoutLinesStillReadsAndKeepsTheOldColours() throws {
        let read = try JSONDecoder().decode(ScheduleData.self, from: JSONEncoder().encode(old))
        #expect(read.departures.values.joined().allSatisfy { $0.line == nil })
        #expect(read.departures.mapValues(\.count) == schedule.departures.mapValues(\.count))
        #expect(
            colours(
                read,
                from: .exchangePlace,
                to: .worldTradeCenter,
                on: morning
            ) == [[.newarkWorldTrade]],
            "Red for every train, as before"
        )
        #expect(
            colours(
                read,
                from: .christopherStreet,
                to: .thirtyThirdStreet,
                on: morning
            ) == [[.journalSquare33]]
        )
    }

    @Test func theLineDoesNotMakeTheSameScheduleANewOne() {
        #expect(
            TimetableArchive.fingerprint(of: old) == TimetableArchive.fingerprint(of: schedule),
            "After the update the next download is the schedule already filed, not a new entry"
        )
    }

    @Test func twoTrainsAlikeButForTheirLineHaveOneOrder() {
        let a = Departure(minute: 5, service: 0, downstream: 3)
        let b = Departure(
            minute: 5,
            service: 0,
            downstream: 3,
            line: .newarkWorldTrade
        )
        let c = Departure(
            minute: 5,
            service: 0,
            downstream: 3,
            line: .hobokenWorldTrade
        )
        #expect(
            [c, b, a].sorted(
                by: Departure.inScheduleOrder
            ).map(\.line) == [nil, .newarkWorldTrade, .hobokenWorldTrade]
        )
    }

    // MARK: The colours

    @Test func aRecordedLineIsItsService() {
        #expect(
            PathService(.newarkWorldTrade) == .line(.newarkWorldTrade) && PathService(.journalSquare33) == .line(.journalSquare33)
        )
        #expect(
            PathService(.hoboken33) == .line(.hoboken33) && PathService(.hobokenWorldTrade) == .line(.hobokenWorldTrade)
        )
        #expect(PathService(.journalSquare33ViaHoboken) == .journalSquare33ViaHoboken)
    }

    @Test func theRecordedLineDecidesTheColourAndTheStopsDoWithoutIt() {
        func lines(_ origin: Station, _ target: Station, _ line: ScheduleLine?) -> [PathLine] {
            PathService.lines(
                origin: origin,
                target: target,
                terminal: target,
                viaHoboken: false,
                line: line
            )
        }
        #expect(
            lines(.exchangePlace, .worldTradeCenter, .hobokenWorldTrade) == [.hobokenWorldTrade]
        )
        #expect(lines(.exchangePlace, .worldTradeCenter, .newarkWorldTrade) == [.newarkWorldTrade])
        #expect(
            lines(.exchangePlace, .worldTradeCenter, nil) == [.newarkWorldTrade],
            "No line stored: the rule as it was"
        )
        #expect(lines(.christopherStreet, .thirtyThirdStreet, .hoboken33) == [.hoboken33])
        #expect(lines(.christopherStreet, .thirtyThirdStreet, nil) == [.journalSquare33])
        #expect(
            lines(
                .hoboken,
                .thirtyThirdStreet,
                .journalSquare33ViaHoboken
            ) == [.hoboken33, .journalSquare33],
            "The combined service at Hoboken: both colours, Hoboken's first"
        )
        #expect(
            lines(
                .christopherStreet,
                .thirtyThirdStreet,
                .journalSquare33ViaHoboken
            ) == [.journalSquare33, .hoboken33]
        )
        #expect(lines(.hoboken, .thirtyThirdStreet, nil) == [.hoboken33])
        #expect(
            PathService.lines(
                origin: .exchangePlace,
                target: .worldTradeCenter,
                terminal: nil,
                viaHoboken: false,
                line: .hobokenWorldTrade
            ) == [.hobokenWorldTrade],
            "A recorded line needs no stop times to read an end from"
        )
    }

    /// The distinct colours of the Trains tab's rows for one day's list.
    private func colours(
        _ schedule: ScheduleData,
        from origin: Station,
        to target: Station,
        on date: Date
    ) -> Set<[PathLine]> {
        let plan = TrainList.Builder(
            schedule: schedule,
            origin: origin,
            target: target,
            favorites: [],
            dayTypes: DayTypeLog(),
            now: date
        )
        return Set(
            plan.day(
                PathTime.calendar.startOfDay(for: date)
            ).rows.filter { $0.train != nil }.map(\.lines)
        )
    }

    @Test func theTrainsTabDrawsEachTrainInItsOwnLinesColours() {
        #expect(
            colours(
                schedule,
                from: .exchangePlace,
                to: .worldTradeCenter,
                on: morning
            ) == [[.newarkWorldTrade], [.hobokenWorldTrade]]
        )
        #expect(
            colours(
                schedule,
                from: .christopherStreet,
                to: .thirtyThirdStreet,
                on: morning
            ) == [[.journalSquare33], [.hoboken33], [.journalSquare33, .hoboken33]]
        )
        #expect(
            colours(
                schedule,
                from: .hoboken,
                to: .thirtyThirdStreet,
                on: morning
            ) == [[.hoboken33], [.hoboken33, .journalSquare33]],
            "By day Hoboken's own trains, at night the combined service in both colours"
        )
    }

    // MARK: Live trains

    @Test func aLiveTrainTakesTheLineOfTheScheduledTrainNearestIt() {
        let now = Fixture.date("2026-11-24 07:05")
        var plan = BoardPlan(
            station: .hoboken,
            targets: [.worldTradeCenter],
            schedule: schedule,
            now: now
        )
        plan.apply(
            realtime: [Fixture.arrival(
                .hoboken,
                "World Trade Center",
                at: Fixture.date("2026-11-24 07:21")
            )],
            now: now
        )
        let first = plan.groups[0].trains.first
        #expect(first?.isLive == true && first?.line == .hobokenWorldTrade)
    }

    // MARK: Issues

    @Test func anIssueIsReadAgainstTheTrainsOwnLineWhenItIsKnown() {
        #expect(
            IssueMatcher.lines(
                from: .christopherStreet,
                to: .thirtyThirdStreet,
                of: nil
            ) == ["HOB-33", "JSQ-33"]
        )
        #expect(
            IssueMatcher.lines(
                from: .christopherStreet,
                to: .thirtyThirdStreet,
                of: .hoboken33
            ) == ["HOB-33"]
        )
        #expect(
            IssueMatcher.lines(
                from: .christopherStreet,
                to: .thirtyThirdStreet,
                of: .journalSquare33ViaHoboken
            ) == ["JSQ-33"]
        )
        #expect(
            IssueMatcher.lines(
                from: .christopherStreet,
                to: .thirtyThirdStreet,
                of: .newarkWorldTrade
            ) == ["HOB-33", "JSQ-33"],
            "A line that does not run between the two is not believed"
        )
    }

    @Test func aSuspendedLineDoesNotMarkTheStopsOfAnotherLinesTrain() {
        let now = Fixture.date("2026-11-24 08:00")
        let suspended = PathGlance.Issue(
            id: "s",
            kind: .suspension,
            title: "JSQ-33 suspended",
            updates: [IssueUpdate(
                id: 1,
                date: now,
                subject: "JSQ-33 suspended",
                message: "JSQ-33 service is suspended."
            )],
            startedAt: now,
            affectedLines: ["JSQ-33"]
        )
        func statuses(_ line: ScheduleLine?) -> [IssueEffect.StopStatus?] {
            TrainStops.rows(
                origin: .christopherStreet,
                departs: now,
                stops: [(.ninthStreet, now.addingTimeInterval(60)), (.thirtyThirdStreet, now.addingTimeInterval(420))],
                target: .thirtyThirdStreet,
                effects: [IssueEffect(suspended)],
                isLive: false,
                line: line
            ).map(\.status)
        }
        #expect(statuses(.hoboken33) == [nil, nil, nil], "A Hoboken – 33rd Street train still runs")
        #expect(statuses(.journalSquare33) == [.suspended, .suspended, .suspended])
        #expect(
            statuses(nil) == [.suspended, .suspended, .suspended],
            "Line not known: any line between the two, as before"
        )
    }
}
