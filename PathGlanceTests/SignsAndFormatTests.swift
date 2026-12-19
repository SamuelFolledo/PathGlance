import Foundation
import SwiftUI
import Testing
import UIKit
@testable import PathGlance

// The owner's decisions of 2026-12-02 (docs/decisions.md): one warning sign in two
// weights, the Rectangle's top row, "Number of trains" and "Number of lines", "Fill the
// room", the presets left, and the major holidays. Every preset is pinned here field by
// field and by what it reads on the sample trains, so a default cannot change unnoticed.

/// Every stored field of a look as "name=value", in the order it is declared. A field
/// added later shows up here by itself, and the tables below then have to name it.
private func fields<Look>(_ look: Look) -> [String] {
    Mirror(reflecting: look).children.map { "\($0.label ?? "?")=\($0.value)" }
}

/// `base` with the fields named in `changes` set to their new values.
private func fields(_ base: [String], changing changes: [String: String]) -> [String] {
    var left = changes
    let result = base.map { field -> String in
        let name = String(field.prefix { $0 != "=" })
        guard let value = left.removeValue(forKey: name) else { return field }
        return "\(name)=\(value)"
    }
    precondition(left.isEmpty, "No such field: \(left.keys.sorted())")
    return result
}

@Suite("Every built-in preset: its defaults and what it reads")
struct PresetTableTests {
    // MARK: Rectangle

    /// A Rectangle look as built with nothing changed: every field of `WidgetStyle`.
    static let rectangleDefaults = [
        "density=compact", "timeFormat=full", "showArrival=false", "maxTimes=8", "skipNext=false", "showsPeriod=false", "compress=false",
        "showsHeader=true", "showsMinutes=false", "lines=2", "fillsRoom=true", "showsUnits=true", "unitStyle=long", "showsRide=false",
        "boldStations=true", "boldTimes=false", "periodOnEvery=false",
    ]

    /// id, name, font, what differs from the defaults, and what the widget reads on the
    /// sample trains: the top row when it has one, then its lines.
    static let rectangles: [(id: String, name: String, font: WidgetFontStyle, changes: [String: String], reads: [String])] = [
        ("default", "Default", .standard, [:],
         ["From J Sq | 9:16 AM", "33rd 9:20, 9:30, 9:40, 9:50", "WTC 9:23, 9:33, 9:43, 9:53"]),
        ("packed", "Packed", .condensed, ["timeFormat": "short"],
         ["From J Sq | 9:16 AM", "33rd 9:20 :30 :40 :50 10:00", "WTC 9:23 :33 :43 :53 10:03"]),
        ("large", "Large", .rounded, ["density": "regular", "timeFormat": "short", "maxTimes": "3"],
         ["From J Sq | 9:16 AM", "33rd 9:20 :30 :40", "WTC 9:23 :33 :43"]),
        ("arrivals", "Next train", .standard, ["density": "regular", "showArrival": "true", "maxTimes": "2"],
         ["From J Sq | 9:16 AM", "33rd 9:20→9:42, 9:30", "WTC 9:23→9:35, 9:33"]),
        ("board", "Departure board", .monospaced, ["timeFormat": "short"],
         ["From J Sq | 9:16 AM", "33rd 9:20 :30 :40 :50 10:00", "WTC 9:23 :33 :43 :53 10:03"]),
        ("timetable", "Schedule", .serif, [:],
         ["From J Sq | 9:16 AM", "33rd 9:20, 9:30, 9:40, 9:50", "WTC 9:23, 9:33, 9:43, 9:53"]),
        ("soft", "Soft", .rounded, [:],
         ["From J Sq | 9:16 AM", "33rd 9:20, 9:30, 9:40, 9:50", "WTC 9:23, 9:33, 9:43, 9:53"]),
        ("commuter", "Commuter", .condensed, ["showArrival": "true"],
         ["From J Sq | 9:16 AM", "33rd 9:20→9:42, 9:30, 9:40, 9:50", "WTC 9:23→9:35, 9:33, 9:43, 9:53"]),
        ("nexttwo", "Next two", .rounded, ["density": "regular", "maxTimes": "2"],
         ["From J Sq | 9:16 AM", "33rd 9:20, 9:30", "WTC 9:23, 9:33"]),
        ("terminal", "Terminal", .monospaced, ["density": "regular", "timeFormat": "short", "maxTimes": "4"],
         ["From J Sq | 9:16 AM", "33rd 9:20 :30 :40 :50", "WTC 9:23 :33 :43 :53"]),
        ("headline", "Headline", .serif, ["density": "regular", "timeFormat": "short", "maxTimes": "3"],
         ["From J Sq | 9:16 AM", "33rd 9:20 :30 :40", "WTC 9:23 :33 :43"]),
        ("threelines", "Three lines", .standard, ["timeFormat": "short", "showsHeader": "false", "lines": "3"],
         ["33rd 9:20 :30 :40 :50 10:00", "WTC 9:23 :33 :43 :53 10:03", "NWK 9:25 :40 :55 10:10 :25"]),
        ("countdown", "Countdown", .standard, ["showsMinutes": "true", "unitStyle": "short"],
         ["From J Sq | 9:16 AM", "33rd 4m, 14, 24, 34", "WTC 7m, 17, 27, 37"]),
        ("ridetime", "Ride time", .standard, ["showsMinutes": "true", "unitStyle": "short", "showsRide": "true"],
         ["From J Sq | 9:16 AM", "33rd 4m→22m, 14, 24, 34", "WTC 7m→12m, 17, 27, 37"]),
        ("myline", "My line", .rounded, ["density": "large", "timeFormat": "short", "maxTimes": "3", "lines": "1", "fillsRoom": "false"],
         ["From J Sq | 9:16 AM", "33rd 9:20 :30 :40"]),
        ("nightowl", "Night owl", .standard, ["showsPeriod": "true", "periodOnEvery": "true"],
         ["From J Sq | 9:16 AM", "33rd 9:20 AM, 9:30 AM, 9:40 AM, 9:50 AM", "WTC 9:23 AM, 9:33 AM, 9:43 AM, 9:53 AM"]),
        ("boldtimes", "Bold times", .standard, ["boldTimes": "true"],
         ["From J Sq | 9:16 AM", "33rd 9:20, 9:30, 9:40, 9:50", "WTC 9:23, 9:33, 9:43, 9:53"]),
    ]

