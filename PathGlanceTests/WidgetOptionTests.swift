import Foundation
import SwiftUI
import Testing
@testable import PathGlance

@Suite("How a wait is written")
struct WaitFormatTests {
    @Test func theUnitsFollowTheChoice() {
        #expect(WaitFormat(shows: true, units: .long) == .long)
        #expect(WaitFormat(shows: true, units: .short) == .short)
        #expect(
            WaitFormat(shows: false, units: .long) == .bare && WaitFormat(
                shows: false,
                units: .short
            ) == .bare
        )
        #expect(WaitUnits.long.name == "hr min" && WaitUnits.short.name == "h m")
    }

    @Test func oneWaitInEveryForm() {
        #expect(CompactTimes.wait(59) == "Now" && CompactTimes.wait(59, format: .bare) == "Now")
        #expect(CompactTimes.wait(4 * 60 + 30) == "4 min")
        #expect(CompactTimes.wait(4 * 60, format: .short) == "4m")
        #expect(CompactTimes.wait(4 * 60, format: .bare) == "4")
        // From an hour on it is hours and minutes, never a clock time.
        #expect(CompactTimes.wait(65 * 60) == "1 hr 5 min")
        #expect(CompactTimes.wait(65 * 60, format: .short) == "1h 5m")
        #expect(CompactTimes.wait(65 * 60, format: .bare) == "65")
        #expect(
            CompactTimes.duration(60) == "1 hr" && CompactTimes.duration(
                120,
                format: .short
            ) == "2h"
        )
        #expect(CompactTimes.duration(0) == "0 min")
    }

    @Test func theRideTimeIsSaidTheSameWay() {
        #expect(CompactTimes.duration(65) == "1 hr 5 min")
    }
}

@Suite("Units, ride time and AM/PM on each shape")
struct ShapeOptionTests {
    private let now = Fixture.date("2026-11-24 07:01")

    private func rectangle(_ change: (inout WidgetStyle) -> Void) -> BoardLine {
        var style = WidgetStyle()
        style.showsMinutes = true
        change(&style)
        var plan = BoardPlan(station: .journalSquare, schedule: Fixture.schedule, now: now)
        plan.style = style
        return plan.board(at: now).lines(perLine: 2)[0]
    }

    @Test func theRectangleWritesItsUnitsAsChosen() {
        #expect(rectangle { _ in }.text == "33rd 9 min, 19")
        #expect(rectangle { $0.unitStyle = .short }.text == "33rd 9m, 19")
        #expect(rectangle { $0.showsUnits = false }.text == "33rd 9, 19")
        // The style of the units is kept while they are hidden.
        #expect(rectangle { $0.showsUnits = false; $0.unitStyle = .short }.waitFormat == .bare)
    }

    @Test func theRectangleAddsTheRideTimeOnlyWhileItCountsMinutes() {
        let ride = rectangle { $0.showsRide = true }
        #expect(ride.ride == 23, "ride is \(String(describing: ride.ride))")
        #expect(ride.text == "33rd 9 min→23 min, 19")
        #expect(rectangle { $0.showsRide = true; $0.unitStyle = .short }.text == "33rd 9m→23m, 19")
        // Clock times have the arrival time for that; the ride time is not written.
        let clock = rectangle { $0.showsRide = true; $0.showsMinutes = false }
        #expect(clock.text == "33rd 7:10, 7:20")
        #expect(rectangle { _ in }.ride == nil, "Off by default")
    }

