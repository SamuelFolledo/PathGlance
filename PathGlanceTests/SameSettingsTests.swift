import Foundation
import Testing
@testable import PathGlance

/// Every preset of a shape offers the same settings with the same ranges (the owner,
/// 2026-12-03): a preset is only a saved set of values. A setting keeps what was chosen,
/// the widget shows what fits, and a note says why when that is less.

private func roundTrip<Look: Codable>(_ look: Look) throws -> Look {
    try JSONDecoder().decode(Look.self, from: JSONEncoder().encode(look))
}

private func roundFace(_ look: RoundLook, board: Board? = nil, line: Station? = nil) -> RoundFace? {
    RoundFace.make(
        board: board ?? SampleBoard.board(style: look.boardStyle),
        look: look,
        line: line,
        now: SampleBoard.now
    )
}

private func inlineFace(_ look: InlineLook, board: Board? = nil) -> InlineFace? {
    InlineFace.make(
        board: board ?? SampleBoard.board(style: look.boardStyle),
        look: look,
        line: nil,
        now: SampleBoard.now
    )
}

// MARK: - The ranges

@Suite("Number of lines: the same range on every preset")
struct LineRangeTests {
    @Test func threeOnTheRectangleTwoOnRoundTwoOnInline() {
        #expect(WidgetStyle.mostLines == 3 && RoundLook.mostLines == 2 && InlineLook.mostLines == 2)
        #expect(RoundLook.mostTrains == 2 && InlineLook.mostTrains == 4 && Board.mostPerLine == 8)
    }

    @Test(arguments: WidgetPreset.builtIn)
    func everyRectanglePresetKeepsOneTwoOrThree(preset: WidgetPreset) throws {
        for lines in 1...3 {
            var style = preset.look.style
            style.lines = lines
            #expect(try roundTrip(style).lines == lines, "\(preset.id) keeps \(lines)")
            #expect(
                style.lineCount <= lines && style.lineCount >= 1,
                "\(preset.id) never draws more than was asked for"
            )
            // Whatever else the preset holds, the only things that hold lines back are the
            // station row and Extra large text.
            #expect(
                style.lineCount == min(lines, style.showsHeader || style.density == .large ? 2 : 3),
                "\(preset.id) at \(lines)"
            )
        }
        // Out of range is brought into it when read.
        #expect(
            try JSONDecoder().decode(WidgetStyle.self, from: Data(#"{"lines":9}"#.utf8)).lines == 3
        )
        #expect(
            try JSONDecoder().decode(WidgetStyle.self, from: Data(#"{"lines":0}"#.utf8)).lines == 1
        )
    }

    @Test(arguments: RoundPreset.builtIn)
    func everyRoundPresetKeepsOneOrTwo(preset: RoundPreset) throws {
        for lines in 1...2 {
            var look = preset.look
            look.lines = lines
            #expect(
                try roundTrip(look).lines == lines && look.linesSet == lines,
                "\(preset.id) keeps \(lines)"
            )
            #expect(look.lineCount <= lines)
        }
        #expect(
            try JSONDecoder().decode(RoundLook.self, from: Data(#"{"lines":7}"#.utf8)).lines == 2
        )
        #expect(
            try JSONDecoder().decode(RoundLook.self, from: Data(#"{"lines":0}"#.utf8)).lines == 1
        )
    }

    @Test(arguments: InlinePreset.builtIn)
    func everyInlinePresetKeepsOneOrTwo(preset: InlinePreset) throws {
        for lines in 1...2 {
            var look = preset.look
            look.lines = lines
            #expect(try roundTrip(look).lines == lines, "\(preset.id) keeps \(lines)")
            #expect(look.showsTwoLines == (lines == 2))
        }
    }

    /// A preset holds values for the same fields as every other preset of its shape, and
    /// nothing else: no kind of face that a setting cannot reach.
    @Test func aPresetIsOnlyASetOfValues() {
        func names<Look>(_ look: Look) -> [String] { Mirror(
            reflecting: look
        ).children.compactMap(\.label) }
        #expect(Set(WidgetPreset.builtIn.map { names($0.look.style) }).count == 1)
        #expect(Set(RoundPreset.builtIn.map { names($0.look) }).count == 1)
        #expect(Set(InlinePreset.builtIn.map { names($0.look) }).count == 1)
        #expect(
            !names(RoundLook()).contains("content"),
            "The kind of face is gone: every difference between two presets is a setting"
        )
        #expect(
            names(RoundLook()).contains("lines") && names(RoundLook()).contains("showsArrival") && names(RoundLook()).contains("lineBelow")
        )
        // No two presets of a shape are the same values under two names.
        #expect(Set(WidgetPreset.builtIn.map(\.look)).count == WidgetPreset.builtIn.count)
        // Default leads Round and Inline with the values of the preset that led before
        // it (2026-12-04); every other look is its own.
        #expect(
            Set(RoundPreset.builtIn.dropFirst().map(\.look)).count == RoundPreset.builtIn.count - 1
        )
        #expect(
            Set(
                InlinePreset.builtIn.dropFirst().map(\.look)
            ).count == InlinePreset.builtIn.count - 1
        )
    }

    /// Turning one Round preset's values into another's makes it that preset: nothing
    /// hidden tells them apart.
    @Test func oneRoundPresetBecomesAnotherBySettingsAlone() {
        func preset(_ id: String) -> RoundLook { RoundPreset.builtIn.first { $0.id == id }!.look }
        var look = preset("default")
        look.showsMinutes = false
        #expect(look == preset("clock"))
        look.showsArrival = true
        #expect(look == preset("arrival"))
        look = preset("default")
        look.font = .rounded
        look.trains = 2
        #expect(look == preset("nexttwo"))
        look = preset("default")
        look.font = .condensed
        look.showsFrom = false
        look.lines = 2
        #expect(look == preset("twolines"))
        look = preset("default")
        look.showsFrom = false
        look.lineBelow = true
        #expect(look == preset("bignumber"))
        look = preset("default")
        look.showsCircle = false
        #expect(look == preset("bare"))
    }
}

// MARK: - Rectangle: the station's priority

@Suite("Rectangle: the station takes the row it needs")
struct RectangleStationPriorityTests {
    @Test(arguments: WidgetPreset.builtIn)
    func withTheStationShownAtMostTwoLinesAreDrawnOnEveryPreset(preset: WidgetPreset) {
        var style = preset.look.style
        style.lines = 3
        style.showsHeader = true
        #expect(style.lineCount == 2 && style.lines == 3, "\(preset.id): shows 2, keeps 3")
        #expect(style.linesLimit == .station)
        #expect(SettingNotes.lines(style) == "Showing 2: the station takes a row.")
        #expect(SampleBoard.board(style: style).rows.count == 2)

        style.showsHeader = false
        if style.density == .large {
            // The font size leaves no room: what fits is shown, the 3 is kept, the note says why.
            #expect(style.lineCount == 2 && style.lines == 3 && style.linesLimit == .size)
            #expect(SettingNotes.lines(style) == "Showing 2: Extra large text has room for 2 rows.")
        } else {
            #expect(
                style.lineCount == 3 && style.linesLimit == nil,
                "\(preset.id): hidden, up to 3"
            )
            #expect(SampleBoard.board(style: style).rows.map(\.label) == ["33rd", "WTC", "NWK"])
            #expect(!SettingNotes.lines(style).hasPrefix("Showing"))
        }
    }

    @Test func theNoteOnlySpeaksUpWhenFewerAreShownThanSet() {
        for lines in 1...3 {
            for header in [true, false] {
                for density in WidgetDensity.allCases {
                    let style = WidgetStyle(density: density, showsHeader: header, lines: lines)
                    let fewer = style.lineCount < lines
                    #expect((style.linesLimit != nil) == fewer)
                    #expect(
                        SettingNotes.lines(style).hasPrefix("Showing \(style.lineCount):") == fewer,
                        "\(lines) \(header) \(density)"
                    )
                }
            }
        }
        // The station is named first when both it and the size hold the third line back.
        #expect(WidgetStyle(density: .large, showsHeader: true, lines: 3).linesLimit == .station)
    }

    /// The text's size is the same whatever is shown: nothing is shrunk to fit a line in.
    @Test func textIsNeverShrunkToFitALine() {
        for font in WidgetFontStyle.allCases {
            for density in WidgetDensity.allCases {
                let two = WidgetStyle(density: density, lines: 2), three = WidgetStyle(
                    density: density,
                    showsHeader: false,
                    lines: 3
                )
                #expect(font.bodyFont(two.density) == font.bodyFont(three.density))
            }
        }
    }

    @Test func aRealPlanDrawsWhatFitsAndKeepsTheRest() {
        let now = Fixture.date("2026-11-24 07:01")
        func labels(_ style: WidgetStyle) -> [String] {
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
            return plan.board(at: now).lines(perLine: 3).map(\.label)
        }
        #expect(labels(WidgetStyle(lines: 3)) == ["33rd", "WTC"], "Station shown: two")
        #expect(
            labels(WidgetStyle(showsHeader: false, lines: 3)) == ["33rd", "WTC", "NWK"],
            "Hidden: three"
        )
        #expect(
            labels(WidgetStyle(density: .large, showsHeader: false, lines: 3)) == ["33rd", "WTC"],
            "Extra large: two"
        )
    }
}

