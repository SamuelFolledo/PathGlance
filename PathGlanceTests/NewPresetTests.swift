import Foundation
import SwiftUI
import Testing
import UIKit
@testable import PathGlance

/// The eight presets added on 2026-12-02, each read on the sample trains (Journal Square,
/// 9:16 AM, trains to 33rd Street in 4, 14 and 24 minutes), and the options they brought.
@Suite("The eight new presets")
struct NewPresetTests {
    private func rectangle(
        _ id: String
    ) -> WidgetLook { WidgetPreset.builtIn.first { $0.id == id }!.look }
    private func round(
        _ id: String
    ) -> RoundLook { RoundPreset.builtIn.first { $0.id == id }!.look }
    private func inline(
        _ id: String
    ) -> InlineLook { InlinePreset.builtIn.first { $0.id == id }!.look }

    private func lines(_ look: WidgetLook, perLine: Int = 3) -> [String] {
        SampleBoard.board(style: look.style).lines(perLine: perLine).map(\.text)
    }

    private func face(_ look: RoundLook) -> RoundFace? {
        RoundFace.make(
            board: SampleBoard.board(style: look.boardStyle),
            look: look,
            line: nil,
            now: SampleBoard.now
        )
    }

    private func face(_ look: InlineLook) -> InlineFace? {
        InlineFace.make(
            board: SampleBoard.board(style: look.boardStyle),
            look: look,
            line: nil,
            now: SampleBoard.now
        )
    }

    @Test func idsAreStableAndEveryLookDiffers() {
        // The ids stay; the strip's order is Default, then A to Z (2026-12-10).
        #expect(
            Set(
                ["countdown", "ridetime", "myline", "nightowl"]
            ).isSubset(of: WidgetPreset.builtIn.map(\.id))
        )
        #expect(RoundPreset.builtIn.contains { $0.id == "bare" })
        #expect(InlinePreset.builtIn.last?.id == "bothlines", "Two lines sorts last")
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

    @Test func countdownCountsBothLinesWithTheUnitOnce() {
        #expect(lines(rectangle("countdown")) == ["33rd 4m, 14, 24", "WTC 7m, 17, 27"])
    }

    @Test func rideTimeJoinsTheRideToTheFirstWaitOnly() {
        #expect(lines(rectangle("ridetime")) == ["33rd 4m→22m, 14, 24", "WTC 7m→12m, 17, 27"])
    }

    @Test func myLineIsOneLineAndKeepsTheCap() {
        let look = rectangle("myline")
        let board = SampleBoard.board(style: look.style)
        #expect(board.rows.map(\.label) == ["33rd"])
        // One destination usually runs on over both lines; this one does not.
        #expect(board.lines(perLine: 3).map(\.text) == ["33rd 9:20 :30 :40"])
        #expect(board.counts(cap: look.style.maxTimes) == [3, 2, 1], "The cap of three stands")
        #expect(look.style.showsHeader && look.style.lineCount == 1)
    }

    @Test func oneLineOnARealPlanTakesTheFirstLineWithATrain() {
        let schedule = Fixture.schedule
        let now = Fixture.date("2026-11-24 09:16")
        var style = WidgetStyle()
        style.lines = 1
        style.fillsRoom = false
        var plan = BoardPlan(station: .journalSquare, schedule: schedule, now: now)
        plan.style = style
        let board = plan.board(at: now)
        #expect(board.rows.count == 1 && board.singleLine)
        #expect(board.lines.count == 1)
        style.lines = 2
        plan.style = style
        #expect(plan.board(at: now).rows.count == 2)
    }