    @Test func aLookSavedBeforeTheseOptionsReadsWithTheirDefaults() throws {
        let style = try JSONDecoder().decode(
            WidgetStyle.self,
            from: Data(#"{"showsMinutes":true}"#.utf8)
        )
        #expect(style.showsUnits && style.unitStyle == .long && !style.showsRide)
        let inline = try JSONDecoder().decode(InlineLook.self, from: Data(#"{"maxTrains":3}"#.utf8))
        #expect(
            inline.showsUnits && inline.unitStyle == .long && !inline.showsRide && !inline.showsPeriod
        )
        let round = try JSONDecoder().decode(
            RoundLook.self,
            from: Data(#"{"content":"nextTwo"}"#.utf8)
        )
        #expect(
            round.unitStyle == .long && !round.showsRide && round.maxTrains == 2 && round.trainCount == 2
        )
        #expect(round.density == .regular && !round.usesRectangleFont && !round.usesRectangleSize)
        // And each survives a round trip with everything set.
        var full = RoundLook(content: .minutes, showsFrom: false)
        full.unitStyle = .short
        full.showsRide = true
        full.maxTrains = 2
        full.density = .large
        full.usesRectangleFont = true
        full.usesRectangleSize = true
        #expect(try JSONDecoder().decode(RoundLook.self, from: JSONEncoder().encode(full)) == full)
    }

    private func inlineBoard(_ look: InlineLook) -> Board {
        var plan = BoardPlan(station: .journalSquare, schedule: Fixture.schedule, now: now)
        plan.style = look.boardStyle
        return plan.board(at: now)
    }

    private func inlineText(_ look: InlineLook) throws -> String {
        try #require(
            InlineFace.make(
                board: inlineBoard(look),
                look: look,
                line: nil,
                now: now
            )?.candidates.first
        )
    }

    @Test func theInlineLineFollowsEveryOption() throws {
        #expect(try inlineText(InlineLook()) == "JSQ → 33rd 7:10, 7:20")
        #expect(try inlineText(InlineLook(showsPeriod: true)) == "JSQ → 33rd 7:10, 7:20 AM")
        #expect(try inlineText(InlineLook(timeFormat: .short)) == "JSQ → 33rd 7:10 :20")
        #expect(try inlineText(InlineLook(showArrival: true)) == "JSQ → 33rd 7:10 → 7:33, 7:20")
        #expect(
            try inlineText(
                InlineLook(showArrival: true, showsPeriod: true)
            ) == "JSQ → 33rd 7:10 → 7:33, 7:20 AM"
        )
        #expect(try inlineText(InlineLook(showsMinutes: true)) == "JSQ → 33rd in 9 min, 19")
        #expect(
            try inlineText(
                InlineLook(showsMinutes: true, unitStyle: .short)
            ) == "JSQ → 33rd in 9m, 19"
        )
        #expect(
            try inlineText(
                InlineLook(showsMinutes: true, showsUnits: false)
            ) == "JSQ → 33rd in 9, 19"
        )
        #expect(
            try inlineText(
                InlineLook(showsMinutes: true, showsRide: true)
            ) == "JSQ → 33rd in 9 min → 23 min, 19"
        )
        // The ride time belongs to minutes; with clock times the look does not ask the board for it.
        #expect(!InlineLook(showsRide: true).boardStyle.showsRide)
        #expect(try inlineText(InlineLook(showsRide: true)) == "JSQ → 33rd 7:10, 7:20")
        #expect(
            try inlineText(
                InlineLook(showsFrom: false, skipNext: true, maxTrains: 1)
            ) == "33rd 7:20"
        )
        // More than the line is ever asked to hold is capped.
        #expect(
            try #require(
                InlineFace.make(
                    board: inlineBoard(InlineLook(maxTrains: 9)),
                    look: InlineLook(maxTrains: 9),
                    line: nil,
                    now: now
                )
            ).candidates.count == InlineLook.mostTrains
        )
    }

    private func roundFace(_ look: RoundLook) throws -> RoundFace {
        var plan = BoardPlan(station: .journalSquare, schedule: Fixture.schedule, now: now)
        plan.style = look.boardStyle
        return try #require(
            RoundFace.make(
                board: plan.board(at: now),
                look: look,
                line: nil,
                now: now
            )
        )
    }

    @Test func theRoundFaceKeepsItsUnitWhereverTheStationSits() throws {
        // The station hidden: "min" has the row under the number.
        let under = try roundFace(RoundLook(showsFrom: false))
        #expect(
            under.top == "33rd" && under.value == "9" && under.bottom == "min" && under.suffix == ""
        )
        // The station shown: the line takes that row, and "min" moves beside the number.
        let beside = try roundFace(RoundLook())
        #expect(beside.top == "JSQ" && beside.bottom == "33rd" && beside.valueText == "9 min")
        // Short units always belong to the number.
        var short = RoundLook(showsFrom: false)
        short.unitStyle = .short
        #expect(try roundFace(short).valueText == "9m" && roundFace(short).bottom == "")
        #expect(try roundFace(short).spokenText == "33rd, 9 min")
        // Every preset that counts minutes says what it counts.
        for preset in RoundPreset.builtIn where preset.look.countsMinutes {
            let face = try roundFace(preset.look)
            let text = face.pairs.isEmpty ? face.valueText + " " + face.bottom : face.pairs.map(\.value).joined(separator: " ")
            #expect(text.contains("m"), "\(preset.id) reads \(text)")
        }
    }

    @Test func theRoundFaceCanNameTwoTrains() throws {
        var look = RoundLook(showsFrom: false)
        look.trains = 2
        #expect(look.maxTrains == 2)
        #expect(try roundFace(look).value == "9m, 19" && roundFace(look).bottom == "")
        // Back to one: the look is as built again.
        look.trains = 1
        #expect(look.maxTrains == 1 && look == RoundLook(showsFrom: false))
        var two = RoundLook(content: .nextTwo)
        two.trains = 1
        #expect(try roundFace(two).value == "9")
        two.trains = 2
        #expect(two == RoundLook(content: .nextTwo))
        var big = RoundLook(content: .bigNumber, showsFrom: false)
        big.trains = 2
        #expect(try roundFace(big).valueText == "9m, 19" && roundFace(big).bottom == "33rd")
    }

    @Test func theRoundRideTimeTakesTheRowUnderTheNumber() throws {
        var look = RoundLook(showsFrom: false)
        look.showsRide = true
        #expect(look.boardStyle.showsRide)
        let face = try roundFace(look)
        #expect(face.valueText == "9 min" && face.bottom == "→23m")
        #expect(face.spokenText == "33rd, 9 min, 23m to the last stop")
        // With the station shown there is no row for it, so the board is not asked.
        look.showsFrom = true
        #expect(!look.boardStyle.showsRide)
        #expect(try roundFace(look).bottom == "33rd")
    }

    @Test func theRoundArrivalSaysWhichHalfOfTheDay() throws {
        var look = RoundLook(content: .arrival, showsPeriod: true, showsMinutes: false)
        #expect(look.drawsPeriod && look.drawsArrival)
        let face = try roundFace(look)
        #expect(
            face.value == "7:10" && face.bottom == "→7:33 AM" && face.suffix == "",
            "Both in the morning share one AM"
        )
        look.showsPeriod = false
        #expect(try roundFace(look).bottom == "→7:33")
    }

    @Test func roundTakesFontAndSizeFromTheRectangleOnlyWhenTold() {
        let rectangle = WidgetLook(font: .serif, style: WidgetStyle(density: .large))
        var look = RoundLook(font: .rounded)
        #expect(look.resolved(rectangle: rectangle) == look, "Its own by default")
        look.usesRectangleFont = true
        #expect(
            look.resolved(
                rectangle: rectangle
            ).font == .serif && look.resolved(rectangle: rectangle).density == .regular
        )
        look.usesRectangleSize = true
        #expect(look.resolved(rectangle: rectangle).density == .large)
        // What it would use of its own is kept for when it is told to choose again.
        #expect(look.font == .rounded && look.density == .regular)
        #expect(
            RoundLook(density: .compact).textScale < RoundLook().textScale && RoundLook().textScale < RoundLook(density: .large).textScale
        )
        #expect(
            RoundPreset.builtIn.allSatisfy { !$0.look.usesRectangleFont && !$0.look.usesRectangleSize && $0.look.density == .regular },
            "Every preset looks as it did before the option existed"
        )
    }

    @MainActor @Test func theNewOptionsReachTheWidgetsThroughTheSharedStore() {
        StoredState.fresh {
            var style = WidgetStyle()
            style.showsUnits = false
            style.unitStyle = .short
            style.showsRide = true
            SharedStore.widgetStyle = style
            #expect(SharedStore.widgetStyle == style)
            var round = RoundLook(content: .minutes, showsFrom: false)
            round.unitStyle = .short
            round.showsRide = true
            round.maxTrains = 2
            round.density = .compact
            round.usesRectangleFont = true
            round.usesRectangleSize = true
            SharedStore.roundLook = round
            #expect(SharedStore.roundLook == round)
            round.maxTrains = 1
            round.lines = 2
            round.showsArrival = true
            round.lineBelow = true
            SharedStore.roundLook = round
            #expect(SharedStore.roundLook == round && SharedStore.roundLook.maxTrains == 1)
            let inline = InlineLook(
                showsMinutes: true,
                showsPeriod: true,
                showsUnits: false,
                unitStyle: .short,
                showsRide: true
            )
            SharedStore.inlineLook = inline
            #expect(SharedStore.inlineLook == inline)
        }
    }

    @MainActor @Test func everyInlineEditIsSentToTheWidgetOnSave() {
        StoredState.fresh {
            let model = AppModel()
            let edits: [(String, (inout InlineLook) -> Void)] = [
                ("station", { $0.showsFrom.toggle() }), ("minutes", { $0.showsMinutes.toggle() }), ("skip", { $0.skipNext.toggle() }),
                ("issue mark", { $0.showsIssueMark.toggle() }), ("arrival", { $0.showArrival.toggle() }), ("compact", { $0.timeFormat = .short }),
                ("trains", { $0.maxTrains = 4 }), ("AM/PM", { $0.showsPeriod.toggle() }), ("units", { $0.showsUnits.toggle() }),
                ("unit style", { $0.unitStyle = .short }), ("ride", { $0.showsRide.toggle() }),
            ]
            for (name, edit) in edits {
                let before = SharedStore.inlineLook
                edit(&model.inlineLook)
                #expect(model.hasUnsavedLook, "\(name) is an edit")
                #expect(SharedStore.inlineLook == before, "\(name) waits for Save")
                model.saveLook()
                #expect(
                    SharedStore.inlineLook == model.inlineLook && SharedStore.inlineLook != before,
                    "\(name) reaches the widget"
                )
            }
            // Nothing the Rectangle is set to changes what the Inline widget is sent.
            let sent = SharedStore.inlineLook
            model.look.style.showsMinutes.toggle()
            model.look.font = .serif
            model.saveLook()
            #expect(SharedStore.inlineLook == sent)
        }
    }
}