// MARK: - Rectangle: one line, and filling the room

@Suite("Rectangle: one line and Fill the room")
struct RectangleFillTests {
    private let now = Fixture.date("2026-11-24 07:01")

    private func board(
        _ style: WidgetStyle,
        station: Station = .journalSquare,
        order: [Station] = BoardRules.terminals,
        hidden: Set<Station> = []
    ) -> Board {
        let targets = BoardRules.widgetTargets(
            from: station,
            hidden: hidden,
            order: order,
            schedule: Fixture.schedule,
            count: style.lineCount
        )
        var plan = BoardPlan(
            station: station,
            targets: targets,
            schedule: Fixture.schedule,
            now: now
        )
        plan.style = style
        return plan.board(at: now)
    }

    @Test func oneLineIsTheFirstPreferredLine() {
        #expect(board(WidgetStyle(lines: 1)).rows.map(\.label) == ["33rd"])
        // Lines preferred puts World Trade Center first: that is the one line.
        let order: [Station] = [.worldTradeCenter, .thirtyThirdStreet, .journalSquare, .hoboken, .newark]
        #expect(board(WidgetStyle(lines: 1), order: order).rows.map(\.label) == ["WTC"])
        // The first one hidden: the next.
        #expect(
            board(WidgetStyle(lines: 1), hidden: [.thirtyThirdStreet]).rows.map(\.label) == ["WTC"]
        )
    }

    @Test func withFillOnItsLaterTrainsFillEveryRowThereIs() {
        // Station shown: two rows. Hidden: three. Each row full, none repeating the name.
        let shown = board(WidgetStyle(lines: 1))
        #expect(shown.fillRows == 2 && shown.freeRows == 1)
        let two = shown.lines(perLine: 4)
        #expect(two.map(\.label) == ["33rd", ""] && two.map(\.times.count) == [4, 4])
        let hidden = board(WidgetStyle(showsHeader: false, lines: 1))
        #expect(hidden.fillRows == 3 && hidden.freeRows == 2)
        let three = hidden.lines(perLine: 4)
        #expect(three.map(\.label) == ["33rd", "", ""] && three.map(\.times.count) == [4, 4, 4])
        // The rows carry on in order: no train twice, none skipped.
        let times = three.flatMap(\.times)
        #expect(times == times.sorted() && Set(times).count == 12)
        #expect(times == Array(hidden.rows[0].times.prefix(12)))
        // At the top of the stepper every count of trains is tried, so each row holds as many as fit.
        #expect(hidden.counts(cap: 8) == [8, 7, 6, 5, 4, 3, 2, 1])
        #expect(hidden.lines(perLine: 8).map(\.times.count) == [8, 8, 8])
    }

    @Test func extraLargeHasTwoRowsToFillEvenWithTheStationHidden() {
        let board = board(WidgetStyle(density: .large, showsHeader: false, lines: 1))
        #expect(board.fillRows == 2 && board.lines(perLine: 2).map(\.label) == ["33rd", ""])
    }

    @Test func theNumberOfTrainsIsTheMostOverAllItsRows() {
        let board = board(WidgetStyle(maxTimes: 5, showsHeader: false, lines: 1))
        #expect(board.fillCap == 5)
        #expect(
            board.lines(perLine: 3).map(\.times.count) == [3, 2],
            "Five in all: three, then two, and no third row"
        )
        #expect(board.lines(perLine: 5).map(\.times.count) == [5])
    }

    @Test func withFillOffTheLineStaysOnOneRow() {
        let board = board(
            WidgetStyle(
                maxTimes: 3,
                showsHeader: false,
                lines: 1,
                fillsRoom: false
            )
        )
        #expect(board.singleLine && board.freeRows == 0)
        #expect(board.lines(perLine: 3).map(\.label) == ["33rd"])
        #expect(board.counts(cap: 3) == [3, 2, 1], "And the cap is on its one row")
    }

    // A station with fewer lines than the count.

    @Test func aStationWithOneLineCarriesItOnOverTheRowsAskedFor() {
        // Newark has trains to World Trade Center only.
        let two = board(WidgetStyle(lines: 2), station: .newark)
        #expect(two.rows.map(\.label) == ["WTC"] && two.fillRows == 2)
        #expect(two.lines(perLine: 4).map(\.label) == ["WTC", ""])
        // Three asked for and the station hidden: over all three.
        let three = board(WidgetStyle(showsHeader: false, lines: 3), station: .newark)
        #expect(three.lines(perLine: 4).map(\.label) == ["WTC", "", ""])
        // Three asked for with the station shown: two rows are all there are.
        #expect(
            board(
                WidgetStyle(lines: 3),
                station: .newark
            ).lines(perLine: 4).map(\.label) == ["WTC", ""]
        )
        // As many as fit, whatever Number of trains to show says: the rule it always had.
        let capped = board(WidgetStyle(maxTimes: 2, lines: 2), station: .newark)
        #expect(capped.fillCap == nil && capped.counts(cap: 2).first == 8)
        #expect(capped.lines(perLine: 4).map(\.times.count) == [4, 4])
    }

    @Test func withFillOffThatLineStaysOnItsRowAndTheCapStands() {
        let board = board(WidgetStyle(maxTimes: 2, lines: 2, fillsRoom: false), station: .newark)
        #expect(board.freeRows == 0 && board.lines(perLine: 4).map(\.label) == ["WTC"])
        #expect(board.counts(cap: 2) == [2, 1])
    }

    @Test func aStationWithTwoLinesAndThreeAskedForGivesTheFreeRowToTheFirst() {
        // 33rd Street has trains to Journal Square and Hoboken, and nowhere else.
        let style = WidgetStyle(showsHeader: false, lines: 3)
        let board = board(style, station: .thirtyThirdStreet)
        #expect(
            board.rows.map(\.label) == ["JSQ", "HOB"] && board.fillRows == 3 && board.freeRows == 1
        )
        let lines = board.lines(perLine: 3)
        #expect(lines.map(\.label) == ["JSQ", "", "HOB"])
        #expect(lines.map(\.times.count) == [3, 3, 3])
        #expect(
            lines[1].times.first! > lines[0].times.last!,
            "The second row carries on from the first"
        )
        #expect(lines[1].target == .journalSquare)
        // The line that stays on its row keeps the cap; the one that carries on fills.
        let capped = self.board(
            WidgetStyle(maxTimes: 2, showsHeader: false, lines: 3),
            station: .thirtyThirdStreet
        )
        #expect(capped.lineCap == 2 && capped.lines(perLine: 4).map(\.times.count) == [4, 4, 2])
        // Off: a row each, and the third row stays empty.
        let off = self.board(
            WidgetStyle(showsHeader: false, lines: 3, fillsRoom: false),
            station: .thirtyThirdStreet
        )
        #expect(off.lines(perLine: 3).map(\.label) == ["JSQ", "HOB"])
    }

    @Test func aStationWithAsManyLinesAsAskedForFillsNothing() {
        // Two asked for and two there, with a third row free because the station is hidden:
        // the two lines stand apart as they always have. Only one line asked for takes every row.
        let board = board(WidgetStyle(showsHeader: false, lines: 2))
        #expect(board.rows.count == 2 && board.fillRows == 2 && board.freeRows == 0)
        #expect(board.lines(perLine: 4).map(\.label) == ["33rd", "WTC"])
        #expect(board.counts(cap: 3) == [3, 2, 1])
        // The same whatever Fill the room says.
        let off = self.board(WidgetStyle(showsHeader: false, lines: 2, fillsRoom: false))
        #expect(off.lines(perLine: 4).map(\.text) == board.lines(perLine: 4).map(\.text))
    }

    @Test func aSuspendedLineHasNothingToCarryOnWith() {
        var board = board(WidgetStyle(lines: 2), station: .newark)
        board.rows[0].status = .suspended
        #expect(board.lines(perLine: 4).map(\.text) == ["WTC Suspended"])
    }

    @Test func theSampleFillsTheSameWay() {
        #expect(
            SampleBoard.board(
                style: WidgetStyle(lines: 1)
            ).lines(perLine: 3).map(\.label) == ["33rd", ""]
        )
        #expect(
            SampleBoard.board(
                style: WidgetStyle(showsHeader: false, lines: 1)
            ).lines(perLine: 3).map(\.label) == ["33rd", "", ""]
        )
        #expect(
            SampleBoard.board(
                style: WidgetStyle(lines: 1, fillsRoom: false)
            ).lines(perLine: 3).map(\.label) == ["33rd"]
        )
        #expect(
            SampleBoard.board(
                style: WidgetStyle(showsHeader: false, lines: 3)
            ).lines(perLine: 3).map(\.label) == ["33rd", "WTC", "NWK"]
        )
    }

    @Test func theNoteUnderFillSaysWhatItDoesNow() {
        #expect(
            SettingNotes.fill(
                WidgetStyle(lines: 1)
            ) == "Your one line carries on over the 2 rows there are."
        )
        #expect(
            SettingNotes.fill(
                WidgetStyle(showsHeader: false, lines: 1)
            ) == "Your one line carries on over the 3 rows there are."
        )
        #expect(
            SettingNotes.fill(WidgetStyle(lines: 2)).hasPrefix(
                "Used where your station has fewer than 2 lines"
            )
        )
        #expect(
            SettingNotes.fill(WidgetStyle(showsHeader: false, lines: 3)).hasPrefix(
                "Used where your station has fewer than 3 lines"
            )
        )
    }
}