    /// The ids of `rows` in the strip's order: Default first, then A to Z by name
    /// (`PresetOrder`, 2026-12-10). The tables above are in the order the presets came.
    static func stripOrder(_ rows: [(id: String, name: String)]) -> [String] {
        rows.filter { $0.id == "default" }.map(\.id)
            + rows.filter { $0.id != "default" }.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }.map(\.id)
    }

    /// What a Rectangle look reads on the sample: the top row as its two texts, then each
    /// line at the number of trains its size holds, capped by "Number of trains to show".
    static func reads(_ look: WidgetLook) -> [String] {
        let board = SampleBoard.board(style: look.style)
        let header = look.style.showsHeader ? ["\(BoardHeader.from(board.station)) | \(BoardHeader.updated(SampleBoard.now))"] : []
        return header + board.lines(perLine: min(board.perLine, look.style.maxTimes)).map(\.text)
    }

    @Test func theRectanglePresetsAreTheseSixteenInThisOrder() {
        #expect(
            WidgetPreset.builtIn.map(\.id) == PresetTableTests.stripOrder(
                PresetTableTests.rectangles.map { ($0.id, $0.name) }
            )
        )
        #expect(
            Set(WidgetPreset.builtIn.map(\.name)) == Set(PresetTableTests.rectangles.map(\.name))
        )
        #expect(
            fields(WidgetStyle()) == PresetTableTests.rectangleDefaults,
            "A new field needs a line in the table"
        )
    }

    @Test(arguments: PresetTableTests.rectangles.map(\.id))
    func aRectanglePresetHasItsDefaults(id: String) throws {
        let expected = try #require(PresetTableTests.rectangles.first { $0.id == id })
        let preset = try #require(WidgetPreset.builtIn.first { $0.id == id })
        #expect(preset.look.font == expected.font)
        #expect(
            fields(preset.look.style) == fields(
                PresetTableTests.rectangleDefaults,
                changing: expected.changes
            )
        )
    }

    @Test(arguments: PresetTableTests.rectangles.map(\.id))
    func aRectanglePresetReadsThisOnTheSample(id: String) throws {
        let expected = try #require(PresetTableTests.rectangles.first { $0.id == id })
        let preset = try #require(WidgetPreset.builtIn.first { $0.id == id })
        #expect(PresetTableTests.reads(preset.look) == expected.reads)
        // Nothing is wrong on the sample, so no preset shows a sign anywhere.
        let board = SampleBoard.board(style: preset.look.style)
        #expect(
            board.stationSign == .none && board.signs(
                for: board.lines,
                showsStation: preset.look.style.showsHeader
            ).allSatisfy { $0 == .none }
        )
    }

    // MARK: Round

    static let roundDefaults = [
        "font=standard", "skipNext=false", "showsPeriod=false", "showsMinutes=true", "showsFrom=true", "showsUnit=true",
        "unitStyle=long", "showsRide=false", "maxTrains=1", "lines=1", "showsArrival=false", "lineBelow=false",
        "density=regular", "usesRectangleFont=false", "usesRectangleSize=false",
        "boldStations=true", "boldTimes=false", "showsCircle=true",
    ]

    static let rounds: [(id: String, name: String, changes: [String: String], reads: [String])] = [
        ("default", "Default", [:], ["JSQ", "4 min", "33rd"]),
        ("clock", "Clock time", ["showsMinutes": "false"], ["JSQ", "9:20", "33rd"]),
        ("nexttwo", "Next two", ["font": "rounded", "maxTrains": "2"], ["JSQ", "4m, 14", "33rd"]),
        ("twolines", "Two lines", ["font": "condensed", "showsFrom": "false", "lines": "2"], ["33rd 4m", "WTC 7m"]),
        ("arrival", "Arrival", ["showsMinutes": "false", "showsArrival": "true"], ["JSQ→33rd", "9:20", "→9:42"]),
        ("bignumber", "Big number", ["showsFrom": "false", "lineBelow": "true"], ["4 min", "33rd"]),
        ("bare", "Bare", ["showsCircle": "false"], ["JSQ", "4 min", "33rd"]),
        ("ridetime", "Ride time", ["showsFrom": "false", "unitStyle": "short", "showsRide": "true"], ["33rd", "4m", "→22m"]),
        ("nightowl", "Night owl", ["showsPeriod": "true", "showsMinutes": "false"], ["JSQ", "9:20 AM", "33rd"]),
    ]

    @Test func theRoundPresetsAreTheseSevenInThisOrder() {
        #expect(
            RoundPreset.builtIn.map(\.id) == PresetTableTests.stripOrder(
                PresetTableTests.rounds.map { ($0.id, $0.name) }
            )
        )
        #expect(Set(RoundPreset.builtIn.map(\.name)) == Set(PresetTableTests.rounds.map(\.name)))
        #expect(
            fields(RoundLook()) == PresetTableTests.roundDefaults,
            "A new field needs a line in the table"
        )
        // Badge and There by were removed on 2026-12-02.
        #expect(!RoundPreset.builtIn.contains { $0.id == "badge" || $0.id == "thereby" })
        #expect(
            RoundContent.allCases.map(\.rawValue) == ["minutes", "clock", "nextTwo", "twoLines", "arrival", "bigNumber"]
        )
    }

    @Test(arguments: PresetTableTests.rounds.map(\.id))
    func aRoundPresetHasItsDefaults(id: String) throws {
        let expected = try #require(PresetTableTests.rounds.first { $0.id == id })
        let preset = try #require(RoundPreset.builtIn.first { $0.id == id })
        #expect(
            fields(preset.look) == fields(
                PresetTableTests.roundDefaults,
                changing: expected.changes
            )
        )
    }

    @Test(arguments: PresetTableTests.rounds.map(\.id))
    func aRoundPresetReadsThisOnTheSample(id: String) throws {
        let expected = try #require(PresetTableTests.rounds.first { $0.id == id })
        let look = try #require(RoundPreset.builtIn.first { $0.id == id }).look
        let face = try #require(
            RoundFace.make(
                board: SampleBoard.board(style: look.boardStyle),
                look: look,
                line: nil,
                now: SampleBoard.now
            )
        )
        #expect(face.parts == expected.reads)
        #expect(face.sign == .none && !face.isSuspended)
    }

    // MARK: Inline

    static let inlineDefaults = [
        "showsFrom=true", "showsMinutes=false", "skipNext=false", "showsIssueMark=true", "showArrival=false", "timeFormat=full", "maxTrains=2",
        "showsPeriod=false", "showsUnits=true", "unitStyle=long", "showsRide=false", "lines=1",
    ]

    static let inlines: [(id: String, name: String, changes: [String: String], reads: [String])] = [
        ("default", "Default", [:], ["JSQ → 33rd 9:20, 9:30", "JSQ → 33rd 9:20"]),
        ("arrival", "Arrival", ["showArrival": "true", "maxTrains": "1"], ["JSQ → 33rd 9:20 → 9:42"]),
        ("minutes", "Minutes", ["showsMinutes": "true"], ["JSQ → 33rd in 4 min, 14", "JSQ → 33rd in 4 min"]),
        ("packed", "Packed", ["showsFrom": "false", "timeFormat": "short", "maxTrains": "4", "lines": "2"],
         ["33rd 9:20 :30 :40 :50 · WTC 9:23 :33 :43 :53", "33rd 9:20 :30 :40 · WTC 9:23 :33 :43", "33rd 9:20 :30 · WTC 9:23 :33", "33rd 9:20 · WTC 9:23",
          "33rd 9:20 :30 :40 :50", "33rd 9:20 :30 :40", "33rd 9:20 :30", "33rd 9:20"]),
        ("three", "Three trains", ["showsFrom": "false", "maxTrains": "3"], ["33rd 9:20, 9:30, 9:40", "33rd 9:20, 9:30", "33rd 9:20"]),
        ("bothlines", "Two lines", ["showsFrom": "false", "showsMinutes": "true", "maxTrains": "1", "unitStyle": "short", "lines": "2"],
         ["33rd 4m · WTC 7m", "33rd in 4m"]),
        ("ridetime", "Ride time", ["showsFrom": "false", "showsMinutes": "true", "unitStyle": "short", "showsRide": "true"],
         ["33rd in 4m → 22m, 14", "33rd in 4m → 22m"]),
        ("nightowl", "Night owl", ["showsPeriod": "true"], ["JSQ → 33rd 9:20, 9:30 AM", "JSQ → 33rd 9:20 AM"]),
    ]

    @Test func theInlinePresetsAreTheseSixInThisOrder() {
        #expect(
            InlinePreset.builtIn.map(\.id) == PresetTableTests.stripOrder(
                PresetTableTests.inlines.map { ($0.id, $0.name) }
            )
        )
        #expect(Set(InlinePreset.builtIn.map(\.name)) == Set(PresetTableTests.inlines.map(\.name)))
        #expect(
            fields(InlineLook()) == PresetTableTests.inlineDefaults,
            "A new field needs a line in the table"
        )
        // "Both lines" became "Two lines" on 2026-12-02; its id did not change.
        #expect(InlinePreset.builtIn.first { $0.id == "bothlines" }?.name == "Two lines")
    }

    @Test(arguments: PresetTableTests.inlines.map(\.id))
    func anInlinePresetHasItsDefaults(id: String) throws {
        let expected = try #require(PresetTableTests.inlines.first { $0.id == id })
        let preset = try #require(InlinePreset.builtIn.first { $0.id == id })
        #expect(
            fields(preset.look) == fields(
                PresetTableTests.inlineDefaults,
                changing: expected.changes
            )
        )
    }

    @Test(arguments: PresetTableTests.inlines.map(\.id))
    func anInlinePresetReadsThisOnTheSample(id: String) throws {
        let expected = try #require(PresetTableTests.inlines.first { $0.id == id })
        let look = try #require(InlinePreset.builtIn.first { $0.id == id }).look
        let face = try #require(
            InlineFace.make(
                board: SampleBoard.board(style: look.boardStyle),
                look: look,
                line: nil,
                now: SampleBoard.now
            )
        )
        #expect(face.candidates == expected.reads)
        // All is well on the sample: no sign, and no train or check symbol in its place.
        #expect(face.symbol == nil)
    }

    @Test func noPresetNameChangedButTheOneAskedFor() {
        #expect(WidgetPreset.builtIn.first { $0.id == "nightowl" }?.name == "Night owl")
        #expect(WidgetPreset.builtIn.first { $0.id == "timetable" }?.name == "Schedule")
    }
}

@Suite("How big an issue is: the word list and the minutes")
struct SeverityTests {
    private let now = Fixture.date("2026-11-24 07:01")

    @Test(
        arguments: [
            "JSQ-33 service is suspended due to a track condition.",
            "NWK-WTC suspended in both directions.",
            "A suspension of HOB-WTC service is in effect.",
            "Service suspensions are in effect.",
            "PATH is suspending service between Journal Square and Newark.",
            "There is no service between Hoboken and 33rd Street.",
            "HOB-33 is not running this weekend.",
            "Trains are bypassing Christopher Street.",
            "JSQ-33 trains will bypass 9th Street.",
            "Trains bypassed Grove Street.",
            "JSQ-33 is single-tracking between Newport and Christopher Street.",
            "Expect single tracking overnight.",
            "Trains are single-tracked through the tunnel.",
            "Journal Square station is closed due to police activity.",
            "Christopher Street station closed until further notice.",
            "Grove Street station remains closed.",
        ]
    )
    func theseWordsMakeABigIssue(text: String) {
        #expect(IssueWording.saysBig(text))
    }