    @Test func nightOwlSaysAMOrPMAfterEveryTime() {
        #expect(
            lines(
                rectangle("nightowl"),
                perLine: 2
            ) == ["33rd 9:20 AM, 9:30 AM", "WTC 9:23 AM, 9:33 AM"]
        )
        // Without the option the period comes once, after the last time.
        var look = rectangle("nightowl")
        look.style.periodOnEvery = false
        #expect(lines(look, perLine: 2).first == "33rd 9:20, 9:30 AM")
        // Across midnight every time still says its own.
        let late = Fixture.date("2026-11-24 23:50")
        let times = [late, late.addingTimeInterval(20 * 60)]
        #expect(
            CompactTimes.string(
                times,
                format: .full,
                showsPeriod: true,
                periodOnEvery: true
            ) == "11:50 PM, 12:10 AM"
        )
        #expect(
            CompactTimes.string(
                times,
                arrivalOfFirst: late.addingTimeInterval(15 * 60),
                format: .full,
                showsPeriod: true,
                periodOnEvery: true
            )
            == "11:50 PM→12:05 AM, 12:10 AM"
        )
        // Off, the option changes nothing even when it is set.
        #expect(
            CompactTimes.string(
                times,
                format: .full,
                showsPeriod: false,
                periodOnEvery: true
            ) == "11:50, 12:10"
        )
    }

    @Test func bareIsMinutesWithoutTheCircle() {
        let look = round("bare")
        #expect(!look.showsCircle)
        var minutes = round("default")
        #expect(face(look)?.parts == face(minutes)?.parts)
        minutes.showsCircle = false
        #expect(minutes == look, "Bare is Minutes with the one switch off")
    }

    @Test func bothLinesNamesTwoLinesAndFallsBackToOne() {
        let look = inline("bothlines")
        let made = face(look)
        #expect(made?.candidates == ["33rd 4m · WTC 7m", "33rd in 4m"])
        #expect(made?.leading == 1)
        // Too narrow for both: the followed line alone.
        #expect(
            InlineRoom.fittedTrains(
                widths: [200, 90].dropFirst().map { CGFloat($0) },
                room: 100
            ) == 1
        )
        // Clock times on both, never one of each.
        var clock = look
        clock.showsMinutes = false
        #expect(face(clock)?.candidates.first == "33rd 9:20 · WTC 9:23")
        var from = look
        from.showsFrom = true
        #expect(face(from)?.candidates.first == "JSQ → 33rd 4m · WTC 7m")
        // The line the widget follows comes first.
        let wtc = InlineFace.make(
            board: SampleBoard.board(style: look.boardStyle),
            look: look,
            line: .worldTradeCenter,
            now: SampleBoard.now
        )
        #expect(wtc?.candidates.first == "WTC 7m · 33rd 4m")
        // A station with one line has nothing to pair.
        let one = Board(
            station: .newark,
            rows: [BoardRow(
                label: "WTC",
                target: .worldTradeCenter,
                times: [SampleBoard.now.addingTimeInterval(240)]
            )]
        )
        #expect(
            InlineFace.make(
                board: one,
                look: look,
                line: nil,
                now: SampleBoard.now
            )?.leading == 0
        )
    }

    @Test func bothLinesKeepsNowAndTheOtherLine() {
        let look = inline("bothlines")
        let rows = [BoardRow(
            label: "33rd",
            target: .thirtyThirdStreet,
            times: [SampleBoard.now.addingTimeInterval(20)]
        ),
                    BoardRow(
                        label: "WTC",
                        target: .worldTradeCenter,
                        times: [SampleBoard.now.addingTimeInterval(420)]
                    )]
        let made = InlineFace.make(
            board: Board(station: .journalSquare, rows: rows),
            look: look,
            line: nil,
            now: SampleBoard.now
        )
        #expect(
            made?.candidates.first == "33rd Now · WTC 7m",
            "Now does not push the other line off"
        )
    }

    @Test func looksSavedBeforeTheOptionsExistedReadAsBefore() throws {
        let style = try JSONDecoder().decode(
            WidgetStyle.self,
            from: Data(#"{"density":"regular","showsPeriod":true}"#.utf8)
        )
        #expect(
            style.lines == 2 && style.fillsRoom && !style.periodOnEvery && style.showsPeriod && style.lineCount == 2
        )
        let line = try JSONDecoder().decode(
            InlineLook.self,
            from: Data(#"{"showsMinutes":true}"#.utf8)
        )
        #expect(line.lines == 1)
        for preset in WidgetPreset.builtIn {
            #expect(
                try JSONDecoder().decode(
                    WidgetLook.self,
                    from: JSONEncoder().encode(preset.look)
                ) == preset.look,
                "\(preset.name)"
            )
        }
        for preset in RoundPreset.builtIn {
            #expect(
                try JSONDecoder().decode(
                    RoundLook.self,
                    from: JSONEncoder().encode(preset.look)
                ) == preset.look,
                "\(preset.name)"
            )
        }
        for preset in InlinePreset.builtIn {
            #expect(
                try JSONDecoder().decode(
                    InlineLook.self,
                    from: JSONEncoder().encode(preset.look)
                ) == preset.look,
                "\(preset.name)"
            )
        }
    }

    @Test func summariesNameTheNewOptions() {
        #expect(rectangle("myline").style.lineSummary == "1 line")
        #expect(inline("bothlines").lineSummary == "2 lines")
        #expect(round("bare").layoutSummary.contains("no background"))
    }
}