// MARK: - Round

@Suite("Round: one or two lines on every preset")
struct RoundLineCountTests {
    @Test(arguments: RoundPreset.builtIn)
    func withTheStationShownTheCircleStaysAtOneLine(preset: RoundPreset) throws {
        var look = preset.look
        look.lines = 2
        look.showsFrom = true
        #expect(
            look.lineCount == 1 && look.lines == 2 && look.linesLimit == .station,
            "\(preset.id)"
        )
        #expect(SettingNotes.lines(look) == "Showing 1: the station takes a row.")
        let face = try #require(roundFace(look))
        #expect(face.pairs.isEmpty && face.top.hasPrefix("JSQ"), "\(preset.id): \(face.parts)")
    }

    @Test(arguments: RoundPreset.builtIn)
    func withNothingElseNeedingARowTwoLinesAreDrawn(preset: RoundPreset) throws {
        var look = preset.look
        look.lines = 2
        look.showsFrom = false
        look.showsArrival = false
        look.showsRide = false
        #expect(look.lineCount == 2 && look.linesLimit == nil, "\(preset.id)")
        #expect(SettingNotes.lines(look) == "The circle holds two at most.")
        let face = try #require(roundFace(look))
        #expect(
            face.pairs.map(\.label) == ["33rd", "WTC"] && face.top.isEmpty && face.from.isEmpty,
            "\(preset.id)"
        )
        // What the Two lines preset shows: each line's name beside its next train.
        #expect(
            face.parts == (look.showsMinutes ? ["33rd 4m", "WTC 7m"] : ["33rd 9:20", "WTC 9:23"]),
            "\(preset.id)"
        )
        // And back to one.
        look.lines = 1
        #expect(try #require(roundFace(look)).pairs.isEmpty)
    }

    @Test func twoLinesIsThePresetWhoseCountIsTwo() throws {
        let preset = try #require(RoundPreset.builtIn.first { $0.id == "twolines" })
        #expect(preset.look.lines == 2 && !preset.look.showsFrom && preset.look.lineCount == 2)
        #expect(try #require(roundFace(preset.look)).parts == ["33rd 4m", "WTC 7m"])
        // Every other preset starts on one.
        #expect(
            RoundPreset.builtIn.filter { $0.id != "twolines" }.allSatisfy { $0.look.lines == 1 }
        )
        // Set to one, it is an ordinary one-line face: the line over its wait.
        var one = preset.look
        one.lines = 1
        #expect(try #require(roundFace(one)).parts == ["33rd", "4", "min"])
    }

    /// The other settings that need the room: the arrival and the ride each take a row.
    @Test func theArrivalAndTheRideAlsoKeepItAtOneLine() throws {
        var arrival = RoundLook(
            showsMinutes: false,
            showsFrom: false,
            lines: 2,
            showsArrival: true
        )
        #expect(arrival.lineCount == 1 && arrival.linesLimit == .arrival)
        #expect(SettingNotes.lines(arrival) == "Showing 1: the arrival takes a row.")
        #expect(try #require(roundFace(arrival)).parts == ["33rd", "9:20", "→9:42"])
        // The arrival waits while minutes are counted, and then takes no row.
        arrival.showsMinutes = true
        #expect(arrival.lineCount == 2 && !arrival.drawsArrival)

        var ride = RoundLook(showsFrom: false, showsRide: true, lines: 2)
        #expect(ride.lineCount == 1 && ride.linesLimit == .ride && ride.drawsRide)
        #expect(SettingNotes.lines(ride) == "Showing 1: the ride takes a row.")
        #expect(try #require(roundFace(ride)).parts == ["33rd", "4 min", "→22m"])
        // A ride belongs to one train: with two asked for it is not drawn, and takes no row.
        ride.trains = 2
        #expect(!ride.drawsRide && ride.lineCount == 2)
        // The station first, whatever else is on.
        ride.showsFrom = true
        #expect(ride.linesLimit == .station)
        arrival.showsMinutes = false
        arrival.showsFrom = true
        #expect(arrival.linesLimit == .station)
    }

    @Test func nothingElseHoldsTheSecondLineBack() {
        // Every other setting, at every value, with the station hidden and no arrival or ride.
        for font in WidgetFontStyle.allCases {
            for density in WidgetDensity.allCases {
                for minutes in [true, false] {
                    for trains in 1...2 {
                        var look = RoundLook(
                            font: font,
                            skipNext: true,
                            showsPeriod: true,
                            showsMinutes: minutes,
                            showsFrom: false,
                            showsUnit: false,
                            unitStyle: .short,
                            maxTrains: trains,
                            lines: 2,
                            lineBelow: true,
                            density: density,
                            usesRectangleFont: true,
                            usesRectangleSize: true,
                            boldStations: false,
                            boldTimes: true,
                            showsCircle: false
                        )
                        #expect(look.lineCount == 2)
                        look.lines = 1
                        #expect(look.lineCount == 1)
                    }
                }
            }
        }
    }

    @Test func twoLinesHoldOneTrainEachAndTheNumberSetIsKept() throws {
        var look = RoundLook(showsFrom: false, maxTrains: 2, lines: 2)
        #expect(look.trains == 2 && look.trainCount == 1 && look.trainsLimit == .twoLines)
        #expect(try #require(roundFace(look)).parts == ["33rd 4m", "WTC 7m"])
        // The station takes its row: one line, and then both trains have room.
        look.showsFrom = true
        #expect(look.trainCount == 2 && look.trainsLimit == nil)
        #expect(try #require(roundFace(look)).value == "4m, 14")
        // The arrival follows one train.
        let arrival = RoundLook(showsMinutes: false, maxTrains: 2, showsArrival: true)
        #expect(arrival.trainCount == 1 && arrival.trainsLimit == .arrival)
    }

    @Test func besideALinesNameThereIsOneLetterOfUnitAndNoAMOrPM() throws {
        var look = RoundLook(
            showsPeriod: true,
            showsFrom: false,
            unitStyle: .long,
            lines: 2
        )
        #expect(look.waitFormat == .short && !look.drawsUnitStyle)
        #expect(SettingNotes.unitStyle(look) == "Two lines always write one letter: 4m.")
        look.showsUnit = false
        #expect(try #require(roundFace(look)).parts == ["33rd 4", "WTC 7"])
        #expect(SettingNotes.unitStyle(look) == SettingNotes.unitsOff)
        look.showsMinutes = false
        #expect(!look.drawsPeriod && SettingNotes.period(look) == SettingNotes.twoLinesHide)
        #expect(try #require(roundFace(look)).parts == ["33rd 9:20", "WTC 9:23"])
        #expect(SettingNotes.unitStyle(look) == SettingNotes.minutesOnly)
        look.lines = 1
        #expect(look.drawsPeriod && SettingNotes.period(look) == nil)
    }

    @Test func aStationWithOneLineShowsTheOneLineFace() throws {
        let lone = Board(
            station: .newark,
            rows: [BoardRow(
                label: "WTC",
                target: .worldTradeCenter,
                times: [4, 14].map { SampleBoard.now.addingTimeInterval($0 * 60) }
            )]
        )
        let look = RoundLook(showsFrom: false, maxTrains: 2, lines: 2)
        let face = try #require(roundFace(look, board: lone))
        // Not one name beside one wait: the full one-line face, with both trains asked for.
        #expect(face.pairs.isEmpty && face.parts == ["WTC", "4m, 14"])
    }

    @Test func theFollowedLineComesFirst() throws {
        let look = RoundLook(showsFrom: false, lines: 2)
        #expect(
            try #require(roundFace(look, line: .worldTradeCenter)).parts == ["WTC 7m", "33rd 4m"]
        )
        // A line the station does not have: the first preferred line leads.
        #expect(try #require(roundFace(look, line: .hoboken)).parts == ["33rd 4m", "WTC 7m"])
    }

    @Test func theLineUnderTheNumberIsASettingOnEveryPreset() throws {
        var look = RoundLook(showsFrom: false, lineBelow: true)
        #expect(look.drawsLineBelow && SettingNotes.lineBelow(look) == nil)
        #expect(try #require(roundFace(look)).parts == ["4 min", "33rd"])
        look.showsFrom = true
        #expect(
            !look.drawsLineBelow && SettingNotes.lineBelow(look) == "The station already puts the line under the number."
        )
        #expect(try #require(roundFace(look)).parts == ["JSQ", "4 min", "33rd"])
        look.showsFrom = false
        look.lines = 2
        #expect(!look.drawsLineBelow && SettingNotes.lineBelow(look) == "Not used with two lines.")
        look.lines = 1
        look.showsMinutes = false
        look.showsArrival = true
        #expect(
            !look.drawsLineBelow && SettingNotes.lineBelow(look) == "Not used while the arrival is shown."
        )
        // It takes the row a ride would have.
        let ride = RoundLook(showsFrom: false, showsRide: true, lineBelow: true)
        #expect(
            !ride.drawsRide && SettingNotes.ride(
                ride
            ) == "Not shown while the line is under the number."
        )
    }

    @Test func theArrivalIsASettingOnEveryPreset() throws {
        for preset in RoundPreset.builtIn {
            var look = preset.look
            look.showsArrival = true
            look.showsMinutes = false
            // AM and PM (Night owl's) would take the row the arrival stands in.
            look.showsPeriod = false
            let face = try #require(roundFace(look))
            #expect(face.value == "9:20" && face.bottom == "→9:42", "\(preset.id): \(face.parts)")
            #expect(SettingNotes.arrival(look) == nil)
            look.showsMinutes = true
            #expect(
                !look.drawsArrival && SettingNotes.arrival(look) == SettingNotes.clockOnly,
                "\(preset.id)"
            )
            #expect(try #require(roundFace(look)).parts.allSatisfy { !$0.contains("→9:42") })
        }
    }

    @Test func theRideNoteSaysWhatItWaitsFor() {
        #expect(SettingNotes.ride(RoundLook(showsMinutes: false)) == SettingNotes.minutesOnly)
        #expect(
            SettingNotes.ride(
                RoundLook()
            ) == "Not shown while the station is shown: the line takes that row."
        )
        #expect(
            SettingNotes.ride(
                RoundLook(showsFrom: false, maxTrains: 2)
            ) == "Not shown with two trains."
        )
        #expect(SettingNotes.ride(RoundLook(showsFrom: false)) == nil)
    }

    @Test func aLateEntryKeepsTheRowsItHad() {
        // Counting minutes with the arrival waiting: drawn late, it is a clock time and still no arrival.
        let waiting = RoundLook(showsFrom: false, showsArrival: true)
        #expect(!waiting.stale.showsMinutes && !waiting.stale.drawsArrival)
        // One line because of the ride: still one when the ride goes with the minutes.
        let ride = RoundLook(showsFrom: false, showsRide: true, lines: 2)
        #expect(ride.stale.lineCount == 1 && !ride.stale.drawsRide)
        let two = RoundLook(showsFrom: false, lines: 2)
        #expect(two.stale.lineCount == 2)
        #expect(RoundLook(showsMinutes: false, showsArrival: true).stale.drawsArrival)
    }

    @Test func theBoardIsAskedOnlyForWhatIsDrawn() {
        #expect(
            RoundLook(showsArrival: true).boardStyle.showArrival == false,
            "Minutes: no arrival"
        )
        #expect(RoundLook(showsMinutes: false, showsArrival: true).boardStyle.showArrival)
        #expect(RoundLook(showsFrom: false, showsRide: true).boardStyle.showsRide)
        #expect(!RoundLook(showsRide: true).boardStyle.showsRide, "The station has that row")
    }

    @Test func theSummariesSayWhatIsDrawn() {
        #expect(RoundLook(lines: 2).lineSummary == "1 line", "The station is shown")
        #expect(RoundLook(showsFrom: false, lines: 2).lineSummary == "2 lines")
        #expect(RoundLook(showsFrom: false, maxTrains: 2, lines: 2).trainSummary == "1 train")
        #expect(RoundLook(maxTrains: 2).trainSummary == "Up to 2")
    }
}