    @Test(
        arguments: [
            "JSQ-33 delayed. Dispatch has reported a signal problem.",
            "Elevator at Journal Square is out of service.",
            "Expect crowding at 33rd Street after the game.",
            "Planned work this weekend. Allow extra time.",
            "JSQ-33 service has resumed after an earlier suspension.",
            "The suspension has ended. Trains are operating normally.",
            "An unsuspended, bypassless sentence about trackwork.",
            "The elevator at Journal Square station is out of service. The Grove Street entrance is closed.",
            "The 9th Street stairway is closed for repairs.",
            "",
        ]
    )
    func theseDoNot(text: String) {
        #expect(!IssueWording.saysBig(text))
    }

    @Test func theWordListIsInOnePlace() {
        #expect(
            IssueWording.bigWords.map(\.word) == ["suspend", "suspension", "no service", "not running", "bypass", "single[- ]track",
            "station (is |are |remains |remain |has been |will be )?closed"]
        )
    }

    private func issue(_ messages: [String], title: String = "PATH alert") -> PathGlance.Issue {
        PathGlance.Issue(
            id: UUID().uuidString,
            kind: .other,
            title: title,
            updates: messages.enumerated().map { IssueUpdate(
                id: $0.offset,
                date: now,
                subject: "PATHAlert",
                message: $0.element
            ) },
            startedAt: now,
            endedAt: nil
        )
    }

    @Test func onlyTheLatestUpdateDecidesTheWeight() {
        #expect(issue(["JSQ-33 delayed."]).severity == .minor)
        #expect(issue(["JSQ-33 delayed.", "JSQ-33 service is suspended."]).severity == .major)
        // Down from a suspension to residual delays: a small issue again.
        #expect(
            issue(
                ["JSQ-33 service is suspended.", "JSQ-33 running with residual delays."]
            ).severity == .minor
        )
        // With no update at all the title is all there is to read.
        #expect(issue([], title: "No service on HOB-33").severity == .major)
        #expect(issue([], title: "Notice").severity == .minor)
    }

    @Test(
        arguments: [(0, DelayLevel.none), (9, .none), (10, .minor), (29, .minor), (30, .major), (75, .major)]
    )
    func tenMinutesIsSmallAndThirtyIsBig(minutes: Int, expected: DelayLevel) {
        #expect(BoardPlan.delayLevel(minutes: minutes) == expected)
        #expect(BoardPlan.smallDelay == 10 && BoardPlan.bigDelay == 30)
    }

    /// The same thresholds through the live feed. Saturdays run every 20 minutes at
    /// Journal Square, so only up to 19 minutes late can be told from the next train.
    @Test(arguments: [(9, DelayLevel.none), (10, .minor), (16, .minor)])
    func aLiveTrainThisLateGetsThisSign(minutes: Int, expected: DelayLevel) {
        let saturday = Fixture.date("2026-11-28 07:15")
        var plan = BoardPlan(station: .journalSquare, schedule: Fixture.schedule, now: saturday)
        plan.apply(
            realtime: [Fixture.arrival(
                .journalSquare,
                "33rd Street",
                at: Fixture.date("2026-11-28 07:23").addingTimeInterval(TimeInterval(minutes * 60))
            )],
            now: saturday
        )
        #expect(plan.groups[0].delay == expected)
        #expect(plan.board(at: saturday).lines[0].delay == expected)
    }

    /// Thirty minutes or more behind used to be ignored as "a break in service".
    @Test func halfAnHourBehindIsTheFilledSign() {
        let sunday = Fixture.date("2026-11-29 07:35")
        var plan = BoardPlan(
            station: .hoboken,
            targets: [.worldTradeCenter],
            schedule: Fixture.schedule,
            now: sunday
        )
        plan.apply(
            realtime: [Fixture.arrival(
                .hoboken,
                "World Trade Center",
                at: Fixture.date("2026-11-29 08:45")
            )],
            now: sunday
        )
        #expect(plan.groups[0].delay == .major)
        let board = plan.board(at: sunday)
        #expect(board.signs(for: board.lines, showsStation: true).first == .major)
    }
}

@Suite("Where the warning sign goes")
struct SignPlacementTests {
    private let now = Fixture.date("2026-11-24 07:01")

    private func issue(
        _ message: String,
        kind: IssueKind = .other,
        lines: [String] = []
    ) -> PathGlance.Issue {
        PathGlance.Issue(
            id: UUID().uuidString,
            kind: kind,
            title: "PATH alert",
            updates: [IssueUpdate(
                id: 1,
                date: now,
                subject: "PATHAlert",
                message: message
            )],
            startedAt: now,
            endedAt: nil,
            affectedLines: lines
        )
    }

    private func board(
        _ issues: [PathGlance.Issue],
        style: WidgetStyle = WidgetStyle(),
        station: Station = .journalSquare
    ) -> Board {
        var plan = BoardPlan(station: station, schedule: Fixture.schedule, now: now)
        plan.style = style
        plan.apply(issues: issues, muted: [])
        return plan.board(at: now)
    }

    private func signs(_ board: Board, showsStation: Bool = true) -> [DelayLevel] {
        board.signs(for: board.lines, showsStation: showsStation)
    }

    private var stationIssue: PathGlance.Issue { issue(
        "Elevator at Journal Square is out of service.",
        kind: .elevator
    ) }
    private var bypass: PathGlance.Issue { issue(
        "Trains are bypassing Journal Square due to police activity."
    ) }
    private var lineDelay: PathGlance.Issue { issue(
        "JSQ-33 delayed. Dispatch has reported a signal problem.",
        kind: .delay,
        lines: ["JSQ-33"]
    ) }
    private var suspension: PathGlance.Issue { issue(
        "JSQ-33 service is suspended.",
        kind: .suspension,
        lines: ["JSQ-33"]
    ) }

    @Test func nothingWrongMeansNoSignAnywhere() {
        let board = board([])
        #expect(board.stationSign == .none && !board.hasAlert && signs(board) == [.none, .none])
        #expect(DelayLevel.none.symbolName == nil)
    }

