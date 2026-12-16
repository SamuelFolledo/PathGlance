import Foundation
import Testing
@testable import PathGlance

/// PATH's lines and their colours (`PathLine`), and which line or lines a train is drawn
/// in (`PathService`): the Timeline look's rail and dots, a `trainDivider`'s two lines
/// and the Issues tab's line diagram all ask here.
@Suite("PATH's lines and the colours of a service")
struct PathLineTests {
    @Test func theFourLinesHaveTheColoursOfPathsMap() {
        #expect(PathLine.newarkWorldTrade.hex == 0xEF3941, "Red")
        #expect(PathLine.hobokenWorldTrade.hex == 0x009E58, "Green")
        #expect(PathLine.journalSquare33.hex == 0xFDB827, "Yellow")
        #expect(PathLine.hoboken33.hex == 0x0082C6, "Blue")
        #expect(Set(PathLine.allCases.map(\.hex)).count == 4)
        #expect(
            PathLine.allCases.map(\.code).sorted() == PathLines.stations.keys.sorted(),
            "The codes PATH's alerts use"
        )
        #expect(
            PathLine.journalSquare33.name == "Journal Square – 33rd Street" && PathLine.hoboken33.name == "Hoboken – 33rd Street"
        )
        #expect(
            PathLine.newarkWorldTrade.name == "Newark – World Trade Center" && PathLine.hobokenWorldTrade.name == "Hoboken – World Trade Center"
        )
        #expect(
            PathLine.newarkWorldTrade.ends == [.newark, .worldTradeCenter] && PathLine.hoboken33.ends == [.hoboken, .thirtyThirdStreet]
        )
        #expect(PathLine(rawValue: "XYZ") == nil)
    }

    /// How well a colour stands against a background, as WCAG counts it: 3 to 1 is the
    /// least for a line or a ring, 4.5 to 1 for small words.
    private func contrast(_ a: UInt32, _ b: UInt32) -> Double {
        func luminance(_ hex: UInt32) -> Double {
            let parts = [(hex >> 16) & 0xFF, (hex >> 8) & 0xFF, hex & 0xFF].map { value -> Double in
                let c = Double(value) / 255
                return c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * parts[0] + 0.7152 * parts[1] + 0.0722 * parts[2]
        }
        let (x, y) = (luminance(a), luminance(b))
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }

    /// The colours are drawn on a card: white in light mode, #1C1C1E in dark. What is
    /// written in docs/shared/tokens.md is what is measured here.
    @Test(
        arguments: [(PathLine.newarkWorldTrade, 3.9, 4.3), (.hobokenWorldTrade, 3.5, 4.9), (.journalSquare33, 1.7, 9.8), (.hoboken33, 4.2, 4.1)] as [(PathLine, Double, Double)]
    )
    func howEachColourStandsOnALightAndADarkCard(line: PathLine, onLight: Double, onDark: Double) {
        #expect(
            abs(contrast(line.hex, 0xFFFFFF) - onLight) < 0.06,
            "\(line.code) on white: \(contrast(line.hex, 0xFFFFFF))"
        )
        #expect(
            abs(contrast(line.hex, 0x1C1C1E) - onDark) < 0.06,
            "\(line.code) on the dark card: \(contrast(line.hex, 0x1C1C1E))"
        )
    }

    @Test func onlyTheYellowFallsShortForALineAndOnlyOnLight() {
        for line in PathLine.allCases {
            #expect(
                contrast(line.hex, 0x1C1C1E) >= 3,
                "\(line.code) reads as a line on the dark card"
            )
            #expect(
                (contrast(line.hex, 0xFFFFFF) >= 3) == (line != .journalSquare33),
                "\(line.code) on white"
            )
            #expect(
                contrast(line.hex, 0xFFFFFF) < 4.5,
                "None is for small words on white: words stay primary or secondary"
            )
        }
    }

    // MARK: The colours of a service

    @Test func aPlainLineIsOneColourAndTheCombinedServiceTwoWithTheLineLookedAtFirst() {
        #expect(PathService.line(.newarkWorldTrade).lines() == [.newarkWorldTrade])
        #expect(
            PathService.line(.hoboken33).lines(viewed: .journalSquare33) == [.hoboken33],
            "A plain line is itself wherever it is seen from"
        )
        #expect(
            PathService.journalSquare33ViaHoboken.lines() == [.journalSquare33, .hoboken33],
            "Yellow then blue"
        )
        #expect(
            PathService.journalSquare33ViaHoboken.lines(
                viewed: .journalSquare33
            ) == [.journalSquare33, .hoboken33]
        )
        #expect(
            PathService.journalSquare33ViaHoboken.lines(
                viewed: .hoboken33
            ) == [.hoboken33, .journalSquare33],
            "From the Hoboken side the order flips"
        )
        #expect(
            PathService.journalSquare33ViaHoboken.lines(
                viewed: .newarkWorldTrade
            ) == [.journalSquare33, .hoboken33]
        )
    }

    @Test(
        arguments: [
            (Station.journalSquare, Station.thirtyThirdStreet, false, PathService.line(
                .journalSquare33
            )),
            (.journalSquare, .thirtyThirdStreet, true, .journalSquare33ViaHoboken),
            (.thirtyThirdStreet, .journalSquare, true, .journalSquare33ViaHoboken),
            (.newark, .worldTradeCenter, false, .line(.newarkWorldTrade)),
            (.worldTradeCenter, .newark, false, .line(.newarkWorldTrade)),
            (.hoboken, .worldTradeCenter, false, .line(.hobokenWorldTrade)),
            (.newport, .worldTradeCenter, false, .line(.hobokenWorldTrade)),
            (.hoboken, .thirtyThirdStreet, false, .line(.hoboken33)),
            (.thirtyThirdStreet, .hoboken, false, .line(.hoboken33)),
            // At Grove Street the end of the run says which line: Journal Square or Newark.
            (.groveStreet, .journalSquare, false, .line(.journalSquare33)),
            (.groveStreet, .newark, false, .line(.newarkWorldTrade)),
            (.groveStreet, .worldTradeCenter, false, .line(.newarkWorldTrade)),
            (.groveStreet, .thirtyThirdStreet, false, .line(.journalSquare33)),
            // Only the combined service runs between Hoboken and Journal Square's side.
            (.hoboken, .journalSquare, false, .journalSquare33ViaHoboken),
            (.journalSquare, .hoboken, false, .journalSquare33ViaHoboken),
            // Two lines share the stop and the end: the schedule cannot tell, and one is taken.
            (.exchangePlace, .worldTradeCenter, false, .line(.newarkWorldTrade)),
            (.christopherStreet, .thirtyThirdStreet, false, .line(.journalSquare33)),
        ] as [(Station, Station, Bool, PathService)]
    )
    func aTrainsServiceIsReadFromWhereItIsBoardedAndWhereItEnds(
        origin: Station,
        terminal: Station,
        via: Bool,
        service: PathService
    ) {
        #expect(PathService.of(origin: origin, terminal: terminal, viaHoboken: via) == service)
    }

    @Test func noServiceRunsBetweenStopsNoLineJoins() {
        #expect(
            PathService.of(origin: .newark, terminal: .thirtyThirdStreet, viaHoboken: false) == nil
        )
        #expect(PathService.of(origin: .harrison, terminal: .harrison, viaHoboken: false) == nil)
        #expect(
            PathService.lines(
                origin: .newark,
                target: .thirtyThirdStreet,
                terminal: .thirtyThirdStreet,
                viaHoboken: false
            ).isEmpty
        )
        #expect(
            PathService.lines(
                origin: .journalSquare,
                target: .thirtyThirdStreet,
                terminal: nil,
                viaHoboken: true
            ).isEmpty,
            "A train with no stop times has no end to read"
        )
    }

    @Test func onTheTrainsTabTheLineLookedAtComesFirst() {
        // From Journal Square, looking at 33rd Street: yellow, then blue.
        #expect(
            PathService.lines(
                origin: .journalSquare,
                target: .thirtyThirdStreet,
                terminal: .thirtyThirdStreet,
                viaHoboken: true
            ) == [.journalSquare33, .hoboken33]
        )
        #expect(
            PathService.lines(
                origin: .journalSquare,
                target: .thirtyThirdStreet,
                terminal: .thirtyThirdStreet,
                viaHoboken: false
            ) == [.journalSquare33]
        )
        // Standing at Hoboken, or looking at trains to it: blue, then yellow.
        #expect(
            PathService.lines(
                origin: .hoboken,
                target: .journalSquare,
                terminal: .journalSquare,
                viaHoboken: false
            ) == [.hoboken33, .journalSquare33]
        )
        #expect(
            PathService.lines(
                origin: .thirtyThirdStreet,
                target: .hoboken,
                terminal: .journalSquare,
                viaHoboken: true
            ) == [.hoboken33, .journalSquare33]
        )
        #expect(
            PathService.lines(
                origin: .thirtyThirdStreet,
                target: .journalSquare,
                terminal: .journalSquare,
                viaHoboken: true
            ) == [.journalSquare33, .hoboken33]
        )
        #expect(
            PathService.lines(
                origin: .thirtyThirdStreet,
                target: .hoboken,
                terminal: .hoboken,
                viaHoboken: false
            ) == [.hoboken33]
        )
    }

    // MARK: In the list

    private let now = Fixture.date("2026-11-24 09:00")

    private func list(_ origin: Station, _ target: Station) -> TrainList {
        TrainList.build(
            schedule: Fixture.schedule,
            origin: origin,
            target: target,
            favorites: [],
            arrivals: [],
            issues: [],
            dayTypes: DayTypeLog(),
            now: now
        )
    }

    @Test func aTrainDividerCarriesBothColoursWhereTrainsStartRunningViaHobokenAndOneWhereTheyStop() {
        // A weekday from Journal Square: via Hoboken until the morning, direct by day, via Hoboken again at night.
        let slots = list(.journalSquare, .thirtyThirdStreet).slots(byHour: false)
        let today = slots.filter { $0.id >= Fixture.date("2026-11-24 00:00").timeIntervalSince1970 && $0.id < Fixture.date("2026-11-25 00:00").timeIntervalSince1970 }
        let dividers = today.compactMap { slot -> (String, [PathLine])? in
            if case .trainDivider(let name) = slot.kind { return (name, slot.lines) }
            return nil
        }
        #expect(dividers.map(\.0) == ["33rd", "33rd via Hob"])
        #expect(
            dividers.first?.1 == [.journalSquare33],
            "Back to Journal Square – 33rd Street only: its colour alone"
        )
        #expect(
            dividers.last?.1 == [.journalSquare33, .hoboken33],
            "Via Hoboken from here: both, the line looked at first"
        )
        // Every train carries the colours of its own service, and a divider those of the train after it.
        for (index, slot) in today.enumerated() {
            if case .train(_, _, _, let route) = slot.kind {
                #expect(
                    slot.lines == (route.contains("via Hob") ? [.journalSquare33, .hoboken33] : [.journalSquare33]),
                    "\(route)"
                )
            } else if case .trainDivider = slot.kind {
                #expect(slot.lines == today[index + 1].lines)
            }
        }
        // Looking at Hoboken from 33rd Street the same change is blue first.
        let toHoboken = list(
            .thirtyThirdStreet,
            .hoboken
        ).slots(byHour: false).compactMap { slot -> [PathLine]? in
            if case .trainDivider = slot.kind { return slot.lines } else { return nil }
        }
        #expect(Set(toHoboken) == [[.hoboken33], [.hoboken33, .journalSquare33]])
    }

    @Test func otherLinesTrainsAreTheirOwnColour() {
        func lines(_ origin: Station, _ target: Station) -> Set<[PathLine]> {
            Set(list(origin, target).slots(byHour: false).filter(\.isTrain).map(\.lines))
        }
        #expect(lines(.journalSquare, .worldTradeCenter) == [[.newarkWorldTrade]])
        #expect(lines(.journalSquare, .newark) == [[.newarkWorldTrade]])
        #expect(lines(.hoboken, .worldTradeCenter) == [[.hobokenWorldTrade]])
    }

    @Test(arguments: TrainsLook.allCases)
    func everyDayBeginsWithADayDividerInEveryLook(look: TrainsLook) {
        let built = list(.journalSquare, .thirtyThirdStreet)
        let slots = built.slots(byHour: look.groupsByHour)
        let days = slots.compactMap { slot -> (String, Bool)? in
            if case .dayDivider(let title, let isToday) = slot.kind { return (title, isToday) }
            return nil
        }
        #expect(days.count == built.days.count, "One thing marks a new day, once a day")
        #expect(days.map(\.0) == built.days.map(\.title))
        #expect(days.filter(\.1).map(\.0) == ["Today · Tue, Nov 24"], "Only today's is today's")
        #expect(
            days.contains { $0.0 == "Tomorrow · Wed, Nov 25" } && days.contains { $0.0 == "Yesterday · Mon, Nov 23" }
        )
        if case .dayDivider = slots[0].kind {} else { Issue.record(
            "The list begins with its first day"
        ) }
    }

    // MARK: The Issues tab's diagram

    @Test func theIssuesDiagramIsItsLinesColourAndBothWhenHobokenIsOnJournalSquares() {
        func issue(_ message: String, lines: [String]) -> PathGlance.Issue {
            PathGlance.Issue(
                id: "i",
                kind: .delay,
                title: "Delay",
                updates: [IssueUpdate(
                    id: 1,
                    date: now,
                    subject: "PATHAlert",
                    message: message
                )],
                startedAt: now,
                affectedLines: lines
            )
        }
        for line in PathLine.allCases {
            #expect(
                IssueBoard.strip(line.code, issues: []).lines == [line],
                "\(line.code) in good service is its own colour"
            )
        }
        let via = IssueBoard.strip(
            "JSQ-33",
            issues: [issue("JSQ-33 via HOB trains delayed at Hoboken.", lines: ["JSQ-33"])]
        )
        #expect(via.stops.contains { $0.station == .hoboken })
        #expect(
            via.lines == [.journalSquare33, .hoboken33],
            "Drawn with Hoboken it is the combined service, its own colour first"
        )
        #expect(
            IssueBoard.strip(
                "JSQ-33",
                issues: [issue("JSQ-33 delayed at Grove St.", lines: ["JSQ-33"])]
            ).lines == [.journalSquare33]
        )
        #expect(IssueBoard.strip("XYZ", issues: []).lines.isEmpty)
        #expect(PathLines.color("XYZ") == .gray)
    }
}