/// The small triangle the Rectangle shows for an issue that names no line shown, or for a
/// holiday whose schedule is a guess, now on the other two shapes as well.
@Suite("The alert mark on Round and Inline")
struct AlertMarkTests {
    private func board(alert: Bool) -> Board {
        var board = SampleBoard.board(style: WidgetStyle())
        board.stationSign = alert ? .minor : .none
        return board
    }

    @Test func roundCarriesTheMark() {
        #expect(
            RoundFace.make(
                board: board(alert: true),
                look: RoundLook(),
                line: nil,
                now: SampleBoard.now
            )?.sign == .minor
        )
        #expect(
            RoundFace.make(
                board: board(alert: false),
                look: RoundLook(),
                line: nil,
                now: SampleBoard.now
            )?.sign == DelayLevel.none
        )
    }

    @Test func inlineLeadsWithTheTriangleAndNoWord() {
        let marked = InlineFace.make(
            board: board(alert: true),
            look: InlineLook(),
            line: nil,
            now: SampleBoard.now
        )
        #expect(marked?.symbol == WarningSign.small)
        #expect(
            marked?.candidates.first?.contains("delays") == false,
            "The word is for a delay on this line"
        )
        #expect(
            InlineFace.make(
                board: board(alert: false),
                look: InlineLook(),
                line: nil,
                now: SampleBoard.now
            )?.symbol == nil
        )
        var quiet = InlineLook()
        quiet.showsIssueMark = false
        #expect(
            InlineFace.make(
                board: board(alert: true),
                look: quiet,
                line: nil,
                now: SampleBoard.now
            )?.symbol == nil
        )
    }

    @Test func anUnsureHolidaySetsTheMarkOnThePlan() {
        let schedule = Fixture.schedule
        let now = Fixture.date("2026-11-24 09:16")
        var plan = BoardPlan(station: .journalSquare, schedule: schedule, now: now)
        plan.dayIsUnsure = true
        #expect(plan.board(at: now).hasAlert)
    }
}

/// The owner saw the Large preset's text run past its preview card. Height was checked on
/// 2026-12-02; this draws every preset and looks for ink outside the widget's frame, on
/// either side as well as above and below.
@MainActor @Suite("No rectangle preset draws outside its widget")
struct RectangleInkTests {
    /// The room the view is laid out in on each phone; the slot is 8 points more at
    /// every side, and nothing may be drawn past the slot.
    private let sizes = [CGSize(width: 145, height: 57), CGSize(width: 156, height: 60)]
    private let margin: CGFloat = 30

    /// Whether anything is drawn in the `margin` around a widget-sized frame holding `look`.
    private func spills(_ look: WidgetLook, board: Board, size: CGSize) -> Bool {
        let view = BoardWidgetView(
            board: board,
            fetchedAt: SampleBoard.now,
            fontStyle: look.font,
            style: look.style
        ) {
            $0
        } tapArea: { _ in
            EmptyView()
        }
        .frame(width: size.width, height: size.height, alignment: .leading)
        .padding(8)
        .foregroundStyle(.white)
        .padding(margin)
        .background(.black)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        guard let image = renderer.cgImage, let data = image.dataProvider?.data, let bytes = CFDataGetBytePtr(data) else { return false }
        let inset = Int(margin * 2) - 2
        for y in 0..<image.height {
            for x in 0..<image.width where x < inset || y < inset || x >= image.width - inset || y >= image.height - inset {
                let offset = y * image.bytesPerRow + x * image.bitsPerPixel / 8
                if bytes[offset] > 40 || bytes[offset + 1] > 40 || bytes[offset + 2] > 40 { return true }
            }
        }
        return false
    }