    @Test func theTwoWeightsAreOneSymbolOutlineAndFilled() {
        #expect(
            DelayLevel.minor.symbolName == "exclamationmark.triangle" && WarningSign.small == "exclamationmark.triangle"
        )
        #expect(
            DelayLevel.major.symbolName == "exclamationmark.triangle.fill" && WarningSign.big == "exclamationmark.triangle.fill"
        )
    }

    @Test func aStationIssueGoesLeftOfFromOnly() {
        let small = board([stationIssue])
        #expect(small.stationSign == .minor && signs(small) == [.none, .none])
        // Trains skipping the station is a big one.
        let big = board([bypass])
        #expect(big.stationSign == .major && signs(big) == [.none, .none])
    }

    @Test func aLineIssueGoesLeftOfThatLinesNameOnly() {
        let board = board([lineDelay])
        #expect(board.stationSign == .none)
        #expect(board.lines.map(\.label) == ["33rd", "WTC"] && signs(board) == [.minor, .none])
        // Big by its wording, with no delay or suspension word for PATH's line list to catch.
        let tracks = self.board(
            [issue("JSQ-33 is single-tracking between Newport and Christopher Street.")]
        )
        #expect(signs(tracks) == [.major, .none] && tracks.stationSign == .none)
    }

    @Test func bothCanShowAtOnce() {
        let two = board([stationIssue, lineDelay])
        #expect(two.stationSign == .minor && signs(two) == [.minor, .none])
        // One issue can be about the station and a line.
        let one = board([issue("JSQ-33 trains are bypassing Journal Square.")])
        #expect(one.stationSign == .major && signs(one) == [.major, .none])
        // The heavier of two issues on the same line wins.
        let heavier = board([lineDelay, issue("JSQ-33 is single-tracking.")])
        #expect(signs(heavier) == [.major, .none])
    }

    @Test func aSuspendedLineSaysSoAndNeedsNoSign() {
        let board = board([suspension])
        #expect(board.lines[0].text == "33rd Suspended" && board.lines[0].status == .suspended)
        #expect(signs(board) == [.none, .none] && board.stationSign == .none)
        #expect(board.lines[0].spokenText == "To 33rd Street: suspended")
    }

    @Test func withTheStationRowHiddenTheStationsSignGoesOnTheFirstLine() {
        var style = WidgetStyle()
        style.showsHeader = false
        let station = board([stationIssue], style: style)
        #expect(signs(station, showsStation: false) == [.minor, .none])
        // With the row shown the same board keeps the sign off the lines.
        #expect(signs(station, showsStation: true) == [.none, .none])
        // The first line's own sign and the station's share the place: the heavier shows.
        #expect(
            signs(board([bypass, lineDelay], style: style), showsStation: false) == [.major, .none]
        )
        #expect(
            signs(
                board([stationIssue, issue("JSQ-33 is single-tracking.")], style: style),
                showsStation: false
            ) == [.major, .none]
        )
        // A suspended first line carries none, so the station's goes to the next line.
        #expect(
            signs(
                board([stationIssue, suspension], style: style),
                showsStation: false
            ) == [.none, .minor]
        )
    }

    @Test func aLineThatFillsTheRoomHasItsSignOnItsFirstRowOnly() {
        var style = WidgetStyle()
        style.lines = 1
        let board = board([lineDelay], style: style)
        #expect(board.lines.count == 2 && signs(board) == [.minor, .none])
    }

    @Test func anIssueElsewhereIsNotShownAndOneThatNamesNoPlaceIs() {
        #expect(
            !board([issue("Elevator at Harrison is out of service.", kind: .elevator)]).hasAlert
        )
        let other = board(
            [issue("NWK-WTC delayed.", kind: .delay, lines: ["NWK-WTC"])],
            station: .ninthStreet
        )
        #expect(!other.hasAlert && signs(other).allSatisfy { $0 == .none })
        // Nothing named: taken to be about all of PATH, this station included.
        #expect(board([issue("Expect crowding after tonight's game.")]).stationSign == .minor)
    }

    @Test func mutedEndedAndMeasuredIssuesPutNoSignAnywhere() {
        var plan = BoardPlan(station: .journalSquare, schedule: Fixture.schedule, now: now)
        var ended = lineDelay
        ended.endedAt = now
        var measured = lineDelay
        measured.detected = true
        plan.apply(issues: [stationIssue, ended, measured], muted: [.elevator, .other])
        let board = plan.board(at: now)
        #expect(board.stationSign == .none && signs(board) == [.none, .none])
        // A big issue filed under Notice is the one thing muting notices does not hide.
        var withBig = BoardPlan(station: .journalSquare, schedule: Fixture.schedule, now: now)
        withBig.apply(issues: [bypass], muted: [.elevator, .other])
        let big = withBig.board(at: now)
        #expect(bypass.kind != .other || big.stationSign == .major || signs(big).contains(.major))
    }

    @Test func voiceOverSaysTheSignInWords() {
        let board = board([lineDelay, issue("JSQ-33 is single-tracking.")])
        #expect(board.lines[0].spokenText.hasPrefix("To 33rd Street, big issue or long delay: "))
        #expect(
            self.board([lineDelay]).lines[0].spokenText.hasPrefix(
                "To 33rd Street, small issue or short delay: "
            )
        )
        #expect(self.board([]).lines[0].spokenText.hasPrefix("To 33rd Street: "))
    }

    // MARK: Round and Inline

    private func sample(
        station: DelayLevel = .none,
        first: DelayLevel = .none,
        second: DelayLevel = .none,
        status: LineStatus? = nil
    ) -> Board {
        var board = SampleBoard.board(style: WidgetStyle())
        board.stationSign = station
        board.rows[0].delay = first
        board.rows[0].status = status
        board.rows[1].delay = second
        return board
    }

    private func round(_ board: Board, _ look: RoundLook = RoundLook()) -> RoundFace? {
        RoundFace.make(
            board: board,
            look: look,
            line: nil,
            now: SampleBoard.now
        )
    }

    private func inline(_ board: Board, _ look: InlineLook = InlineLook()) -> InlineFace? {
        InlineFace.make(
            board: board,
            look: look,
            line: nil,
            now: SampleBoard.now
        )
    }

    @Test func theCircleHasOneSignOnTopByWeight() {
        #expect(round(sample())?.sign == DelayLevel.none)
        #expect(round(sample(first: .minor))?.sign == .minor)
        #expect(round(sample(first: .major))?.sign == .major)
        // The station's sign has no other place in the circle: the heavier of the two.
        #expect(round(sample(station: .minor))?.sign == .minor)
        #expect(round(sample(station: .major, first: .minor))?.sign == .major)
        // The other line's trouble is not this circle's, unless the circle shows both lines.
        #expect(round(sample(second: .major))?.sign == DelayLevel.none)
        let two = RoundLook(content: .twoLines, showsFrom: false)
        #expect(round(sample(second: .major), two)?.sign == .major)
        // The name is never marked, and the sign is said in words.
        #expect(round(sample(first: .minor))?.label == "33rd")
        #expect(
            round(
                sample(first: .minor)
            )?.spokenText == "From JSQ, 33rd, 4 min, small issue or short delay"
        )
    }

    @Test(arguments: RoundPreset.builtIn.map(\.id))
    func aSuspendedLineInTheCircleIsItsNameOverTheWord(id: String) throws {
        let look = try #require(RoundPreset.builtIn.first { $0.id == id }).look
        let face = try #require(round(sample(status: .suspended), look))
        #expect(face.parts == ["33rd", "Suspended"], "\(id)")
        #expect(face.sign == .major && face.isSuspended && face.pairs.isEmpty)
        #expect(face.spokenText == "33rd, suspended")
    }

    @Test func twoLinesShortensTheWordForTheOtherLine() throws {
        var board = sample()
        board.rows[1].status = .suspended
        let face = try #require(round(board, RoundLook(content: .twoLines, showsFrom: false)))
        #expect(face.parts == ["33rd 4m", "WTC Susp."] && face.sign == .major)
    }

    @Test func theLineAboveTheClockLeadsWithTheSign() {
        #expect(inline(sample())?.symbol == nil)
        #expect(inline(sample(first: .minor))?.symbol == WarningSign.small)
        #expect(inline(sample(first: .major))?.symbol == WarningSign.big)
        #expect(inline(sample(station: .minor))?.symbol == WarningSign.small)
        #expect(inline(sample(station: .minor, first: .major))?.symbol == WarningSign.big)
        #expect(inline(sample(second: .major))?.symbol == nil)
        // No word is added, and the name carries no mark.
        #expect(
            inline(
                sample(first: .major)
            )?.candidates == ["JSQ → 33rd 9:20, 9:30", "JSQ → 33rd 9:20"]
        )
        // Two lines in the row: one sign for both.
        var two = InlineLook(
            showsFrom: false,
            showsMinutes: true,
            maxTrains: 1,
            unitStyle: .short,
            lines: 2
        )
        // Two lines in the row: the second line's sign stands in front of it (2026-12-10).
        #expect(
            inline(sample(second: .minor), two)?.symbol == nil && inline(sample(second: .minor), two)?.middleSymbol == WarningSign.small
        )
        // "Show a warning sign" off: never a sign.
        two.showsIssueMark = false
        #expect(inline(sample(station: .major, first: .major, second: .major), two)?.symbol == nil)
        #expect(
            inline(sample(station: .major, first: .major, second: .major), two)?.middleSymbol == nil
        )
    }

    @Test func aSuspendedLineAboveTheClock() {
        let face = inline(sample(status: .suspended))
        #expect(face?.candidates == ["JSQ → 33rd Suspended"] && face?.symbol == WarningSign.big)
        #expect(face?.spokenText == "JSQ to 33rd Suspended, big issue or long delay")
        #expect(
            inline(
                sample(status: .suspended),
                InlineLook(showsFrom: false)
            )?.candidates == ["33rd Suspended"]
        )
    }
}

@Suite("No tilde is written anywhere")
struct NoTildeTests {
    /// The sample with everything that used to earn a "~": live times missing, and the
    /// first line with no live trains.
    private func doubtful(_ style: WidgetStyle) -> Board {
        var board = SampleBoard.board(style: style)
        board.isEstimate = true
        board.rows[0].status = .noLive
        board.rows[0].delay = .minor
        return board
    }

    @Test func noRectanglePresetWritesOne() {
        for preset in WidgetPreset.builtIn {
            let board = doubtful(preset.look.style)
            for count in 1...Board.mostPerLine {
                #expect(
                    board.lines(perLine: count).allSatisfy { !$0.text.contains("~") },
                    "\(preset.id)"
                )
            }
            #expect(
                board.signs(for: board.lines, showsStation: true).first == .minor,
                "\(preset.id): the outline sign says it instead"
            )
        }
        #expect(
            !BoardHeader.updated(nil).contains("~") && !BoardHeader.updated(
                SampleBoard.now
            ).contains("~")
        )
    }

    @Test func noRoundPresetWritesOne() throws {
        for preset in RoundPreset.builtIn {
            for minutes in [true, false] {
                var look = preset.look
                look.showsMinutes = minutes
                let face = try #require(
                    RoundFace.make(
                        board: doubtful(look.boardStyle),
                        look: look,
                        line: nil,
                        now: SampleBoard.now
                    )
                )
                #expect(!(face.parts + [face.spokenText]).joined().contains("~"), "\(preset.id)")
                #expect(face.sign == .minor)
            }
        }
    }

    @Test func noInlinePresetWritesOne() throws {
        for preset in InlinePreset.builtIn {
            for minutes in [true, false] {
                var look = preset.look
                look.showsMinutes = minutes
                let face = try #require(
                    InlineFace.make(
                        board: doubtful(look.boardStyle),
                        look: look,
                        line: nil,
                        now: SampleBoard.now
                    )
                )
                #expect(
                    face.candidates.allSatisfy { !$0.contains(
                        "~"
                    ) } && !face.spokenText.contains("~"),
                    "\(preset.id)"
                )
                #expect(face.symbol == WarningSign.small)
            }
        }
    }

    @Test func theLegendHasNoneAndNoOldMarks() {
        for shape in WidgetShape.allCases {
            for item in WidgetWords.legend(shape) {
                let text = ([item.title, item.subtitle] + WidgetWords.legendTips(item.id, shape: shape)).joined(separator: " ")
                #expect(
                    !text.contains("~") && !text.contains("33rd?") && !text.contains("33rd!"),
                    "\(shape) \(item.id)"
                )
            }
        }
    }
}