@Suite("What changed between two lines of widget text")
struct TextDiffTests {
    @Test func aLineIsCutIntoTimesWordsAndTheRest() {
        #expect(TextDiff.tokens("33rd 9:20, :40") == ["33rd", " ", "9:20", ",", " ", ":40"])
        #expect(TextDiff.tokens("7:16→7:35") == ["7:16→7:35"])
        #expect(TextDiff.tokens("") == [])
    }

    @Test func whatIsAddedAndRemovedIsFoundInReadingOrder() {
        let added = TextDiff.diff(from: "33rd 9:20, 9:40", to: "33rd 9:20, 9:40 PM")
        #expect(added.filter { $0.kind == .added }.map(\.text) == [" ", "PM"])
        #expect(!added.contains { $0.kind == .removed })
        let both = TextDiff.diff(from: "33rd 9:20, 9:40", to: "33rd 4, 24 min")
        #expect(both.first == TextDiff.Token(text: "33rd", kind: .same))
        #expect(both.filter { $0.kind == .removed }.map(\.text).contains("9:20"))
        #expect(both.filter { $0.kind == .added }.map(\.text).contains("min"))
        #expect(TextDiff.diff(from: "", to: "33rd").map(\.kind) == [.added])
        #expect(TextDiff.diff(from: "33rd", to: "").map(\.kind) == [.removed])
        #expect(TextDiff.diff(from: "same", to: "same").allSatisfy { $0.kind == .same })
    }