    /// Times that are as wide as they come: two-digit hours on both sides of an hour change.
    private func wideBoard(_ style: WidgetStyle) -> Board {
        let start = Fixture.date("2026-11-24 22:48")
        func row(_ label: String, _ target: Station, _ offset: Double) -> BoardRow {
            BoardRow(
                label: label,
                target: target,
                times: (0..<8).map { start.addingTimeInterval((offset + Double($0) * 14) * 60) },
                arrival: style.showArrival && !style.showsMinutes ? start.addingTimeInterval(
                    (offset + 23) * 60
                ) : nil,
                timeFormat: style.timeFormat,
                showsPeriod: style.showsPeriod,
                periodOnEvery: style.periodOnEvery,
                compress: style.compress,
                minutesFrom: style.showsMinutes ? start.addingTimeInterval(-95 * 60) : nil,
                waitFormat: style.waitFormat,
                ride: style.showsRide ? 23 : nil
            )
        }
        let rows = [row("JSQ+HOB", .journalSquare, 0), row(
            "33rd",
            .thirtyThirdStreet,
            5
        ), row("NWK", .newark, 9)]
        return Board(
            station: .twentyThirdStreet,
            rows: Array(rows.prefix(style.lineCount)),
            perLine: style.timesPerLine,
            stationSign: .major,
            singleLine: style.lineCount == 1 && !style.fillsRoom
        )
    }

    @Test func everyPresetStaysInsideOnTheSampleAndOnWideTimes() {
        for preset in WidgetPreset.builtIn {
            for size in sizes {
                #expect(
                    !spills(
                        preset.look,
                        board: SampleBoard.board(style: preset.look.style),
                        size: size
                    ),
                    "\(preset.name) spills at \(size.width) on the sample"
                )
                #expect(
                    !spills(preset.look, board: wideBoard(preset.look.style), size: size),
                    "\(preset.name) spills at \(size.width) on wide times"
                )
            }
        }
    }
}

/// One fade for every change of look, and no red or green when the change redraws the
/// whole line instead of adding or removing words.
@MainActor @Suite("Preview changes share one animation")
struct PreviewMotionTests {
    @Test func aRestyleSwapsWithoutColors() {
        var compact = WidgetLook()
        compact.style.isCompact = true
        #expect(compact.restyles(from: WidgetLook()), "Compact text redraws the line")
        var font = WidgetLook()
        font.font = .serif
        var size = WidgetLook()
        size.style.density = .large
        var bold = WidgetLook()
        bold.style.boldTimes = true
        #expect(
            font.restyles(
                from: WidgetLook()
            ) && size.restyles(from: WidgetLook()) && bold.restyles(from: WidgetLook())
        )
        var arrival = WidgetLook()
        arrival.style.showArrival = true
        #expect(
            !arrival.restyles(from: WidgetLook()),
            "An arrival time is words added: it is shown in green"
        )

        var circle = RoundLook()
        circle.showsCircle = false
        var from = RoundLook()
        from.showsFrom = false
        #expect(circle.restyles(from: RoundLook()) && !from.restyles(from: RoundLook()))
        var line = InlineLook()
        line.isCompact = true
        var trains = InlineLook()
        trains.maxTrains = 3
        #expect(line.restyles(from: InlineLook()) && !trains.restyles(from: InlineLook()))

        let change = LookChange(WidgetLook())
        change.move(to: compact, animated: true, restyles: true) { _, _ in true }
        #expect(change.shown == compact && change.phase == .idle, "No red step and no green one")
    }

    @Test func reduceMotionDrawsTheNewLookAtOnce() {
        var arrival = WidgetLook()
        arrival.style.showArrival = true
        let change = LookChange(WidgetLook())
        change.move(to: arrival, animated: false) { _, _ in true }
        #expect(change.shown == arrival && change.phase == .idle)
    }
}

/// The Rectangle's look is stored a key at a time, so a new option has to be given a key,
/// and that key has to be one Restore defaults clears and "Keep lock screen presets" keeps.
@Suite("The new Rectangle options are stored like the rest")
struct NewOptionKeyTests {
    @Test func bothKeysAreClearedAndKept() {
        for key in ["widgetOnlyFirstLine", "widgetPeriodOnEvery"] {
            #expect(
                SharedStore.preferenceKeys.contains(key),
                "\(key) is not cleared by Restore defaults"
            )
            #expect(
                SharedStore.Kept.presets.keys.contains(key),
                "\(key) is not kept with the presets"
            )
        }
    }
}