@Suite("Number of trains to show")
struct TrainCountTests {
    @Test(arguments: 1...8)
    func aLineNamesUpToThatMany(count: Int) {
        var style = WidgetStyle()
        style.maxTimes = count
        let board = SampleBoard.board(style: style)
        // The widget tries the most first and draws the first that fits.
        #expect(board.counts(cap: style.maxTimes) == Array((1...count).reversed()))
        let fullest = board.lines(perLine: count)
        #expect(fullest.count == 2 && fullest.allSatisfy { $0.times.count == count })
    }

    @Test func eightTheMostMeansAsManyAsFit() {
        #expect(Board.mostPerLine == 8 && WidgetStyle().maxTimes == 8)
        #expect(WidgetStyle().trainSummary == "All that fit" && WidgetStyle().fillCap == nil)
        // A look saved before the stepper existed has no number: as many as fit.
        #expect((try? JSONDecoder().decode(WidgetStyle.self, from: Data("{}".utf8)))?.maxTimes == 8)
    }

    @Test func theCircleHoldsOneOrTwoAndTheLineOneToFour() {
        #expect(RoundLook.mostTrains == 2 && InlineLook.mostTrains == 4)
        var round = RoundLook()
        #expect(round.trainCount == 1)
        round.trains = 2
        #expect(round.trainCount == 2)
        round.maxTrains = 9
        #expect(round.trainCount == 2)
        // Two lines hold one train each and the arrival follows one train: the 2 is kept.
        for look in [RoundLook(
            content: .twoLines,
            showsFrom: false,
            maxTrains: 2
        ), RoundLook(content: .arrival, maxTrains: 2)] {
            #expect(look.trains == 2 && look.trainCount == 1 && look.trainsLimit != nil)
        }
        for asked in 1...6 {
            let look = InlineLook(showsFrom: false, maxTrains: asked)
            let face = InlineFace.make(
                board: SampleBoard.board(style: look.boardStyle),
                look: look,
                line: nil,
                now: SampleBoard.now
            )
            #expect(face?.candidates.count == min(asked, 4))
        }
    }
}

@Suite("Number of lines to show")
struct LineCountTests {
    @Test func oneTwoOrThreeOnTheRectangle() {
        var style = WidgetStyle()
        #expect(style.lines == 2 && style.lineCount == 2 && style.mostLinesNow == 2)
        style.lines = 1
        #expect(style.lineCount == 1)
        #expect(SampleBoard.board(style: style).rows.map(\.label) == ["33rd"])
        style.lines = 2
        #expect(SampleBoard.board(style: style).rows.map(\.label) == ["33rd", "WTC"])
        style.lines = 3
        #expect(style.lineCount == 2, "Three need the room of the station row")
        style.showsHeader = false
        #expect(style.lineCount == 3 && style.mostLinesNow == 3)
        #expect(SampleBoard.board(style: style).rows.map(\.label) == ["33rd", "WTC", "NWK"])
    }

    @Test func threeIsDrawnOnlyWithTheStationHiddenAndBelowExtraLarge() {
        for density in WidgetDensity.allCases {
            for showsHeader in [true, false] {
                let style = WidgetStyle(density: density, showsHeader: showsHeader, lines: 3)
                let offered = !showsHeader && density != .large
                #expect(
                    style.hasRoomForThree == offered && style.mostLinesNow == (offered ? 3 : 2) && style.lineCount == (offered ? 3 : 2)
                )
            }
        }
    }

    @Test func aThreeIsRememberedWhileTheStationIsShown() {
        var style = WidgetStyle(showsHeader: false, lines: 3)
        #expect(style.lineCount == 3)
        style.showsHeader = true
        #expect(style.lineCount == 2 && style.lines == 3, "Shows 2, keeps the 3")
        #expect(SettingNotes.lines(style) == "Showing 2: the station takes a row.")
        #expect(style.lineSummary == "2 lines")
        style.showsHeader = false
        #expect(style.lineCount == 3, "Hiding the station brings it back")
        #expect(style.linesLimit == nil && !SettingNotes.lines(style).hasPrefix("Showing"))
        // The same through Extra large and back.
        style.density = .large
        #expect(style.lineCount == 2 && style.lines == 3)
        style.density = .regular
        #expect(style.lineCount == 3)
        // And through a save.
        style.showsHeader = true
        let saved = try? JSONDecoder().decode(WidgetStyle.self, from: JSONEncoder().encode(style))
        #expect(saved?.lines == 3 && saved?.lineCount == 2)
    }

    @Test func aRealPlanDrawsTheLinesAskedFor() {
        let now = Fixture.date("2026-11-24 07:01")
        func rows(_ style: WidgetStyle) -> [String] {
            let targets = BoardRules.widgetTargets(
                from: .journalSquare,
                hidden: [],
                schedule: Fixture.schedule,
                count: style.lineCount
            )
            var plan = BoardPlan(
                station: .journalSquare,
                targets: targets,
                schedule: Fixture.schedule,
                now: now
            )
            plan.style = style
            return plan.board(at: now).rows.map(\.label)
        }
        #expect(rows(WidgetStyle(lines: 1)) == ["33rd"])
        #expect(rows(WidgetStyle(lines: 2)) == ["33rd", "WTC"])
        #expect(rows(WidgetStyle(showsHeader: false, lines: 3)) == ["33rd", "WTC", "NWK"])
        #expect(rows(WidgetStyle(lines: 3)) == ["33rd", "WTC"])
    }

    @Test func theLineAboveTheClockShowsOneOrTwoAndFallsBack() throws {
        var look = InlineLook(
            showsFrom: false,
            showsMinutes: true,
            maxTrains: 2,
            unitStyle: .short
        )
        #expect(look.lines == 1 && !look.showsTwoLines)
        let board = SampleBoard.board(style: look.boardStyle)
        let one = try #require(
            InlineFace.make(
                board: board,
                look: look,
                line: nil,
                now: SampleBoard.now
            )
        )
        #expect(one.leading == 0 && one.candidates == ["33rd in 4m, 14", "33rd in 4m"])
        look.lines = 2
        let two = try #require(
            InlineFace.make(
                board: board,
                look: look,
                line: nil,
                now: SampleBoard.now
            )
        )
        // Both lines first; then the one line with as many trains as set, for when both do not fit.
        // Both lines with two trains each, then one each, then the one line (2026-12-10).
        #expect(
            two.leading == 2 && two.candidates == ["33rd 4m, 14 · WTC 7m, 17", "33rd 4m · WTC 7m", "33rd in 4m, 14", "33rd in 4m"]
        )
        // In a room too narrow for the first, the widget draws the next that fits.
        let widths = two.candidates.map { InlineRoom.width(of: $0) }
        #expect(widths[0] > widths[2])
        #expect(
            InlineRoom.fittedTrains(widths: Array(widths.dropFirst()), room: widths[0] - 1) != nil
        )
        // A station with one line has nothing to pair.
        let lone = Board(
            station: .newark,
            rows: [BoardRow(
                label: "WTC",
                target: .worldTradeCenter,
                times: [SampleBoard.now.addingTimeInterval(240)]
            )]
        )
        #expect(
            InlineFace.make(
                board: lone,
                look: look,
                line: nil,
                now: SampleBoard.now
            )?.leading == 0
        )
        // More than two is two.
        let many = try JSONDecoder().decode(InlineLook.self, from: Data(#"{"lines":5}"#.utf8))
        #expect(InlineLook.mostLines == 2 && many.lines == 2)
    }

    @Test func theCircleCountsItsLinesAndTwoLinesIsThePresetThatStartsOnTwo() {
        #expect(RoundLook.mostLines == 2 && RoundLook().lines == 1)
        #expect(RoundPreset.builtIn.filter { $0.look.lines == 2 }.map(\.id) == ["twolines"])
    }
}

@Suite("Fill the room with more trains")
struct FillTheRoomTests {
    private func lines(_ style: WidgetStyle, perLine: Int = 3) -> [String] {
        SampleBoard.board(style: style).lines(perLine: perLine).map(\.text)
    }