// MARK: - Inline

@Suite("Inline: one or two lines, the station first")
struct InlineLineCountTests {
    @Test(arguments: InlinePreset.builtIn)
    func twoIsOfferedOnEveryPresetAndFallsBackToOne(preset: InlinePreset) throws {
        var look = preset.look
        look.lines = 2
        let face = try #require(inlineFace(look))
        // Both lines with as many trains each as set, then fewer (2026-12-10).
        #expect(face.leading >= 1 && face.leading <= max(look.maxTrains, 1), "\(preset.id)")
        let both = try #require(face.candidates.first)
        #expect(both.contains("33rd") && both.contains(" · WTC"), "\(preset.id): \(both)")
        // The station takes priority: it is in the two-line form, and when that does not
        // fit the row goes back to one line, still with the station.
        #expect(both.hasPrefix("JSQ → ") == look.showsFrom, "\(preset.id)")
        let fallbacks = face.candidates.dropFirst(face.leading)
        #expect(
            !fallbacks.isEmpty && fallbacks.allSatisfy { !$0.contains("WTC") && $0.hasPrefix("JSQ → ") == look.showsFrom },
            "\(preset.id)"
        )
        look.lines = 1
        #expect(try #require(inlineFace(look)).leading == 0)
    }

    @Test func theNoteSaysWhyOneLineShows() {
        let two = InlineLook(lines: 2), one = InlineLook()
        #expect(
            SettingNotes.lines(
                one,
                stationLines: 2,
                bothFit: false
            ) == "Two reads 33rd 4m · WTC 7m, when both fit."
        )
        #expect(
            SettingNotes.lines(
                two,
                stationLines: 2,
                bothFit: true
            ) == "The line you follow first, then your station's other line."
        )
        #expect(
            SettingNotes.lines(
                two,
                stationLines: 2,
                bothFit: false
            ) == "Showing 1: with the station there is no room for both."
        )
        #expect(
            SettingNotes.lines(
                InlineLook(showsFrom: false, lines: 2),
                stationLines: 2,
                bothFit: false
            ) == "Showing 1: there is no room for both."
        )
        #expect(
            SettingNotes.lines(
                two,
                stationLines: 1,
                bothFit: false
            ) == "Showing 1: your station has one line now."
        )
    }

    @Test func aRowTooNarrowForBothShowsOne() throws {
        let look = InlineLook(
            showsFrom: true,
            showsMinutes: true,
            maxTrains: 2,
            lines: 2
        )
        let face = try #require(inlineFace(look))
        #expect(face.candidates.first == "JSQ → 33rd 4 min, 14 · WTC 7 min, 17")
        #expect(face.leading == 2 && face.candidates[1] == "JSQ → 33rd 4 min · WTC 7 min")
        let widths = face.candidates.map { InlineRoom.width(of: $0) }
        // In a room one point too narrow for both, a one-line form is what fits.
        #expect(
            InlineRoom.fittedTrains(
                widths: Array(widths.dropFirst(face.leading)),
                room: widths[0] - 1
            ) != nil
        )
    }

    @Test func theOtherNotesSayWhatWaits() {
        let clock = InlineLook(), minutes = InlineLook(showsMinutes: true)
        #expect(SettingNotes.inline(needsClock: true, look: clock, showsBoth: false) == nil)
        #expect(
            SettingNotes.inline(
                needsClock: true,
                look: minutes,
                showsBoth: false
            ) == SettingNotes.clockOnly
        )
        #expect(
            SettingNotes.inline(
                needsClock: false,
                look: clock,
                showsBoth: false
            ) == SettingNotes.minutesOnly
        )
        #expect(
            SettingNotes.inline(
                needsClock: false,
                look: minutes,
                showsBoth: true
            ) == SettingNotes.inlineTwoLinesHide
        )
        #expect(
            SettingNotes.unitStyle(countsMinutes: true, showsUnits: false) == SettingNotes.unitsOff
        )
        #expect(
            SettingNotes.unitStyle(
                countsMinutes: false,
                showsUnits: true
            ) == SettingNotes.minutesOnly
        )
        #expect(SettingNotes.unitStyle(countsMinutes: true, showsUnits: true) == nil)
    }
}

// MARK: - Notes on the Rectangle's time options