    @Test func onlyTextAReaderWouldMissCountsAsRemoved() {
        #expect(TextDiff.removesText(from: "33rd 9:20, 9:40", to: "33rd 9:20"))
        #expect(!TextDiff.removesText(from: "33rd 9:20", to: "33rd 9:20, 9:40"))
        #expect(!TextDiff.removesText(from: "33rd 9:20", to: "33rd 9:20"))
    }

    @Test func aLineIsColoredWhereItDiffersFromTheOther() {
        let line = TextDiff.attributed(
            "33rd 9:20 PM",
            comparedTo: "33rd 9:20",
            color: TextDiff.addedColor
        )
        #expect(String(line.characters) == "33rd 9:20 PM", "Nothing of the other line is drawn")
        let colored = line.runs.filter { $0.foregroundColor == TextDiff.addedColor }.map { String(line[$0.range].characters) }.joined()
        #expect(colored.contains("PM") && !colored.contains("33rd"))
    }

    @Test func theMergedLineShowsBothAndCanBeReadBackwards() {
        let merged = TextDiff.merged(from: "33rd 9:20, 9:40", to: "33rd 9:40, 9:50")
        #expect(
            String(merged.characters).contains("9:20") && String(merged.characters).contains("9:50")
        )
        let struck = merged.runs.filter { $0.strikethroughStyle != nil }.map { String(
            merged[$0.range].characters
        ) }.joined()
        #expect(struck.contains("9:20") && !struck.contains("9:50"))
        let back = TextDiff.reversed(merged)
        let struckBack = back.runs.filter { $0.strikethroughStyle != nil }.map { String(
            back[$0.range].characters
        ) }.joined()
        #expect(struckBack.contains("9:50") && !struckBack.contains("9:20"))
        // Lines pair up by position; one only a side has is all one color.
        let lines = TextDiff.merged(from: ["From J Sq", "33rd 9:20"], to: ["33rd 9:20"])
        #expect(lines.count == 2 && String(lines[1].characters) == "33rd 9:20")
    }

    @Test func theRoundPreviewTintsThePartsThatChanged() {
        let before = RoundFace(
            label: "33rd",
            value: "9",
            unit: "min",
            top: "33rd",
            bottom: "min"
        )
        var after = before
        after.bottom = "23m ride"
        after.suffix = "min"
        let tint = RoundTint(face: after, differingFrom: before, color: TextDiff.addedColor)
        #expect(
            tint.top == nil && tint.value == TextDiff.addedColor && tint.bottom == TextDiff.addedColor
        )
        #expect(RoundTint(face: before, differingFrom: before, color: .red) == RoundTint())
        #expect(RoundTint(face: nil, differingFrom: before, color: .red) == RoundTint())
        #expect(after.parts == ["33rd", "9 min", "23m ride"])
    }
}