    @Test func itIsOnByDefaultAndOnlyMattersWithOneLine() {
        #expect(WidgetStyle().fillsRoom && !WidgetStyle().fillsOneLine)
        #expect(WidgetStyle(lines: 1).fillsOneLine)
        #expect(!WidgetStyle(lines: 1, fillsRoom: false).fillsOneLine)
        // Two lines are two lines whatever it is set to.
        #expect(
            lines(WidgetStyle(lines: 2, fillsRoom: true)) == lines(
                WidgetStyle(lines: 2, fillsRoom: false)
            )
        )
    }

    @Test func onTheLineCarriesOnWithoutRepeatingItsName() {
        let style = WidgetStyle(lines: 1)
        #expect(lines(style) == ["33rd 9:20, 9:30, 9:40", "9:50, 10:00, 10:10"])
        let board = SampleBoard.board(style: style)
        #expect(
            board.rows.count == 1 && !board.singleLine && board.fillRows == 2 && board.fillCap == nil
        )
        #expect(board.lines(perLine: 3)[1].nameLength == 0)
    }

    @Test func aThirdRowTooWhenTheStationIsHidden() {
        let style = WidgetStyle(showsHeader: false, lines: 1)
        #expect(
            lines(style) == ["33rd 9:20, 9:30, 9:40", "9:50, 10:00, 10:10", "10:20, 10:30, 10:40"]
        )
        // Not at Extra large, where three rows do not fit.
        #expect(lines(WidgetStyle(density: .large, showsHeader: false, lines: 1)).count == 2)
        #expect(
            WidgetStyle(
                showsHeader: false,
                lines: 1
            ).fillRows == 3 && WidgetStyle(lines: 1).fillRows == 2
        )
    }

    @Test(arguments: 1...7)
    func upToTheNumberOfTrainsToShowOverAllItsRows(cap: Int) {
        let style = WidgetStyle(maxTimes: cap, showsHeader: false, lines: 1)
        let board = SampleBoard.board(style: style)
        #expect(board.fillCap == cap)
        for perLine in 1...Board.mostPerLine {
            let drawn = board.lines(perLine: perLine)
            #expect(
                drawn.map(\.times.count).reduce(0, +) == min(cap, perLine * 3),
                "\(cap) asked, \(perLine) a row"
            )
            #expect(
                drawn.count == min(
                    3,
                    Int((Double(min(cap, perLine * 3)) / Double(perLine)).rounded(.up))
                )
            )
        }
        // Each row may hold as many as fit: the number is for the line as a whole.
        #expect(board.counts(cap: cap) == Array((1...Board.mostPerLine).reversed()))
    }

    @Test func atEightItIsAsManyAsFitOnEveryRow() {
        let board = SampleBoard.board(style: WidgetStyle(maxTimes: 8, showsHeader: false, lines: 1))
        #expect(board.fillCap == nil)
        #expect(board.lines(perLine: 5).map(\.times.count) == [5, 5, 5])
    }

    @Test func offTheLineStaysOnOneRowAndKeepsTheCap() {
        let style = WidgetStyle(maxTimes: 3, lines: 1, fillsRoom: false)
        let board = SampleBoard.board(style: style)
        #expect(board.singleLine && lines(style, perLine: 3) == ["33rd 9:20, 9:30, 9:40"])
        #expect(board.counts(cap: style.maxTimes) == [3, 2, 1])
    }

    @Test func aRealPlanFillsTheSameWay() {
        let now = Fixture.date("2026-11-24 07:01")
        var plan = BoardPlan(station: .journalSquare, schedule: Fixture.schedule, now: now)
        plan.style = WidgetStyle(maxTimes: 5, showsHeader: false, lines: 1)
        let filled = plan.board(at: now)
        #expect(
            filled.rows.map(\.label) == ["33rd"] && !filled.singleLine && filled.fillRows == 3 && filled.fillCap == 5
        )
        #expect(filled.lines(perLine: 2).map(\.times.count) == [2, 2, 1])
        #expect(filled.lines(perLine: 2).map(\.label) == ["33rd", "", ""])
        plan.style = WidgetStyle(maxTimes: 5, lines: 1, fillsRoom: false)
        let single = plan.board(at: now)
        #expect(single.singleLine && single.lines(perLine: 2).count == 1)
    }

    @Test func aStationWithOneLineStillFillsBothRowsWhateverTheNumber() {
        // World Trade Center has one line. With two lines asked for it runs on over both
        // rows with as many as fit, as it always has.
        let now = Fixture.date("2026-11-24 07:01")
        var plan = BoardPlan(station: .worldTradeCenter, schedule: Fixture.schedule, now: now)
        plan.style = WidgetStyle(maxTimes: 2)
        let board = plan.board(at: now)
        #expect(board.rows.count == 1 && board.fillCap == nil && board.fillRows == 2)
        #expect(board.lines(perLine: 4).map(\.times.count) == [4, 4])
    }
}

@Suite("Looks saved by older builds")
struct LookMigrationTests {
    private func style(_ json: String) throws -> WidgetStyle {
        try JSONDecoder().decode(WidgetStyle.self, from: Data(json.utf8))
    }

    @Test func showOnlyMyFirstLineBecomesOneLineOnOneRow() throws {
        let old = try style(#"{"density":"large","onlyFirstLine":true,"maxTimes":3}"#)
        #expect(old.lines == 1 && !old.fillsRoom && old.lineCount == 1 && old.maxTimes == 3)
        // Drawn as it was: one row, the cap kept.
        #expect(SampleBoard.board(style: old).singleLine)
    }

    @Test func aThirdLineOfTrainsBecomesThree() throws {
        let old = try style(#"{"showsHeader":false,"thirdLine":true}"#)
        #expect(old.lines == 3 && old.lineCount == 3 && old.fillsRoom)
        // Saved with the station shown, the 3 waits as the tick did.
        let waiting = try style(#"{"thirdLine":true}"#)
        #expect(waiting.lines == 3 && waiting.lineCount == 2)
        // Both ticks: one line won then, and does now.
        #expect(try style(#"{"onlyFirstLine":true,"thirdLine":true}"#).lines == 1)
    }

    @Test func neitherTickIsTwoLinesAndANewNumberWins() throws {
        #expect(try style(#"{"onlyFirstLine":false,"thirdLine":false}"#).lines == 2)
        #expect(try style("{}") == WidgetStyle())
        #expect(try style(#"{"lines":2,"onlyFirstLine":true,"thirdLine":true}"#).lines == 2)
        // A number out of range is brought into it; a damaged tick is read as off.
        #expect(try style(#"{"lines":9}"#).lines == 3)
        #expect(try style(#"{"lines":0}"#).lines == 1)
        #expect(try style(#"{"onlyFirstLine":"yes"}"#).lines == 2)
    }

    @Test func noNumberOfTrainsIsAsManyAsFit() throws {
        #expect(try style(#"{"density":"regular"}"#).maxTimes == Board.mostPerLine)
        #expect(try style(#"{"maxTimes":null}"#).maxTimes == Board.mostPerLine)
        #expect(try style(#"{"maxTimes":4}"#).maxTimes == 4)
    }

    @Test func theOlderTicksAreNotWrittenAgain() throws {
        let data = try JSONEncoder().encode(WidgetStyle(showsHeader: false, lines: 3))
        let keys = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any]).keys
        #expect(
            keys.contains("lines") && keys.contains("fillsRoom") && !keys.contains("thirdLine") && !keys.contains("onlyFirstLine")
        )
        let inline = try #require(
            JSONSerialization.jsonObject(
                with: JSONEncoder().encode(InlineLook(lines: 2))
            ) as? [String: Any]
        ).keys
        #expect(inline.contains("lines") && !inline.contains("bothLines"))
    }

    @Test func showTwoLinesBecomesTwo() throws {
        func look(_ json: String) throws -> InlineLook { try JSONDecoder().decode(
            InlineLook.self,
            from: Data(json.utf8)
        ) }
        #expect(try look(#"{"bothLines":true,"showsMinutes":true}"#).lines == 2)
        #expect(try look(#"{"bothLines":false}"#).lines == 1)
        #expect(try look("{}") == InlineLook())
        #expect(try look(#"{"lines":1,"bothLines":true}"#).lines == 1)
        // "Show the issue mark" is "Show a warning sign" under the same stored name.
        #expect(try look(#"{"showsIssueMark":false}"#).showsIssueMark == false)
    }

    @Test func theRemovedRoundFacesReadAsMinutes() throws {
        for removed in ["badge", "thereBy", "ring", "waitAndTime"] {
            let look = try JSONDecoder().decode(
                RoundLook.self,
                from: Data(#"{"content":"\#(removed)","font":"serif","showsFrom":false}"#.utf8)
            )
            #expect(look == RoundLook(font: .serif, showsFrom: false), "\(removed)")
            // And it draws.
            #expect(
                RoundFace.make(
                    board: SampleBoard.board(style: look.boardStyle),
                    look: look,
                    line: nil,
                    now: SampleBoard.now
                )?.parts == ["33rd", "4", "min"]
            )
        }
    }

    @Test func aSelectionOfARemovedRoundPresetFallsBackToTheFirst() {
        let rounds = RoundPreset.builtIn.map { (id: $0.id, look: $0.look) }
        for removed in ["badge", "thereby"] {
            let edited = RoundLook(content: .minutes, font: .serif, showsFrom: false)
            let book = PresetBook.resolve(
                saved: edited,
                storedID: removed,
                storedEdits: [removed: edited, "clock": RoundLook(
                    content: .clock,
                    font: .serif,
                    showsMinutes: false
                )],
                custom: nil,
                builtIn: rounds,
                fallback: "default"
            )
            #expect(book.selected == "default", "\(removed)")
            #expect(
                book.edits.keys.sorted() == ["clock"],
                "Edits to a preset that is gone go with it; the others stay"
            )
        }
    }
}

