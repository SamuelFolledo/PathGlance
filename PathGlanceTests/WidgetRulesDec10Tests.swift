import Foundation
import Testing
@testable import PathGlance

/// The owner's Widget tab feedback of 2026-12-10: presets in order and all different,
/// every preset showing trains, Inline's Packed naming both lines, the Inline sign beside
/// its own line, the hour never lost in compact text, options under an unchosen parent
/// ignored, and the dependent-row rule.
@Suite("Widget rules of 2026-12-10")
struct WidgetRulesDec10Tests {
    private let now = SampleBoard.now

    private func inline(_ id: String) throws -> InlineLook {
        try #require(InlinePreset.builtIn.first { $0.id == id }).look
    }

    private func face(
        _ look: InlineLook,
        board: Board? = nil,
        line: Station? = nil
    ) -> InlineFace? {
        InlineFace.make(
            board: board ?? SampleBoard.board(style: look.boardStyle),
            look: look,
            line: line,
            now: now
        )
    }

    private func rectangleText(_ look: WidgetLook) -> [String] {
        SampleBoard.board(style: look.style).lines(perLine: look.style.maxTimes).map(\.text)
    }

    // MARK: Order

    @Test func everyShapeOffersDefaultFirstThenAToZ() {
        func check(_ names: [String], _ ids: [String]) {
            #expect(ids.first == "default")
            let rest = Array(names.dropFirst())
            #expect(
                rest == rest.sorted { $0.localizedStandardCompare($1) == .orderedAscending },
                "\(rest)"
            )
        }
        check(WidgetPreset.builtIn.map(\.name), WidgetPreset.builtIn.map(\.id))
        check(RoundPreset.builtIn.map(\.name), RoundPreset.builtIn.map(\.id))
        check(InlinePreset.builtIn.map(\.name), InlinePreset.builtIn.map(\.id))
    }

    @Test func theOrderRuleItself() {
        struct P { let id: String; let name: String }
        let ordered = PresetOrder.ordered(
            [P(id: "z", name: "Zed"), P(id: "default", name: "Default"), P(id: "a", name: "apple")],
            id: \.id,
            name: \.name
        )
        #expect(ordered.map(\.id) == ["default", "a", "z"])
    }

    // MARK: No two alike

    @Test func noTwoPresetsAreAlike() {
        // Rectangle: the font and the lines drawn together.
        let rectangles = WidgetPreset.builtIn.map { "\($0.look.font)|\($0.look.style.density)|\($0.look.style.boldTimes)|\(rectangleText($0.look))|\($0.look.style.showsHeader)" }
        #expect(Set(rectangles).count == rectangles.count, "\(rectangles)")
        #expect(Set(WidgetPreset.builtIn.map(\.look)).count == WidgetPreset.builtIn.count)
        // Round: what the circle says and how.
        let rounds = RoundPreset.builtIn.map { preset -> String in
            let made = RoundFace.make(
                board: SampleBoard.board(style: preset.look.boardStyle),
                look: preset.look,
                line: nil,
                now: now
            )
            return "\(preset.look.font)|\(preset.look.showsCircle)|\(preset.look.lineBelow)|\(String(describing: made))"
        }
        #expect(Set(rounds).count == rounds.count)
        // Inline: the line itself, iOS setting the font.
        let inlines = InlinePreset.builtIn.map { face($0.look)?.candidates ?? [] }
        #expect(Set(inlines).count == inlines.count, "\(inlines)")
    }

    // MARK: Every preset shows trains

    @Test func everyPresetOnEveryShapeShowsTrains() {
        for preset in WidgetPreset.builtIn {
            let text = rectangleText(preset.look)
            #expect(
                !text.isEmpty && text.allSatisfy { line in line.contains { $0.isNumber } },
                "\(preset.name): \(text)"
            )
        }
        for preset in RoundPreset.builtIn {
            let made = RoundFace.make(
                board: SampleBoard.board(style: preset.look.boardStyle),
                look: preset.look,
                line: nil,
                now: now
            )
            let said = made.map { "\($0.value)\($0.parts.joined())" } ?? ""
            #expect(said.contains { $0.isNumber }, "\(preset.name): \(said)")
        }
        for preset in InlinePreset.builtIn {
            #expect(
                face(preset.look)?.candidates.first?.contains { $0.isNumber } == true,
                "\(preset.name)"
            )
        }
    }

    // MARK: Inline Packed

    @Test func packedNamesBothLinesWithAsManyTrainsAsFit() throws {
        let look = try inline("packed")
        #expect(look.lines == 2)
        let made = try #require(face(look))
        // Both lines first, the most trains each, then fewer; the followed line alone last.
        #expect(made.leading >= 2)
        #expect(made.candidates.first?.contains(" · WTC ") == true)
        #expect(made.candidates.first == "33rd 9:20 :30 :40 :50 · WTC 9:23 :33 :43 :53")
        #expect(made.candidates[made.leading - 1] == "33rd 9:20 · WTC 9:23")
        // Lines before trains: every two-line form is tried before the line alone.
        #expect(made.candidates.dropFirst(made.leading).allSatisfy { !$0.contains("·") })
        // On a real phone's room at least one two-line form fits.
        #expect(
            InlineRoom.showsBothLines(made, date: now) || InlineRoom.width(
                of: made.candidates[made.leading - 1]
            ) > 0
        )
    }

    @Test func twoLinesKeepsOneTrainEach() throws {
        let made = try #require(face(try inline("bothlines")))
        #expect(made.leading == 1 && made.candidates.first == "33rd 4m · WTC 7m")
    }

    // MARK: The Inline sign beside its own line

    private func board(firstDelay: DelayLevel = .none, secondDelay: DelayLevel = .none) -> Board {
        var board = SampleBoard.board(style: InlineLook().boardStyle)
        board.rows[0].delay = firstDelay
        board.rows[1].delay = secondDelay
        return board
    }

    @Test func theSecondLinesSignStandsInFrontOfIt() throws {
        let look = try inline("packed")
        let made = try #require(face(look, board: board(secondDelay: .minor)))
        #expect(made.symbol == nil, "Nothing leads: 33rd has no issue")
        #expect(made.middleSymbol == WarningSign.small)
        #expect(made.middleSymbol(at: 0) == WarningSign.small && made.leadSymbol(at: 0) == nil)
        let split = try #require(made.split(at: 0))
        #expect(split.before.hasSuffix(" · ") && split.after.hasPrefix("WTC "))
        // The line alone (the followed one, 33rd) carries no sign.
        #expect(
            made.leadSymbol(at: made.leading) == nil && made.middleSymbol(at: made.leading) == nil
        )
    }

    @Test func theFirstLinesSignLeads() throws {
        let made = try #require(face(try inline("packed"), board: board(firstDelay: .major)))
        #expect(made.symbol == WarningSign.big && made.middleSymbol == nil)
        #expect(
            made.leadSymbol(at: made.leading) == WarningSign.big,
            "The line alone keeps its own sign"
        )
    }

    @Test func bothLinesEachKeepTheirOwnSign() throws {
        let made = try #require(
            face(try inline("packed"), board: board(firstDelay: .minor, secondDelay: .major))
        )
        #expect(made.symbol == WarningSign.small && made.middleSymbol == WarningSign.big)
        #expect(made.spokenSign == DelayLevel.major.spoken)
    }

    @Test func aStationSignLeadsAndCoversTheSecondLine() throws {
        var station = board(secondDelay: .minor)
        station.stationSign = .major
        let made = try #require(face(try inline("packed"), board: station))
        #expect(made.symbol == WarningSign.big && made.middleSymbol == nil)
    }

    @Test func signOffMeansNoSignAnywhere() throws {
        var look = try inline("packed")
        look.showsIssueMark = false
        let made = try #require(face(look, board: board(firstDelay: .major, secondDelay: .major)))
        #expect(made.symbol == nil && made.middleSymbol == nil && made.fallbackSymbol == nil)
    }

    @Test func theRoomCountsBothSigns() throws {
        let made = try #require(
            face(try inline("packed"), board: board(firstDelay: .minor, secondDelay: .minor))
        )
        #expect(
            InlineRoom.width(of: made, at: 0) == InlineRoom.width(
                of: made.candidates[0]
            ) + 2 * InlineRoom.symbolWidth
        )
    }

    // MARK: Compact text never loses the hour

    @Test func theHourIsDroppedOnlyForTheSameHour() {
        let calendar = PathTime.calendar
        let base = calendar.date(
            from: DateComponents(
                year: 2026,
                month: 12,
                day: 10,
                hour: 0,
                minute: 39
            )
        )!
        let late = [base, base.addingTimeInterval(40 * 60)]   // 12:39, 1:19
        #expect(CompactTimes.string(late, format: .short) == "12:39 1:19")
        let morning = calendar.date(
            from: DateComponents(
                year: 2026,
                month: 12,
                day: 10,
                hour: 1,
                minute: 50
            )
        )!
        let afternoon = morning.addingTimeInterval(12 * 3600 + 15 * 60)   // 1:50 AM, 2:05 PM
        #expect(
            CompactTimes.string(
                [morning, morning.addingTimeInterval(12 * 3600)],
                format: .short
            ) == "1:50 1:50",
            "12 hours apart keeps the hour"
        )
        #expect(CompactTimes.string([morning, afternoon], format: .short) == "1:50 2:05")
        #expect(
            CompactTimes.string(
                [base, base.addingTimeInterval(10 * 60)],
                format: .short
            ) == "12:39 :49"
        )
    }

    // MARK: Options under the radio not chosen are ignored

    @Test func minutesOptionsAreIgnoredWithClockTimes() throws {
        for preset in InlinePreset.builtIn where !preset.look.showsMinutes {
            var other = preset.look
            other.showsUnits.toggle()
            other.unitStyle = other.unitStyle == .long ? .short : .long
            other.showsRide.toggle()
            #expect(face(other)?.candidates == face(preset.look)?.candidates, "\(preset.name)")
        }
        for preset in WidgetPreset.builtIn where !preset.look.style.showsMinutes {
            var other = preset.look
            other.style.showsUnits.toggle()
            other.style.unitStyle = other.style.unitStyle == .long ? .short : .long
            other.style.showsRide.toggle()
            #expect(rectangleText(other) == rectangleText(preset.look), "\(preset.name)")
        }
    }

    @Test func clockOptionsAreIgnoredWithMinutes() throws {
        for preset in InlinePreset.builtIn where preset.look.showsMinutes {
            var other = preset.look
            other.showsPeriod.toggle()
            other.showArrival.toggle()
            #expect(face(other)?.candidates == face(preset.look)?.candidates, "\(preset.name)")
        }
        for preset in WidgetPreset.builtIn where preset.look.style.showsMinutes {
            var other = preset.look
            other.style.showsPeriod.toggle()
            other.style.periodOnEvery.toggle()
            other.style.showArrival.toggle()
            #expect(rectangleText(other) == rectangleText(preset.look), "\(preset.name)")
        }
    }

    @Test func everyTimeWaitsForAMAndPM() {
        var style = WidgetStyle(showsPeriod: false)
        let plain = SampleBoard.board(style: style).lines(perLine: 2).map(\.text)
        style.periodOnEvery = true
        #expect(
            SampleBoard.board(style: style).lines(perLine: 2).map(\.text) == plain,
            "After every time means nothing while AM and PM are off"
        )
    }

    // MARK: The dependent-row rule

    @Test func aRowUnderAnOffParentIsDisabledUnlessItMayTurnTheParentOn() {
        #expect(DependentRule.tap(sectionOff: false, canTurnSectionOn: false) == .own)
        #expect(DependentRule.tap(sectionOff: false, canTurnSectionOn: true) == .own)
        #expect(DependentRule.tap(sectionOff: true, canTurnSectionOn: false) == .ignored)
        #expect(DependentRule.tap(sectionOff: true, canTurnSectionOn: true) == .parentFirst)
        #expect(DependentRule.looksDisabled(sectionOff: true, canTurnSectionOn: false))
        #expect(
            !DependentRule.looksDisabled(sectionOff: true, canTurnSectionOn: true),
            "Usable rows do not look disabled"
        )
        #expect(!DependentRule.looksDisabled(sectionOff: false, canTurnSectionOn: false))
        // After the parent is turned on, the row is turned on, never off.
        #expect(DependentRule.runsOwnAfterParent(rowIsOn: false))
        #expect(!DependentRule.runsOwnAfterParent(rowIsOn: true))
    }

    // MARK: Fitting the Rectangle

    @Test func moreTrainsAreTriedSmallerBeforeOneIsDropped() {
        let tries = BoardFit.tries(counts: [3, 2, 1])
        #expect(tries.map(\.count) == [3, 3, 2, 2, 1])
        #expect(tries.map(\.isShrunk) == [false, true, false, true, false])
        #expect(tries.allSatisfy { BoardFit(key: $0.key) == $0 })
        #expect(
            BoardFit(
                count: 3,
                isShrunk: true
            ).scale == BoardFit.shrunk && BoardFit.shrunk < 1 && BoardFit.shrunk > 0.8
        )
    }

    // MARK: The stops sheet

    @Test func aFavoriteStopsTimeReadsAsTheEndsDo() {
        #expect(TrainStops.timeStandsOut(isEnd: true, isFavorite: false))
        #expect(TrainStops.timeStandsOut(isEnd: false, isFavorite: true))
        #expect(!TrainStops.timeStandsOut(isEnd: false, isFavorite: false))
    }
}