@Suite("The Widget tab's rows")
@MainActor struct WidgetRowTests {
    @Test func theTrainsRowReadsTheSameOnEveryShape() {
        #expect(
            WidgetWords.trainsTitle == "Number of trains to show" && WidgetWords.linesTitle == "Number of lines to show"
        )
    }

    @Test func everyShapeHasItsLegendAllAtOnce() {
        for shape in WidgetShape.allCases {
            let items = WidgetWords.legend(shape)
            #expect(items.count >= 3 && Set(items.map(\.id)).count == items.count)
            #expect(items.allSatisfy { !$0.title.isEmpty && !$0.subtitle.isEmpty })
        }
    }

    @Test func thePreviewKnowsHowManyTrainsItsLineHolds() {
        let long = InlineFace(
            symbol: nil,
            candidates: ["JSQ → 33rd 12:20, 12:40, 12:50, 1:00", "JSQ → 33rd 12:20, 12:40, 12:50", "JSQ → 33rd 12:20, 12:40", "JSQ → 33rd 12:20"]
        )
        let fitted = InlineRoom.fittedTrains(long)
        #expect(
            fitted != nil && fitted! < 4 && fitted! >= 1,
            "fitted is \(String(describing: fitted))"
        )
        #expect(InlineRoom.fittedTrains(InlineFace(symbol: nil, candidates: ["33rd 9:20"])) == 1)
        #expect(InlineRoom.fittedTrains(nil) == nil)
        // Nothing fits: the shortest line is drawn anyway, so it counts one.
        #expect(
            InlineRoom.fittedTrains(
                InlineFace(symbol: nil, candidates: [String(repeating: "W", count: 80)])
            ) == 1
        )
    }

    @Test func aChangeWithMotionOffIsSimplyDrawn() {
        let change = LookChange(1)
        change.move(to: 2, animated: false) { _, _ in true }
        #expect(change.shown == 2 && change.phase == .idle)
        change.move(to: 2, animated: true) { _, _ in true }
        #expect(change.phase == .idle, "Nothing changed, nothing to show")
    }

    @Test func aChangeShowsWhatGoesThenWhatComes() async throws {
        let change = LookChange("old")
        change.move(to: "new", animated: true) { _, _ in true }
        try await Task.sleep(for: .milliseconds(150))
        #expect(change.shown == "old" && change.phase == .removing(next: "new"))
        try await Task.sleep(for: .milliseconds(500))
        #expect(change.shown == "new" && change.phase == .inserting(previous: "old"))
        try await Task.sleep(for: .milliseconds(1100))
        #expect(change.phase == .idle)
        // Nothing lost: the red step is skipped.
        change.move(to: "newer", animated: true) { _, _ in false }
        try await Task.sleep(for: .milliseconds(150))
        #expect(change.shown == "newer" && change.phase == .inserting(previous: "new"))
    }
}