extension StoredState {
/// The same migrations through what a phone really has stored: the App Group's keys for
/// the Rectangle and the Round, and the app's own for the preset in hand.
@MainActor @Suite struct StoredLookMigrationTests {
    @Test func theRectanglesOlderTicksAreReadOnceAndThenLeft() {
        StoredState.fresh {
            let defaults = SharedStore.defaults
            defaults.set(true, forKey: "widgetOnlyFirstLine")
            #expect(SharedStore.widgetStyle.lines == 1 && !SharedStore.widgetStyle.fillsRoom)
            defaults.removeObject(forKey: "widgetOnlyFirstLine")
            defaults.set(true, forKey: "widgetThirdLine")
            defaults.set(false, forKey: "widgetShowsHeader")
            #expect(
                SharedStore.widgetStyle.lines == 3 && SharedStore.widgetStyle.lineCount == 3 && SharedStore.widgetStyle.fillsRoom
            )
            // Saving writes the new keys and drops the old, so they are not read twice.
            var style = SharedStore.widgetStyle
            style.lines = 2
            SharedStore.widgetStyle = style
            #expect(
                defaults.object(forKey: "widgetThirdLine") == nil && defaults.object(
                    forKey: "widgetOnlyFirstLine"
                ) == nil
            )
            #expect(
                SharedStore.widgetStyle.lines == 2 && defaults.integer(forKey: "widgetLines") == 2
            )
            // With nothing stored at all: two lines, filling, as many trains as fit.
            SharedStore.restoreDefaults()
            #expect(
                SharedStore.widgetStyle == WidgetStyle() && SharedStore.widgetStyle.maxTimes == Board.mostPerLine
            )
        }
    }

    @Test func aStoredRemovedRoundFaceReadsAsMinutes() {
        StoredState.fresh {
            for removed in ["badge", "thereBy"] {
                SharedStore.defaults.set(removed, forKey: "roundContent")
                SharedStore.defaults.set(false, forKey: "roundShowsFrom")
                #expect(SharedStore.roundLook == RoundLook(showsFrom: false), "\(removed)")
            }
        }
    }

    @Test func aPhoneLeftOnBadgeOpensOnDefault() {
        StoredState.fresh {
            UserDefaults.standard.set("badge", forKey: "roundPresetID")
            SharedStore.defaults.set("badge", forKey: "roundContent")
            SharedStore.defaults.set(false, forKey: "roundShowsFrom")
            let model = AppModel()
            #expect(model.roundPresetID == "default" && model.roundLook == RoundLook())
            #expect(
                SharedStore.roundLook == RoundLook(),
                "The lock screen is sent the preset the app now shows"
            )
            #expect(!model.hasUnsavedLook)
        }
    }

    @Test func anInlineLookStoredWithTheOldTickKeepsItsTwoLines() {
        StoredState.fresh {
            SharedStore.defaults.set(
                Data(
                    #"{"showsFrom":false,"showsMinutes":true,"maxTrains":1,"unitStyle":"short","bothLines":true}"#.utf8
                ),
                forKey: "inlineLook"
            )
            #expect(
                SharedStore.inlineLook == InlinePreset.builtIn.first { $0.id == "bothlines" }?.look
            )
            let model = AppModel()
            #expect(
                model.inlinePresetID == "bothlines" && !model.isEdited(
                    preset: "bothlines",
                    shape: .inline
                )
            )
        }
    }

    @Test func aPhoneOnMyLineAndThreeLinesFromTheLastBuildIsStillOnThem() {
        StoredState.fresh {
            // My line as the last build stored it.
            let defaults = SharedStore.defaults
            defaults.set("rounded", forKey: "fontStyle")
            defaults.set("large", forKey: "widgetDensity")
            defaults.set("short", forKey: "widgetTimeFormat")
            defaults.set(3, forKey: "widgetMaxTimes")
            defaults.set(true, forKey: "widgetOnlyFirstLine")
            UserDefaults.standard.set("myline", forKey: "widgetPresetID")
            let model = AppModel()
            #expect(
                model.presetID == "myline" && !model.isEdited(preset: "myline", shape: .rectangle),
                "It reads as the preset as built, not as edited"
            )
        }
    }
}
}

@Suite("Major holidays run the weekend schedule")
struct HolidayRuleTests {
    @Test func theMajorHolidaysAreTheseEleven() {
        #expect(
            Holiday.allCases.filter(\.isMajor).map(\.name) == [
                "New Year's Day", "Martin Luther King Jr. Day", "Presidents' Day", "Memorial Day", "Juneteenth", "Independence Day", "Labor Day",
                "Columbus Day", "Veterans Day", "Thanksgiving", "Christmas",
            ]
        )
        #expect(
            Holiday.allCases.filter { !$0.isMajor }.map(\.name) == ["Day after Thanksgiving", "Christmas Eve", "New Year's Eve"]
        )
    }

    @Test func columbusDayAndVeteransDayFallWhereTheyShould() {
        // The second Monday of October, and November 11.
        #expect(
            Holiday.columbusDay.ymd(in: 2026) == 20_261_012 && Holiday.columbusDay.ymd(in: 2027) == 20_271_011
        )
        #expect(Holiday.veteransDay.ymd(in: 2026) == 20_261_111)
        #expect(
            Holiday.on(
                ymd: 20_261_012
            ) == .columbusDay && Holiday.on(ymd: 20_261_111) == .veteransDay
        )
    }

    /// Every major holiday of 2026 and 2027 that falls on a weekday, with nothing learned.
    @Test(arguments: Holiday.allCases.filter(\.isMajor))
    func withNothingLearnedItIsTheSundayScheduleAndNotFlagged(holiday: Holiday) throws {
        for year in [2026, 2027] {
            let ymd = holiday.ymd(in: year)
            let resolution = DayTypeLog().resolution(forYMD: ymd)
            guard DayType.normal(forYMD: ymd) == .weekday else {
                // Already a Saturday or Sunday: it runs that day's schedule and nothing is said.
                #expect(resolution == nil, "\(holiday.name) \(year)")
                continue
            }
            let found = try #require(resolution, "\(holiday.name) \(year)")
            #expect(found.type == .sunday && found.holiday == holiday && !found.isUnsure)
            if case .assumedWeekend = found.source {} else { Issue.record(
                "\(holiday.name) \(year): expected the weekend assumption"
            ) }
            #expect(
                found.note == "\(holiday.name): showing the Sunday schedule, as on most major holidays"
            )
            let noon = try #require(PathTime.date(fromYMD: ymd)).addingTimeInterval(12 * 60 * 60)
            #expect(DayTypeLog().overrides(around: noon)[ymd] == DayType.sunday.rawValue)
        }
    }

    @Test func theSundayScheduleIsTheOneUsedNotSaturdays() {
        #expect(DayResolution.holidaySchedule == .sunday)
    }

    @Test func otherUnknownDaysKeepTheCalendarAndAreFlagged() throws {
        for (ymd, name) in [(20_261_127, "Day after Thanksgiving"), (20_261_224, "Christmas Eve"), (20_261_231, "New Year's Eve")] {
            let found = try #require(DayTypeLog().resolution(forYMD: ymd))
            #expect(found.type == .weekday && found.isUnsure && found.holiday?.name == name)
            if case .unknownHoliday = found.source {} else { Issue.record(
                "\(name): expected an unknown holiday"
            ) }
        }
        // An ordinary day has nothing to resolve.
        #expect(DayTypeLog().resolution(forYMD: 20_261_124) == nil)
    }

    @Test func whatWasLearnedBeatsTheAssumption() throws {
        // Live trains seen on the day itself.
        var log = DayTypeLog()
        log.days["20261126"] = DayObservation(
            ymd: 20_261_126,
            samples: 100,
            errorSum: [500, 80, 400]
        )
        let seen = try #require(log.resolution(forYMD: 20_261_126))
        #expect(seen.type == .saturday && !seen.isUnsure)
        // Live trains that match the ordinary weekday schedule: the calendar stands.
        log.days["20261126"] = DayObservation(
            ymd: 20_261_126,
            samples: 100,
            errorSum: [80, 500, 400]
        )
        #expect(log.resolution(forYMD: 20_261_126) == nil)
        // Last year's answer for the same holiday is used before the assumption, and flagged as a guess.
        let carried = try #require(
            DayTypeLog(
                days: ["20251127": DayObservation(
                    ymd: 20_251_127,
                    samples: 200,
                    errorSum: [900, 150, 700]
                )]
            ).resolution(forYMD: 20_261_126)
        )
        #expect(carried.type == .saturday && carried.isUnsure)
    }

    @Test func theScheduleReallyChangesOnTheDay() {
        // Thanksgiving 2026, a Thursday: the trains listed are Sunday's.
        var schedule = Fixture.schedule
        let noon = Fixture.date("2026-11-26 12:00")
        let weekday = schedule.departures(
            from: .journalSquare,
            to: .thirtyThirdStreet,
            after: noon,
            limit: 6
        ).map(\.time)
        schedule.dayOverrides = DayTypeLog().overrides(around: noon)
        let holiday = schedule.departures(
            from: .journalSquare,
            to: .thirtyThirdStreet,
            after: noon,
            limit: 6
        ).map(\.time)
        let sunday = Fixture.schedule.departures(
            from: .journalSquare,
            to: .thirtyThirdStreet,
            after: Fixture.date("2026-11-29 12:00"),
            limit: 6
        )
        .map { $0.time.addingTimeInterval(-3 * 24 * 60 * 60) }
        #expect(holiday == sunday && holiday != weekday)
    }
}