@Suite("Options that wait for another say so")
struct WaitingOptionNoteTests {
    @Test func theRectanglesTimeOptions() {
        #expect(SettingNotes.timeFormat(needsClock: true, countsMinutes: false) == nil)
        #expect(
            SettingNotes.timeFormat(
                needsClock: true,
                countsMinutes: true
            ) == "Used with clock times."
        )
        #expect(SettingNotes.timeFormat(needsClock: false, countsMinutes: true) == nil)
        #expect(
            SettingNotes.timeFormat(
                needsClock: false,
                countsMinutes: false
            ) == "Used with minutes left."
        )
        #expect(SettingNotes.periodOnEvery(WidgetStyle()) == "Used while Show AM and PM is on.")
        #expect(SettingNotes.periodOnEvery(WidgetStyle(showsPeriod: true)) == nil)
        #expect(
            SettingNotes.periodOnEvery(
                WidgetStyle(showsPeriod: true, showsMinutes: true)
            ) == "Used with clock times."
        )
    }

    /// A waiting option keeps what it is set to and changes nothing drawn until its turn.
    @Test func aWaitingOptionChangesNothingDrawnAndIsKept() throws {
        var style = WidgetStyle(showsMinutes: true)
        let before = SampleBoard.board(style: style).lines(perLine: 3).map(\.text)
        style.showsPeriod = true
        style.periodOnEvery = true
        style.showArrival = true
        #expect(SampleBoard.board(style: style).lines(perLine: 3).map(\.text) == before)
        let kept = try roundTrip(style)
        #expect(kept.showsPeriod && kept.periodOnEvery && kept.showArrival)
        style.showsMinutes = false
        #expect(
            SampleBoard.board(
                style: style
            ).lines(perLine: 2).first?.text == "33rd 9:20 AM→9:42 AM, 9:30 AM"
        )
    }

    @Test func noNoteUsesAWordTheAppAvoids() {
        var notes = [SettingNotes.clockOnly, SettingNotes.minutesOnly, SettingNotes.unitsOff, SettingNotes.periodOff, SettingNotes.twoLinesHide,
                     SettingNotes.inlineTwoLinesHide]
        for lines in 1...3 {
            for header in [true, false] {
                for density in WidgetDensity.allCases {
                    let style = WidgetStyle(density: density, showsHeader: header, lines: lines)
                    notes += [SettingNotes.lines(style), SettingNotes.fill(style)]
                }
            }
        }
        for preset in RoundPreset.builtIn {
            for from in [true, false] {
                for lines in 1...2 {
                    var look = preset.look
                    look.showsFrom = from
                    look.lines = lines
                    notes += [SettingNotes.lines(look)]
                    notes += [SettingNotes.period(look), SettingNotes.arrival(look), SettingNotes.unitStyle(look), SettingNotes.ride(look), SettingNotes.lineBelow(look)].compactMap { $0 }
                }
            }
        }
        for note in notes {
            let lowered = note.lowercased()
            #expect(!lowered.contains("timetable") && !lowered.contains("alert"), "\(note)")
            #expect(!note.isEmpty)
        }
    }
}

// MARK: - Saved looks

@Suite("Saved looks carry over") @MainActor
struct SameSettingsMigrationTests {
    private func decode(_ json: String) throws -> RoundLook {
        try JSONDecoder().decode(RoundLook.self, from: Data(json.utf8))
    }