extension StoredState {
@MainActor @Suite struct HolidayWidgetTests {
    @Test(
        arguments: ["2026-11-26 09:00", "2026-12-25 09:00", "2026-10-12 09:00", "2026-11-11 09:00", "2026-01-19 09:00"]
    )
    func aMajorHolidayPutsNoSignOnTheWidgets(day: String) async throws {
        try await StoredState.keepingFiles {
            await StoredState.freshAsync {
                SharedStore.remove("daytypes.json")
                SharedStore.remove("issues.json")
                SharedStore.remove(IssueLog.activeFileName)
                let now = Fixture.date(day)
                let plan = WidgetPlanner.plan(
                    now: now,
                    style: WidgetStyle(),
                    station: .journalSquare,
                    schedule: Fixture.schedule,
                    arrivals: [],
                    alerts: nil
                )
                let board = plan.board(at: now)
                #expect(
                    !plan.dayIsUnsure && board.stationSign == .none && !board.hasAlert,
                    "\(day)"
                )
                #expect(
                    RoundFace.make(
                        board: board,
                        look: RoundLook(),
                        line: nil,
                        now: now
                    )?.sign == DelayLevel.none
                )
                #expect(
                    InlineFace.make(
                        board: board,
                        look: InlineLook(),
                        line: nil,
                        now: now
                    )?.symbol == nil
                )
            }
        }
    }

    @Test func anotherUnknownDayStillShowsTheOutlineSign() async throws {
        try await StoredState.keepingFiles {
            await StoredState.freshAsync {
                SharedStore.remove("daytypes.json")
                SharedStore.remove("issues.json")
                SharedStore.remove(IssueLog.activeFileName)
                let eve = Fixture.date("2026-12-31 09:00")
                let plan = WidgetPlanner.plan(
                    now: eve,
                    style: WidgetStyle(),
                    station: .journalSquare,
                    schedule: Fixture.schedule,
                    arrivals: [],
                    alerts: nil
                )
                let board = plan.board(at: eve)
                #expect(plan.dayIsUnsure && board.stationSign == .minor)
                #expect(
                    InlineFace.make(
                        board: board,
                        look: InlineLook(),
                        line: nil,
                        now: eve
                    )?.symbol == WarningSign.small
                )
            }
        }
    }
}
}

@MainActor @Suite("The Rectangle's top row")
struct TopRowTests {
    @Test func fromAtTheLeftWithNoColon() {
        #expect(BoardHeader.from(.journalSquare) == "From J Sq")
        for station in Station.allCases {
            #expect(
                BoardHeader.from(station) == "From \(station.shortName)" && !BoardHeader.from(station).contains(":")
            )
        }
    }

    @Test func theTimeAtTheRightOrScheduleWithoutLiveTimes() {
        #expect(BoardHeader.updated(SampleBoard.now) == "9:16 AM")
        #expect(BoardHeader.updated(nil) == "Schedule" && BoardHeader.scheduleOnly == "Schedule")
        #expect(BoardHeader.refreshSymbol == "arrow.clockwise")
    }

    private func size(
        _ board: Board,
        fetchedAt: Date?,
        style: WidgetStyle = WidgetStyle(),
        width: CGFloat = 160
    ) -> CGSize {
        let view = BoardWidgetView(
            board: board,
            fetchedAt: fetchedAt,
            fontStyle: .standard,
            style: style
        ) {
            $0
        } tapArea: { _ in
            EmptyView()
        }
        .frame(width: width)
        return UIHostingController(rootView: view).sizeThatFits(
            in: CGSize(width: width, height: 1000)
        )
    }

    /// The row is drawn with a sign, with "Schedule", and with signs on every line, and
    /// none of it makes the widget taller than its 72 points or changes its height.
    @Test func signsAndTheWordScheduleTakeNoExtraHeight() {
        let plain = SampleBoard.board(style: WidgetStyle())
        var marked = plain
        marked.stationSign = .major
        marked.rows[0].delay = .minor
        marked.rows[1].delay = .major
        let usual = size(plain, fetchedAt: SampleBoard.now).height
        #expect(usual <= 72.5)
        #expect(size(marked, fetchedAt: SampleBoard.now).height <= 72.5)
        #expect(size(marked, fetchedAt: nil).height <= 72.5)
        // With the station hidden and three lines, each with a sign.
        let three = WidgetStyle(showsHeader: false, lines: 3)
        var all = SampleBoard.board(style: three)
        for index in all.rows.indices { all.rows[index].delay = .major }
        #expect(size(all, fetchedAt: nil, style: three).height <= 72.5)
    }

    @Test func thePreviewsDescribeTheRowAsItsTwoTexts() {
        let lines = PresetTableTests.reads(WidgetLook())
        #expect(lines.first == "From J Sq | 9:16 AM")
    }
}

@Suite("Each legend entry explains itself")
struct LegendEntryTests {
    @Test func theSignHasAnEntryForEachWeightOnEveryShape() {
        for shape in WidgetShape.allCases {
            let items = WidgetWords.legend(shape)
            let small = items.first { $0.id == "legend-small" }
            let big = items.first { $0.id == "legend-big" }
            #expect(
                small?.symbol == WarningSign.small && small?.subtitle == "Small issue or short delay",
                "\(shape)"
            )
            #expect(
                big?.symbol == WarningSign.big && big?.subtitle == "Big issue or long delay",
                "\(shape)"
            )
        }
        #expect(
            WidgetWords.legend(.rectangle).map(\.id) == ["legend-refresh", "legend-small", "legend-big", "legend-arrival"]
        )
        #expect(
            WidgetWords.legend(.round).map(\.id) == ["legend-now", "legend-small", "legend-big", "legend-from"]
        )
        #expect(
            WidgetWords.legend(.inline).map(\.id) == ["legend-from", "legend-arrival", "legend-small", "legend-big", "legend-fit"]
        )
    }

    @Test func everyEntryHasOneOrTwoSentencesOfItsOwn() {
        for shape in WidgetShape.allCases {
            for item in WidgetWords.legend(shape) {
                let tips = WidgetWords.legendTips(item.id, shape: shape)
                #expect((1...2).contains(tips.count), "\(shape) \(item.id)")
                #expect(
                    tips.allSatisfy { $0.count > 20 && $0.hasSuffix(".") },
                    "\(shape) \(item.id)"
                )
                #expect(
                    !tips.contains(item.subtitle),
                    "The explanation says more than the entry does"
                )
            }
        }
        #expect(WidgetWords.legendTips("legend-nothing", shape: .rectangle).isEmpty)
    }

    @Test func theSignsExplanationsNameTheMinutesAndTheWords() {
        let small = WidgetWords.legendTips("legend-small", shape: .rectangle).joined(separator: " ")
        let big = WidgetWords.legendTips("legend-big", shape: .rectangle).joined(separator: " ")
        #expect(
            small.contains(
                "10 to 29 minutes"
            ) && big.contains("30 minutes") && big.contains("suspended")
        )
        #expect(
            small.contains("left of From") && WidgetWords.legendTips("legend-small", shape: .round).joined().contains("It leads the small top row of the circle, or sits alone at the top when there is no top row."),
            "Round: the sign leads the top row since 2026-12-11 (`RoundFace.signPlace`)"
        )
    }
}