    /// What each preset's look was as an older build stored it, and the preset it must
    /// still equal, so no preset reads "Edited" and no widget changes.
    nonisolated static let olderRound: [(id: String, json: String)] = [
        ("default", #"{"content":"minutes","font":"standard","skipNext":false,"showsPeriod":false,"showsMinutes":true,"showsFrom":true,"showsUnit":true,"unitStyle":"long","showsRide":false,"density":"regular","usesRectangleFont":false,"usesRectangleSize":false,"boldStations":true,"boldTimes":false,"showsCircle":true}"#),
        ("clock", #"{"content":"clock","font":"standard","showsMinutes":false,"showsFrom":true,"showsUnit":true}"#),
        ("nexttwo", #"{"content":"nextTwo","font":"rounded","showsMinutes":true,"showsFrom":true,"showsUnit":true}"#),
        ("twolines", #"{"content":"twoLines","font":"condensed","showsMinutes":true,"showsFrom":false,"showsUnit":true}"#),
        ("arrival", #"{"content":"arrival","font":"standard","showsMinutes":false,"showsFrom":true,"showsUnit":true}"#),
        ("bignumber", #"{"content":"bigNumber","font":"standard","showsMinutes":true,"showsFrom":false,"showsUnit":true}"#),
        ("bare", #"{"content":"minutes","font":"standard","showsMinutes":true,"showsFrom":true,"showsUnit":true,"showsCircle":false}"#),
    ]

    @Test(arguments: SameSettingsMigrationTests.olderRound.map(\.id))
    func anOlderRoundPresetReadsAsThePresetItWas(id: String) throws {
        let json = try #require(SameSettingsMigrationTests.olderRound.first { $0.id == id }).json
        let preset = try #require(RoundPreset.builtIn.first { $0.id == id })
        let look = try decode(json)
        #expect(look == preset.look, "\(id)")
        // And draws what it drew.
        #expect(roundFace(look)?.parts == roundFace(preset.look)?.parts)
    }

    @Test func eachOlderKindOfFaceBecomesItsSettings() throws {
        #expect(try decode(#"{"content":"twoLines","showsFrom":false}"#).lines == 2)
        #expect(try decode(#"{"content":"twoLines","showsFrom":false}"#).lineCount == 2)
        #expect(try decode(#"{"content":"nextTwo"}"#).maxTrains == 2)
        #expect(
            try decode(#"{"content":"nextTwo","maxTrains":1}"#).maxTrains == 1,
            "A Next two set to one train stays at one"
        )
        #expect(try decode(#"{"content":"minutes","maxTrains":2}"#).maxTrains == 2)
        #expect(try decode(#"{"content":"bigNumber"}"#).lineBelow)
        #expect(
            try decode(#"{"content":"bigNumber"}"#).showsFrom == false,
            "Saved before the station row was offered there"
        )
        #expect(
            try decode(#"{"content":"bigNumber"}"#).showsUnit == false,
            "Saved before Big number said min"
        )
        let arrival = try decode(#"{"content":"arrival","showsMinutes":true}"#)
        #expect(
            arrival.showsArrival && !arrival.showsMinutes,
            "Arrival always wrote clock times, whatever was stored"
        )
        #expect(try decode(#"{"content":"clock"}"#).showsMinutes == false)
        #expect(
            try decode(#"{"content":"clock","showsMinutes":true}"#) == RoundLook(),
            "Clock time set to minutes was Minutes"
        )
        // Two lines and Arrival followed one train whatever was stored, and still do.
        #expect(
            try decode(#"{"content":"twoLines","showsFrom":false,"maxTrains":2}"#).trainCount == 1
        )
        #expect(try decode(#"{"content":"arrival","maxTrains":2}"#).trainCount == 1)
        // Nothing is written back under the old name, and the new form reads as itself.
        for preset in RoundPreset.builtIn {
            let data = try JSONEncoder().encode(preset.look)
            #expect(!String(decoding: data, as: UTF8.self).contains("content"), "\(preset.id)")
            #expect(try JSONDecoder().decode(RoundLook.self, from: data) == preset.look)
        }
    }

    /// The one look that draws differently: Two lines with the station turned on, which
    /// only the build of the morning of 2026-12-03 could save. The station now takes its
    /// row and the circle shows one line; the 2 is kept and comes back with the station hidden.
    @Test func twoLinesSavedWithTheStationShowsTheStationAndOneLine() throws {
        var look = try decode(#"{"content":"twoLines","font":"condensed","showsFrom":true}"#)
        #expect(look.lines == 2 && look.lineCount == 1)
        #expect(roundFace(look)?.parts == ["JSQ", "4 min", "33rd"])
        look.showsFrom = false
        #expect(roundFace(look)?.parts == ["33rd 4m", "WTC 7m"])
    }

    @Test func theWidgetsStoredRoundLookCarriesOver() {
        StoredState.fresh {
            let defaults = SharedStore.defaults
            // As the build before stored each preset, key by key.
            let stored: [(id: String, values: [String: Any])] = [
                ("default", ["roundContent": "minutes"]),
                ("clock", ["roundContent": "clock", "roundShowsMinutes": false]),
                ("nexttwo", ["roundContent": "nextTwo", "roundFont": "rounded"]),
                ("twolines", ["roundContent": "twoLines", "roundFont": "condensed", "roundShowsFrom": false]),
                ("arrival", ["roundContent": "arrival", "roundShowsMinutes": false]),
                ("bignumber", ["roundContent": "bigNumber", "roundShowsFrom": false, "roundShowsUnit": true]),
                ("bare", ["roundContent": "minutes", "roundShowsCircle": false]),
            ]
            for (id, values) in stored {
                SharedStore.preferenceKeys.filter { $0.hasPrefix("round") }.forEach { defaults.removeObject(forKey: $0) }
                values.forEach { defaults.set($0.value, forKey: $0.key) }
                let preset = RoundPreset.builtIn.first { $0.id == id }!
                #expect(SharedStore.roundLook == preset.look, "\(id)")
                // Saving writes the settings and drops the old key; it reads the same after.
                SharedStore.roundLook = SharedStore.roundLook
                #expect(defaults.object(forKey: "roundContent") == nil, "\(id)")
                #expect(SharedStore.roundLook == preset.look, "\(id) after a save")
            }
            // Arrival stored with minutes on (it ignored that): still clock times.
            SharedStore.preferenceKeys.filter { $0.hasPrefix("round") }.forEach { defaults.removeObject(forKey: $0) }
            defaults.set("arrival", forKey: "roundContent")
            defaults.set(true, forKey: "roundShowsMinutes")
            #expect(SharedStore.roundLook.drawsArrival && !SharedStore.roundLook.showsMinutes)
            // The new keys are cleared with the rest by Restore defaults.
            #expect(
                ["roundLines", "roundShowsArrival", "roundLineBelow"].allSatisfy(
                    SharedStore.preferenceKeys.contains
                )
            )
            #expect(
                ["roundLines", "roundShowsArrival", "roundLineBelow"].allSatisfy(
                    SharedStore.Kept.presets.keys.contains
                )
            )
        }
    }

    @Test func theAppOpensOnTheSamePresetUnedited() {
        StoredState.fresh {
            // A phone on Two lines as the build before left it: the widget's keys, the
            // preset's id, and no edits.
            let defaults = SharedStore.defaults
            defaults.set("twoLines", forKey: "roundContent")
            defaults.set("condensed", forKey: "roundFont")
            defaults.set(false, forKey: "roundShowsFrom")
            UserDefaults.standard.set("twolines", forKey: "roundPresetID")
            // Big number had been edited to the serif font, stored in the old form.
            let edits = #"{"bignumber":{"content":"bigNumber","font":"serif","showsMinutes":true,"showsFrom":false,"showsUnit":true}}"#
            UserDefaults.standard.set(Data(edits.utf8), forKey: "roundPresetEdits")
            let model = AppModel()
            #expect(
                model.roundPresetID == "twolines" && !model.isEdited(
                    preset: "twolines",
                    shape: .round
                )
            )
            #expect(model.roundLook.lines == 2 && model.roundLook.lineCount == 2)
            #expect(!model.hasUnsavedLook)
            #expect(model.isEdited(preset: "bignumber", shape: .round))
            #expect(
                model.roundLook(forPreset: "bignumber") == RoundLook(
                    font: .serif,
                    showsFrom: false,
                    lineBelow: true
                )
            )
            #expect(
                !model.isEdited(
                    preset: "default",
                    shape: .round
                ) && !model.isEdited(preset: "arrival", shape: .round)
            )
        }
    }

    @Test func theRectanglesStoredNumberIsLeftAsItIs() throws {
        // Nothing about how the Rectangle stores its lines changed: a 3 with the station
        // shown is still a 3 that draws 2, and the older ticks still read.
        let three = try JSONDecoder().decode(
            WidgetStyle.self,
            from: Data(#"{"lines":3,"showsHeader":true}"#.utf8)
        )
        #expect(three.lines == 3 && three.lineCount == 2)
        #expect(
            try JSONDecoder().decode(
                WidgetStyle.self,
                from: Data(#"{"thirdLine":true,"showsHeader":false}"#.utf8)
            ).lineCount == 3
        )
        let first = try JSONDecoder().decode(
            WidgetStyle.self,
            from: Data(#"{"onlyFirstLine":true}"#.utf8)
        )
        #expect(first.lines == 1 && !first.fillsRoom)
        for preset in WidgetPreset.builtIn {
            #expect(try roundTrip(preset.look) == preset.look)
        }
        for preset in InlinePreset.builtIn {
            #expect(try roundTrip(preset.look) == preset.look)
        }
        #expect(
            try JSONDecoder().decode(
                InlineLook.self,
                from: Data(#"{"bothLines":true}"#.utf8)
            ).lines == 2
        )
        StoredState.fresh {
            SharedStore.defaults.set(3, forKey: "widgetLines")
            SharedStore.defaults.set(true, forKey: "widgetShowsHeader")
            #expect(SharedStore.widgetStyle.lines == 3 && SharedStore.widgetStyle.lineCount == 2)
        }
    }
}

// MARK: - Station and line issues

/// The owner's rule (2026-12-03): "if my station is closed, then the warning should be
/// on the from station. If the entire line is suspended, then it should be on that line,
/// or just put Suspended on the times." Each case on all three shapes, from real issues
/// through `BoardPlan.apply(issues:)`.
@Suite("Station and line issues on every shape")
struct StationAndLineIssueTests {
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

    private func board(_ issues: [PathGlance.Issue], style: WidgetStyle = WidgetStyle()) -> Board {
        var plan = BoardPlan(station: .journalSquare, schedule: Fixture.schedule, now: now)
        plan.style = style
        plan.apply(issues: issues, muted: [])
        return plan.board(at: now)
    }

    private var hidden: WidgetStyle { WidgetStyle(showsHeader: false) }
    private func signs(_ board: Board, showsStation: Bool) -> [DelayLevel] { board.signs(
        for: board.lines,
        showsStation: showsStation
    ) }
    private func round(
        _ board: Board,
        _ look: RoundLook = RoundLook(),
        line: Station? = nil
    ) -> RoundFace? {
        RoundFace.make(
            board: board,
            look: look,
            line: line,
            now: now
        )
    }
    private func inline(
        _ board: Board,
        _ look: InlineLook = InlineLook(),
        line: Station? = nil
    ) -> InlineFace? {
        InlineFace.make(
            board: board,
            look: look,
            line: line,
            now: now
        )
    }
    private var twoRound: RoundLook { RoundLook(showsFrom: false, lines: 2) }
    private var twoInline: InlineLook { InlineLook(showsFrom: false, showsMinutes: true, lines: 2) }

    private var stationClosed: PathGlance.Issue { issue(
        "Journal Square station is closed due to police activity."
    ) }
    private var stationBypassed: PathGlance.Issue { issue(
        "Trains are bypassing Journal Square due to police activity."
    ) }
    private var lineDelay: PathGlance.Issue { issue(
        "JSQ-33 delayed. Dispatch has reported a signal problem.",
        kind: .delay,
        lines: ["JSQ-33"]
    ) }
    private var suspended33: PathGlance.Issue { issue(
        "JSQ-33 service is suspended.",
        kind: .suspension,
        lines: ["JSQ-33"]
    ) }
    private var suspendedWTC: PathGlance.Issue { issue(
        "NWK-WTC service is suspended.",
        kind: .suspension,
        lines: ["NWK-WTC"]
    ) }

    // 1. The station is closed.

    @Test func stationClosedWithTheStationRowShown() {
        for issue in [stationClosed, stationBypassed] {
            let board = board([issue])
            // Rectangle: the sign is left of From, and on no line.
            #expect(
                board.stationSign != .none && signs(board, showsStation: true) == [.none, .none]
            )
            #expect(board.lines.allSatisfy { $0.status == nil })
            // Round and Inline have one place for a sign: it shows there, on every line followed.
            #expect(
                round(board)?.sign == board.stationSign && round(
                    board,
                    line: .worldTradeCenter
                )?.sign == board.stationSign
            )
            #expect(round(board, twoRound)?.sign == board.stationSign)
            #expect(
                inline(board)?.symbol == board.stationSign.symbolName && inline(board, line: .worldTradeCenter)?.symbol == board.stationSign.symbolName
            )
            #expect(inline(board, twoInline)?.symbol == board.stationSign.symbolName)
        }
    }

    /// The owner's rule (2026-12-03): a station said to be closed gets the filled sign at
    /// From, as one that trains bypass does. (Until then "closed" was not in the list of
    /// big words and it got the outline sign.)
    @Test func aStationSaidToBeClosedOrBypassedGetsTheFilledSign() {
        #expect(board([stationClosed]).stationSign == .major)
        #expect(board([stationBypassed]).stationSign == .major)
        // A closed entrance or elevator at the station is still a small issue.
        #expect(
            board(
                [issue("The Journal Square elevator is closed for repairs.")]
            ).stationSign == .minor
        )
    }

    /// The owner's rule (2026-12-03): with their own station closed, the other lines KEEP
    /// showing their times ("I want to see what else I could take"), with the filled sign
    /// at From. Nothing reads Suspended, on any shape.
    @Test func withTheStationClosedEveryLineKeepsItsTimes() throws {
        let board = board([stationClosed])
        #expect(board.stationSign == .major)
        #expect(
            board.lines.count == 2 && board.lines.allSatisfy { $0.status == nil && !$0.times.isEmpty }
        )
        #expect(board.lines.allSatisfy { !$0.text.contains("Suspended") })
        #expect(
            signs(board, showsStation: true) == [.none, .none],
            "The sign is at From, not on a line"
        )
        // Station row hidden: the lines still show their times, the sign left of the first.
        let headless = self.board([stationClosed], style: hidden)
        #expect(
            headless.lines.allSatisfy { !$0.times.isEmpty } && signs(
                headless,
                showsStation: false
            ) == [.major, .none]
        )
        // Three lines too.
        let three = self.board([stationClosed], style: WidgetStyle(showsHeader: false, lines: 3))
        #expect(three.lines.allSatisfy { !$0.times.isEmpty && $0.status == nil })
        // Round: the wait as usual under the filled sign, on either line and with two lines.
        for line in [Station.thirtyThirdStreet, .worldTradeCenter] {
            let face = try #require(round(board, line: line))
            #expect(face.sign == .major && !face.isSuspended && face.value.first?.isNumber == true)
            let text = try #require(inline(board, line: line))
            #expect(
                text.symbol == WarningSign.big && text.candidates.allSatisfy { !$0.contains(
                    "Suspended"
                ) }
            )
            #expect(text.candidates.first?.contains(":") == true, "Clock times, as set")
        }
        let two = try #require(round(board, twoRound))
        #expect(
            two.pairs.count == 2 && two.sign == .major && two.pairs.allSatisfy { $0.value != "Susp." }
        )
        let both = try #require(inline(board, twoInline))
        #expect(
            both.leading >= 1 && both.symbol == WarningSign.big && both.candidates.first?.contains("Susp") == false
        )
    }

    @Test func stationClosedWithTheStationRowHidden() {
        let board = board([stationBypassed], style: hidden)
        // Rectangle: with no From row it goes left of the first line, and only there.
        #expect(signs(board, showsStation: false) == [.major, .none])
        // With one line filling the room, on its first row only.
        let one = self.board([stationBypassed], style: WidgetStyle(showsHeader: false, lines: 1))
        #expect(signs(one, showsStation: false) == [.major, .none, .none])
        // Round and Inline with their station hidden still show it: it is their only sign.
        #expect(round(board, RoundLook(showsFrom: false))?.sign == .major)
        #expect(inline(board, InlineLook(showsFrom: false))?.symbol == WarningSign.big)
    }

    // 2. The line's last stop is closed.

    /// PATH's alerts have no field for where they apply; the widget reads what the text
    /// names. An alert that names only the station at the far end of the line names a
    /// stop this station's 33rd trains call at, so that line gets the sign and the
    /// station you leave from gets none (the owner, 2026-12-11: an issue down the line
    /// is that line's warning). Until then the widgets showed nothing for it.
    @Test func theLinesLastStopClosed() {
        let onlyTheStop = board([issue("33rd Street station is closed due to a water main break.")])
        #expect(
            onlyTheStop.stationSign == .none && signs(
                onlyTheStop,
                showsStation: true
            ) == [.major, .none]
        )
        #expect(
            round(onlyTheStop)?.sign == .major && inline(onlyTheStop)?.symbol == WarningSign.big,
            "They follow the 33rd line"
        )

        let withTheLine = board(
            [issue("JSQ-33 trains are terminating at 23rd Street. 33rd Street station is closed.")]
        )
        // The sign is the filled one: the text says a station is closed. The line keeps its times.
        #expect(
            withTheLine.stationSign == .none && signs(
                withTheLine,
                showsStation: true
            ) == [.major, .none]
        )
        #expect(withTheLine.lines[0].status == nil && !withTheLine.lines[0].times.isEmpty)
        #expect(
            signs(
                board(
                    [issue(
                        "JSQ-33 trains are terminating at 23rd Street. 33rd Street station is closed."
                    )],
                    style: hidden
                ),
                showsStation: false
            ) == [.major, .none]
        )
        #expect(
            round(withTheLine)?.sign == .major && round(
                withTheLine,
                line: .worldTradeCenter
            )?.sign == DelayLevel.none
        )
        #expect(
            inline(withTheLine)?.symbol == WarningSign.big && inline(
                withTheLine,
                line: .worldTradeCenter
            )?.symbol == nil
        )
        // Two lines in view: one sign on the circle; on Inline, each line's own in front of it (2026-12-10).
        #expect(round(withTheLine, twoRound, line: .worldTradeCenter)?.sign == .major)
        #expect(inline(withTheLine, twoInline, line: .worldTradeCenter)?.symbol == nil)
        #expect(
            inline(withTheLine, twoInline, line: .worldTradeCenter)?.middleSymbol == WarningSign.big
        )
        // A line issue that closes nothing is the outline sign, left of that line only.
        let small = board([lineDelay])
        #expect(
            signs(small, showsStation: true) == [.minor, .none] && round(small)?.sign == .minor && inline(small)?.symbol == WarningSign.small
        )
    }

    // 3. Both at once.

    @Test func aStationIssueAndALineIssueTogether() {
        let shown = board([stationBypassed, lineDelay])
        // Rectangle: both signs, each in its place.
        #expect(shown.stationSign == .major && signs(shown, showsStation: true) == [.minor, .none])
        // Station row hidden: they share the first line's place, and the heavier shows.
        #expect(
            signs(
                board([stationBypassed, lineDelay], style: hidden),
                showsStation: false
            ) == [.major, .none]
        )
        #expect(
            signs(
                board([stationClosed, lineDelay], style: hidden),
                showsStation: false
            ) == [.major, .none]
        )
        // Round and Inline: one sign, the heavier of the two.
        #expect(round(shown)?.sign == .major && inline(shown)?.symbol == WarningSign.big)
        // A small station issue with a big line issue: each keeps its own weight in its place.
        let elevator = issue("The Journal Square elevator is closed for repairs.")
        let light = board([elevator, issue("JSQ-33 is single-tracking.")])
        #expect(light.stationSign == .minor && signs(light, showsStation: true) == [.major, .none])
        #expect(round(light)?.sign == .major && inline(light)?.symbol == WarningSign.big)
        // Following the other line, only the station's.
        #expect(
            round(light, line: .worldTradeCenter)?.sign == .minor && inline(light, line: .worldTradeCenter)?.symbol == WarningSign.small
        )
    }

    // 4. A whole line suspended.

    @Test func aWholeLineSuspended() {
        let board = board([suspended33])
        // Rectangle: the word where the times would be, and no sign on that row or at From.
        #expect(board.lines.map(\.text).first == "33rd Suspended" && board.lines[1].status == nil)
        #expect(board.stationSign == .none && signs(board, showsStation: true) == [.none, .none])
        #expect(
            signs(self.board([suspended33], style: hidden), showsStation: false) == [.none, .none]
        )
        // Round: the filled sign, the line's name, the word; the same with the station on or off.
        for look in [RoundLook(), RoundLook(showsFrom: false), RoundLook(showsFrom: false, lineBelow: true), RoundLook(showsMinutes: false, showsArrival: true)] {
            let face = round(board, look)
            #expect(
                face?.parts == ["33rd", "Suspended"] && face?.sign == .major && face?.isSuspended == true
            )
        }
        // Following the other line: its trains, and no sign for a line that is not in the circle.
        #expect(
            round(board, line: .worldTradeCenter)?.sign == DelayLevel.none && round(board, line: .worldTradeCenter)?.isSuspended == false
        )
        // Two lines in the circle with the second one suspended: the short word beside its name.
        let two = round(board, twoRound, line: .worldTradeCenter)
        #expect(
            two?.pairs.map(\.label) == ["WTC", "33rd"] && two?.pairs.last?.value == "Susp." && two?.sign == .major
        )
        // Inline: the word after the line, behind the filled sign.
        #expect(
            inline(board)?.candidates == ["JSQ → 33rd Suspended"] && inline(board)?.symbol == WarningSign.big
        )
        #expect(inline(board, InlineLook(showsFrom: false))?.candidates == ["33rd Suspended"])
        #expect(inline(board, line: .worldTradeCenter)?.symbol == nil)
        let both = inline(board, twoInline, line: .worldTradeCenter)
        #expect(
            both?.candidates.first?.hasSuffix("· 33rd Susp.") == true && both?.middleSymbol == WarningSign.big && both?.symbol == nil
        )
    }

    // 5. The station closed and a line suspended.

    @Test func theStationClosedAndALineSuspended() {
        let shown = board([stationBypassed, suspended33])
        // Rectangle: the station's sign left of From, the word on the line, no sign on a line.
        #expect(shown.stationSign == .major && shown.lines[0].text == "33rd Suspended")
        #expect(signs(shown, showsStation: true) == [.none, .none])
        // Station row hidden: a suspended line carries no sign, so the station's goes to the next line.
        #expect(
            signs(
                board([stationBypassed, suspended33], style: hidden),
                showsStation: false
            ) == [.none, .major]
        )
        // Round: the suspended line reads as suspended; the other line carries the station's sign.
        #expect(round(shown)?.parts == ["33rd", "Suspended"] && round(shown)?.sign == .major)
        let other = round(shown, line: .worldTradeCenter)
        #expect(other?.sign == .major && other?.isSuspended == false && other?.top == "JSQ")
        // Inline the same.
        #expect(
            inline(shown)?.candidates == ["JSQ → 33rd Suspended"] && inline(shown)?.symbol == WarningSign.big
        )
        #expect(inline(shown, line: .worldTradeCenter)?.symbol == WarningSign.big)
        #expect(
            inline(shown, line: .worldTradeCenter)?.candidates.first?.contains("Suspended") == false
        )
    }

    // 6. Every line suspended.

    @Test func everyLineSuspended() {
        let board = board([suspended33, suspendedWTC])
        // Rectangle: every row says so, and none has a sign.
        #expect(board.lines.map(\.text) == ["33rd Suspended", "WTC Suspended"])
        #expect(board.stationSign == .none && signs(board, showsStation: true) == [.none, .none])
        #expect(
            signs(
                self.board([suspended33, suspendedWTC], style: hidden),
                showsStation: false
            ) == [.none, .none]
        )
        // One issue that names no line as its own is about all of PATH: the station gets the
        // sign too, and each line still needs PATH to list it before it reads Suspended.
        let all = self.board(
            [issue(
                "All PATH service is suspended.",
                kind: .suspension,
                lines: ["JSQ-33", "NWK-WTC", "HOB-33", "HOB-WTC"]
            )]
        )
        #expect(all.lines.map(\.text) == ["33rd Suspended", "WTC Suspended"])
        // Round and Inline: the followed line, suspended, whichever it is; never two rows of it.
        for line in [Station.thirtyThirdStreet, .worldTradeCenter] {
            #expect(
                round(
                    board,
                    line: line
                )?.isSuspended == true && round(board, line: line)?.sign == .major
            )
            #expect(round(board, twoRound, line: line)?.pairs.isEmpty == true)
            #expect(
                inline(board, line: line)?.candidates.count == 1 && inline(board, line: line)?.symbol == WarningSign.big
            )
            #expect(
                inline(
                    board,
                    twoInline,
                    line: line
                )?.candidates.first?.hasSuffix("Suspended") == true
            )
        }
    }

    /// With every line suspended and the station row hidden, a sign about the station has
    /// no line left to stand on, and the Rectangle shows none for it. Reported to the
    /// owner on 2026-12-03, not changed.
    @Test func everyLineSuspendedWithTheStationRowHiddenLeavesTheStationsSignNowhere() {
        let board = board([stationBypassed, suspended33, suspendedWTC], style: hidden)
        #expect(board.stationSign == .major)
        #expect(signs(board, showsStation: false) == [.none, .none])
        // With the row shown it is where it belongs.
        #expect(self.board([stationBypassed, suspended33, suspendedWTC]).stationSign == .major)
    }

    /// A live train on the line outweighs the alert: the times show, with the filled sign.
    @Test func aLiveTrainOnASuspendedLineShowsItsTimes() {
        var plan = BoardPlan(station: .journalSquare, schedule: Fixture.schedule, now: now)
        plan.apply(
            realtime: [Fixture.arrival(
                .journalSquare,
                "33rd Street",
                at: now.addingTimeInterval(9 * 60)
            )],
            now: now
        )
        plan.apply(issues: [suspended33], muted: [])
        let board = plan.board(at: now)
        #expect(board.lines[0].status == nil && !board.lines[0].text.contains("Suspended"))
        #expect(signs(board, showsStation: true).first == .major)
        #expect(round(board)?.isSuspended == false && round(board)?.sign == .major)
        #expect(inline(board)?.symbol == WarningSign.big)
    }

    /// Muting a kind takes its signs and its word off every shape.
    @Test func mutedIssuesChangeNothingOnAnyShape() {
        var plan = BoardPlan(station: .journalSquare, schedule: Fixture.schedule, now: now)
        // (A big notice, such as trains bypassing the station, is never muted with the
        // small ones: `MuteLimitTests`.)
        plan.apply(issues: [suspended33, lineDelay], muted: [.other, .suspension, .delay])
        let board = plan.board(at: now)
        #expect(
            board.stationSign == .none && signs(
                board,
                showsStation: true
            ) == [.none, .none] && board.lines[0].status == nil
        )
        #expect(round(board)?.sign == DelayLevel.none && inline(board)?.symbol == nil)
    }
}

/// The Inline preview on the sample and on this phone's trains takes its settings the
/// same way: both boards go through `InlineFace.make` with the same look, and the sample's
/// times are counted from a moment, not written out (the owner, 2026-12-14).
@Suite("Inline: the sample and the live preview read alike")
struct InlineSampleAndLiveTests {
    /// A weekday morning, both boards counted from it.
    private let now = SampleBoard.moment(Fixture.date("2026-11-24 09:16").addingTimeInterval(30))

    /// The line's shape: every run of digits one mark, so two lines that differ only in
    /// their times read the same.
    private func shape(_ text: String) -> String {
        text.replacingOccurrences(of: "[0-9]+", with: "#", options: .regularExpression)
    }

    private func faces(_ look: InlineLook) -> (sample: InlineFace?, live: InlineFace?) {
        let sample = SampleBoard.board(style: look.boardStyle, now: now)
        var plan = BoardPlan(
            station: .journalSquare,
            targets: [.thirtyThirdStreet, .worldTradeCenter],
            schedule: Fixture.schedule,
            now: now
        )
        plan.style = look.boardStyle
        let live = plan.board(at: now)
        return (InlineFace.make(
            board: sample,
            look: look,
            line: nil,
            now: now
        ), InlineFace.make(
            board: live,
            look: look,
            line: nil,
            now: now
        ))
    }

    /// Each setting of the Inline widget, alone and with the others it goes with.
    static let looks: [String: InlineLook] = {
        var looks: [String: InlineLook] = ["default": InlineLook()]
        var look = InlineLook(); look.showsMinutes = true; looks["minutes"] = look
        look = InlineLook(); look.showsMinutes = true; look.showsUnits = false; looks["bare minutes"] = look
        look = InlineLook(); look.showsMinutes = true; look.unitStyle = .short; looks["short units"] = look
        look = InlineLook(); look.showsMinutes = true; look.showsRide = true; looks["ride"] = look
        look = InlineLook(); look.showsPeriod = true; looks["AM and PM"] = look
        look = InlineLook(); look.showArrival = true; looks["arrival"] = look
        look = InlineLook(); look.timeFormat = .short; look.maxTrains = 4; looks["compact, four trains"] = look
        look = InlineLook(); look.maxTrains = 1; looks["one train"] = look
        look = InlineLook(); look.skipNext = true; looks["skip the next"] = look
        look = InlineLook(); look.showsFrom = false; looks["no from"] = look
        look = InlineLook(); look.lines = 2; looks["two lines"] = look
        return looks
    }()

    @Test(arguments: InlineSampleAndLiveTests.looks.keys.sorted())
    func bothPreviewsMakeTheSameShapeOfLineForTheSameSettings(name: String) throws {
        let look = try #require(InlineSampleAndLiveTests.looks[name])
        let (sample, live) = faces(look)
        let made = try #require(sample), real = try #require(live)
        #expect(
            made.candidates.map(shape) == real.candidates.map(shape),
            "\(name): \(made.candidates) against \(real.candidates)"
        )
        #expect(made.leading == real.leading)
    }

    @Test func theSamplesTimesAreCountedFromTheMomentItIsDrawnFor() {
        let later = now.addingTimeInterval(3 * 3600)
        let first = SampleBoard.board(style: InlineLook().boardStyle, now: now), second = SampleBoard.board(style: InlineLook().boardStyle, now: later)
        #expect(
            first.rows[0].times[0] == now.addingTimeInterval(4 * 60),
            "The first train 4 minutes on"
        )
        #expect(second.rows[0].times[0] == later.addingTimeInterval(4 * 60))
        #expect(
            SampleBoard.moment(
                Fixture.date("2026-11-24 09:16").addingTimeInterval(30)
            ) == Fixture.date("2026-11-24 09:16")
        )
    }
}
