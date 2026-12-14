import Foundation
import SwiftUI
import Testing
import UIKit
@testable import PathGlance

/// The fixed trains the previews draw with "Show live data" off. Every preset has to read
/// as it was built to on them, so these say exactly what they hold.
@Suite("Sample trains for the previews")
struct SampleBoardTests {
    @Test func theSampleIsAMorningAtJournalSquareWithNothingWrong() {
        let board = SampleBoard.board(style: WidgetStyle())
        #expect(board.station == .journalSquare)
        #expect(board.rows.map(\.target) == [.thirtyThirdStreet, .worldTradeCenter])
        #expect(CompactTimes.clockWithPeriod(SampleBoard.now) == "9:16 AM")
        // No delay, no issue, no "schedule only" mark: a preset shows its own look, nothing else.
        #expect(board.rows.allSatisfy { $0.delay == .none && $0.status == nil })
        #expect(!board.hasAlert && !board.isEstimate)
        #expect(board.lines(perLine: 3).map(\.text) == ["33rd 9:20, 9:30, 9:40", "WTC 9:23, 9:33, 9:43"])
    }

    @Test func waitsAreFourFourteenTwentyFourAndNeverNow() {
        var style = WidgetStyle()
        style.showsMinutes = true
        let board = SampleBoard.board(style: style)
        #expect(board.lines(perLine: 3).first?.text == "33rd 4 min, 14, 24")
        // The owner's report: the Minutes preview said "Now". On the sample it cannot.
        for preset in RoundPreset.builtIn {
            let face = RoundFace.make(board: SampleBoard.board(style: preset.look.boardStyle), look: preset.look, line: nil, now: SampleBoard.now)
            #expect(face != nil, "\(preset.name)")
            #expect(face?.parts.contains { $0.contains("Now") } == false, "\(preset.name)")
        }
        let minutes = RoundPreset.builtIn[0].look
        let face = RoundFace.make(board: SampleBoard.board(style: minutes.boardStyle), look: minutes, line: nil, now: SampleBoard.now)
        #expect(face?.value == "4" && face?.valueText == "4 min" && face?.top == "JSQ" && face?.bottom == "33rd")
    }

    @Test func theSampleFollowsTheLook() {
        var style = WidgetStyle()
        style.skipNext = true
        #expect(SampleBoard.board(style: style).lines(perLine: 2).first?.text == "33rd 9:30, 9:40")
        style = WidgetStyle()
        style.showArrival = true
        #expect(SampleBoard.board(style: style).lines(perLine: 2).first?.text == "33rd 9:20→9:42, 9:30")
        // An arrival time has no place beside a count of minutes.
        style.showsMinutes = true
        #expect(SampleBoard.board(style: style).rows.first?.arrival == nil)
        style = WidgetStyle()
        style.showsMinutes = true
        style.showsRide = true
        #expect(SampleBoard.board(style: style).lines(perLine: 2).first?.text == "33rd 4 min→22 min, 14")
        // The third line needs the room of the station row.
        style = WidgetStyle()
        style.showsHeader = false
        style.lines = 3
        #expect(SampleBoard.board(style: style).rows.map(\.target) == [.thirtyThirdStreet, .worldTradeCenter, .newark])
        // Every line has enough trains for the most a line is ever asked to show.
        #expect(SampleBoard.board(style: WidgetStyle()).rows.allSatisfy { $0.times.count == Board.mostPerLine })
    }

    @Test func everyInlinePresetHasItsFullLineOnTheSample() {
        let clock = InlinePreset.builtIn[0].look
        let face = InlineFace.make(board: SampleBoard.board(style: clock.boardStyle), look: clock, line: nil, now: SampleBoard.now)
        #expect(face?.candidates.first == "JSQ → 33rd 9:20, 9:30" && face?.symbol == nil)
        for preset in InlinePreset.builtIn {
            let face = InlineFace.make(board: SampleBoard.board(style: preset.look.boardStyle), look: preset.look, line: nil, now: SampleBoard.now)
            // The two-line form, where a preset has it, comes before the counts of trains.
            #expect(face.map { $0.candidates.count - $0.leading } == min(preset.look.maxTrains, InlineLook.mostTrains), "\(preset.name)")
        }
    }

    @Test func thePreviewsStartOnTheSampleUntilLiveIsTurnedOn() {
        // Off by default: a preset shows what it was made to show.
        #expect(!AppModel.showsLiveData(stored: nil, sampleArgument: false))
        #expect(!AppModel.showsLiveData(stored: false, sampleArgument: false))
        #expect(AppModel.showsLiveData(stored: true, sampleArgument: false))
        // "-sampleWidgetData YES" wins, so tests and screenshots always draw the same trains.
        #expect(!AppModel.showsLiveData(stored: true, sampleArgument: true))
        #expect(!AppModel.showsLiveData(stored: nil, sampleArgument: true))
    }

    @MainActor @Test func thePreviewClockIsTheSamplesOrThePresent() async {
        let feed = PreviewFeed()
        #expect(abs(feed.now.timeIntervalSinceNow) < 5)
        feed.usesSample = true
        // The sample is counted from the present minute (2026-12-14), not a fixed morning.
        #expect(abs(feed.now.timeIntervalSinceNow) < 65 && feed.now.timeIntervalSince1970.truncatingRemainder(dividingBy: 60) == 0)
        feed.usesSample = false
        // The live clock moves on when told to: a preview left open is not stuck on "Now".
        #expect(!PreviewFeed.isDue(at: Date(timeIntervalSince1970: 100), since: Date(timeIntervalSince1970: 100 - PreviewFeed.refreshEvery + 1)))
        #expect(PreviewFeed.isDue(at: Date(timeIntervalSince1970: 100), since: Date(timeIntervalSince1970: 100 - PreviewFeed.refreshEvery)))
        #expect(PreviewFeed.tickEvery < 60)
    }
}

@Suite("Font style and the round widget's circle")
struct FontStyleTests {
    @Test func aLookSavedBeforeFontStyleReadsAsItWasDrawn() throws {
        // Names bold, times not: how every widget looked before the option existed.
        let style = try JSONDecoder().decode(WidgetStyle.self, from: Data(#"{"density":"regular","maxTimes":3}"#.utf8))
        #expect(style.boldStations && !style.boldTimes && style.density == .regular)
        let round = try JSONDecoder().decode(RoundLook.self, from: Data(#"{"content":"bigNumber","font":"rounded"}"#.utf8))
        #expect(round.boldStations && !round.boldTimes && round.showsCircle)
        #expect(WidgetStyle().boldStations && !WidgetStyle().boldTimes)
        #expect(RoundLook().boldStations && !RoundLook().boldTimes && RoundLook().showsCircle)
    }

    @Test func theOptionsSurviveBeingSavedWithAPreset() throws {
        var style = WidgetStyle()
        style.boldStations = false
        style.boldTimes = true
        #expect(try JSONDecoder().decode(WidgetStyle.self, from: JSONEncoder().encode(style)) == style)
        var round = RoundLook(content: .clock)
        round.boldTimes = true
        round.showsCircle = false
        #expect(try JSONDecoder().decode(RoundLook.self, from: JSONEncoder().encode(round)) == round)
        // An edited preset is a different look, so its card reads "Edited".
        #expect(round != RoundLook(content: .clock))
    }

    @Test func theFoldedSectionSaysWhatIsBold() {
        #expect(FontEmphasis.summary(stations: true, times: false) == "Stations")
        #expect(FontEmphasis.summary(stations: true, times: true) == "Stations and times")
        #expect(FontEmphasis.summary(stations: false, times: true) == "Times")
        #expect(FontEmphasis.summary(stations: false, times: false) == "None")
        #expect(WidgetStyle().fontStyleSummary == "Stations" && RoundLook().fontStyleSummary == "Stations")
    }

    @Test func roundWeightsFollowTheTwoSwitches() {
        var look = RoundLook()
        #expect(look.nameWeight == .bold && look.valueWeight == .semibold)
        look.boldStations = false
        look.boldTimes = true
        #expect(look.nameWeight == .medium && look.valueWeight == .bold)
    }

    @Test func withoutTheCircleTheSummarySaysSo() {
        var look = RoundLook()
        #expect(!look.layoutSummary.contains("no background"))
        look.showsCircle = false
        #expect(look.layoutSummary.hasSuffix("no background"))
        // The background has no say in the text's size (it was a tenth larger without, until 2026-12-03).
        var with = look
        with.showsCircle = true
        for base: CGFloat in [9, 11, 13, 26, 38] { #expect(look.fontSize(base) == with.fontSize(base)) }
    }
}

extension StoredState {
/// The widget reads these with no app running: what Save writes must read back the same.
@MainActor @Suite struct FontStyleStoreTests {
    @Test func fontStyleAndTheCircleReachTheWidgets() {
        StoredState.fresh {
            #expect(SharedStore.widgetStyle.boldStations && !SharedStore.widgetStyle.boldTimes)
            #expect(SharedStore.roundLook.boldStations && !SharedStore.roundLook.boldTimes && SharedStore.roundLook.showsCircle)
            var look = SharedStore.widgetLook
            look.style.boldStations = false
            look.style.boldTimes = true
            SharedStore.widgetLook = look
            #expect(SharedStore.widgetLook == look)
            var round = SharedStore.roundLook
            round.boldStations = false
            round.boldTimes = true
            round.showsCircle = false
            SharedStore.roundLook = round
            #expect(SharedStore.roundLook == round)
            // "Restore defaults" puts all three back.
            SharedStore.restoreDefaults()
            #expect(SharedStore.widgetLook == WidgetLook() && SharedStore.roundLook == RoundLook())
            // And keeping the presets keeps them.
            SharedStore.roundLook = round
            SharedStore.restoreDefaults(keeping: [.presets])
            #expect(SharedStore.roundLook == round)
        }
    }
}
}

@Suite("Room on the line above the clock")
struct InlineRoomTests {
    @Test func theLineIsPlacedInTheScreenLessAMarginEachSide() {
        #expect(InlineRoom.lineWidth(screenWidth: 440) == 384)
        #expect(InlineRoom.lineWidth(screenWidth: 402) == 346)
        #expect(InlineRoom.lineWidth(screenWidth: 393) == 337)
        // No phone has none.
        #expect(InlineRoom.lineWidth(screenWidth: 100) == 200)
    }

    /// Apple's widths (HIG), and the nearest smaller listed screen's for a screen Apple
    /// does not list (the owner, 2026-12-14).
    @Test(arguments: [(440, 257), (430, 257), (428, 257), (414, 248), (402, 234), (393, 234), (390, 234), (375, 225), (360, 225), (320, 225)] as [(CGFloat, CGFloat)])
    func applesInlineWidthForTheScreen(screen: CGFloat, width: CGFloat) {
        #expect(InlineRoom.appleWidth(screenWidth: screen) == width)
        #expect(InlineRoom.appleHeight == 26)
    }

    /// The text's room: Apple's, except on the 440-point phone, which was seen to draw 280
    /// points of the widget's text (2026-12-14).
    @Test(arguments: [(440, 281), (450, 281), (430, 257), (428, 257), (414, 248), (402, 234), (393, 234), (390, 234), (375, 225), (360, 225), (320, 225)] as [(CGFloat, CGFloat)])
    func theTextIsOfferedTheRoomSeenOrApplesWidth(screen: CGFloat, width: CGFloat) {
        #expect(InlineRoom.textRoom(screenWidth: screen) == width)
        #expect(InlineRoom.metrics(screenWidth: screen).measured == (screen >= 440), "Only the 440-point phone was measured")
    }

    @Test func everyScreenDrawsTheMeasuredFontGapsAndSign() {
        for row in InlineRoom.table {
            #expect(row.fontSize == 22.5 && row.dateGap == 10.5 && row.signGap == 4.5, "\(row.screen): assumed the same as on 440")
        }
        #expect(InlineRoom.table.map(\.screen) == [440, 430, 428, 414, 393, 390, 375, 360], "Widest first")
        #expect(InlineRoom.dateGap == 10.5 && InlineRoom.symbolWidth == 27.5)
    }

    @Test func theOwnersLockScreenLinesFit() {
        // 2026-12-10, a 440-point phone: "Thu 10" then this line, whole, 277.7 points of ink.
        let seen = InlineRoom.width(of: "33rd 1:59 → 2:30, 2:40, 3:20")
        #expect(abs(seen - 280) < 1, "22.5-point regular draws it as the lock screen did: \(seen)")
        #expect(seen <= InlineRoom.textRoom(screenWidth: 440), "So the preview draws the whole of it too")
        #expect(seen > InlineRoom.appleWidth(screenWidth: 440), "Where Apple's 257 would have dropped a train")
        // 2026-11-29: this whole line, 309 points long.
        let date = InlineRoom.width(of: "Sun 29"), text = InlineRoom.width(of: "JSQ 11:01 → 11:24, 11:11")
        #expect(date + InlineRoom.dateGap + text <= InlineRoom.lineWidth(screenWidth: 440))
        #expect(abs(date - 70) < 2 && abs(text - 233) < 2)
    }

    @Test func the440PhoneHoldsTwoOfTheseTrains() {
        let lines = ["33rd → JSQ 11:01, 11:11, 11:20", "33rd → JSQ 11:01, 11:11", "33rd → JSQ 11:01"]
        let widths = lines.map { InlineRoom.width(of: $0) }
        // 289 points for three: more than the 281 seen to fit. Three trains were said to
        // fit on 2026-11-29, in no picture kept; on the watchlist.
        #expect(InlineRoom.fittedTrains(widths: widths, room: InlineRoom.textRoom(screenWidth: 440)) == 2, "\(widths)")
    }

    @Test func aTrainIsDroppedBeforeTextIsCut() {
        #expect(InlineRoom.fittedTrains(widths: [300, 240, 180, 120], room: 250) == 3)
        #expect(InlineRoom.fittedTrains(widths: [300, 240, 180, 120], room: 400) == 4)
        // Nothing fits: one train is drawn and iOS cuts it short.
        #expect(InlineRoom.fittedTrains(widths: [300, 240], room: 50) == 1)
        #expect(InlineRoom.fittedTrains(widths: [], room: 250) == nil)
    }

    @Test func theTextSizeChangesNothingYet() {
        // Not seen to follow the phone's text size; `fontSize(for:)` is where to teach it.
        #expect(InlineRoom.fontSize(for: .extraSmall) == InlineRoom.fontSize(for: .accessibilityExtraExtraExtraLarge))
        #expect(InlineRoom.fontSize() == 22.5, "Measured on the lock screen, 2026-12-14 (22 until then)")
    }
}

/// The owner saw the Large preset's text run past its preview card. Whatever the font,
/// size, options or phone, the rectangle's text has to stay inside the widget's frame.
///
/// The widget's view is laid out in the room iOS leaves inside its slot (the owner's
/// decision, 2026-12-04): 158 by 60 points on the widest phones, measured by the widget
/// (2026-12-14), and the slot less the same margins on the others (assumed: 146 by 56 in
/// a 160 by 72 slot, 143 by 56 in a 157 by 72 one). Text taller than the room runs into the margin and is
/// cut only at the slot's own edge.
@MainActor @Suite("No rectangle look is taller than its widget")
struct RectangleFitTests {
    /// Each phone's room for the view and the slot round it: most phones, and the widest.
    private let rooms = [(room: CGSize(width: 143, height: 56), slot: CGSize(width: 157, height: 72)),
                         (room: CGSize(width: 146, height: 56), slot: CGSize(width: 160, height: 72)),
                         (room: CGSize(width: 158, height: 60), slot: CGSize(width: 172, height: 76))]

    private func height(_ look: WidgetLook, width: CGFloat) -> CGFloat {
        let view = BoardWidgetView(board: SampleBoard.board(style: look.style), fetchedAt: SampleBoard.now, fontStyle: look.font, style: look.style,
                                   header: { $0 }, tapArea: { _ in EmptyView() })
            .frame(width: width)
        return UIHostingController(rootView: view).sizeThatFits(in: CGSize(width: width, height: 1000)).height
    }

    @Test func theRoomIsTheSlotLessTheMarginsMeasuredOnTheOwnersPhone() {
        #expect(StripMetrics.rectangleContentSize(screenWidth: 440) == CGSize(width: 158, height: 60), "As the widget measured it on the owner's phone")
        #expect(StripMetrics.rectangleContentSize(screenWidth: 430) == CGSize(width: 158, height: 60))
        #expect(StripMetrics.rectangleContentSize(screenWidth: 402) == CGSize(width: 146, height: 56), "The same margins, assumed, on other phones")
        for width in StripMetricsTests.widths {
            let slot = StripMetrics.rectangleSize(screenWidth: width), room = StripMetrics.rectangleContentSize(screenWidth: width)
            #expect(rooms.contains { $0.room == room && $0.slot == slot }, "\(width): \(room) in \(slot)")
            // The strip is still spaced by the slot: the cards stand where the lock screen's do.
            #expect(StripMetrics.make(.rectangle, screenWidth: width).itemWidth == slot.width)
        }
    }

    @Test func everyPresetFitsTheRoomOnEveryPhone() {
        for preset in WidgetPreset.builtIn {
            let wide = height(preset.look, width: 156)
            #expect(wide <= 60, "\(preset.name) is \(wide) points tall in the 60-point room")
            // Large, Next train and Next two are 57 points tall: exactly the 57 assumed
            // for other phones since 2026-12-11 (one over the 56 assumed before).
            for width: CGFloat in [145, 142] {
                let narrow = height(preset.look, width: width)
                #expect(narrow <= 57, "\(preset.name) is \(narrow) points tall in the 57-point room, \(width) wide")
            }
        }
    }

    @Test func noFontAtAnySizeIsCutWithEveryOptionThatAddsHeight() {
        for font in WidgetFontStyle.allCases {
            for density in WidgetDensity.allCases {
                for showsHeader in [true, false] {
                    for bold in [false, true] {
                        var style = WidgetStyle(density: density)
                        style.showsHeader = showsHeader
                        style.lines = showsHeader ? 2 : 3
                        style.boldTimes = bold
                        style.showsMinutes = bold
                        for (room, slot) in rooms {
                            let tall = height(WidgetLook(font: font, style: style), width: room.width)
                            #expect(tall <= slot.height + 0.5, "\(font.name) \(density.name) header \(showsHeader) bold \(bold): \(tall) in a \(slot.height)-point slot")
                        }
                    }
                }
            }
        }
    }

    /// How many trains each line of a preset names in the room, on the sample trains:
    /// the widget's own view says which of its candidates fits.
    private func fitted(_ look: WidgetLook, width: CGFloat) async -> Int? {
        final class Box { var value: Int? }
        let box = Box()
        let view = BoardWidgetView(board: SampleBoard.board(style: look.style), fetchedAt: SampleBoard.now, fontStyle: look.font, style: look.style,
                                   slides: .default, header: { $0 }, tapArea: { _ in EmptyView() })
            .frame(width: width)
            .onPreferenceChange(FittedChoiceKey.self) { box.value = $0 }
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else { return nil }
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 300, height: 200)
        window.rootViewController = UIHostingController(rootView: view)
        window.isHidden = false
        window.layoutIfNeeded()
        for _ in 0..<40 where box.value == nil { try? await Task.sleep(for: .milliseconds(25)) }
        window.isHidden = true
        // The view reports its try (`BoardFit.key`): so many trains, full size or smaller.
        return box.value.map { BoardFit(key: $0).count }
    }

    /// Trains on each line: in the whole slot, as the preview drew it until 2026-12-04,
    /// then in the room, on the widest phones (172, 156) and on the others (160, 145;
    /// the room was taken to be 144 until 2026-12-11, and no preset's count changed with it).
    /// Since 2026-12-12 a line is tried a little smaller before a train is dropped
    /// (`BoardFit`), so most presets name as many trains as before or one more.
    static let trains: [(id: String, wideSlot: Int, wideRoom: Int, slot: Int, room: Int)] = [
        ("default", 3, 3, 3, 3), ("packed", 6, 5, 5, 4), ("large", 3, 3, 3, 3), ("arrivals", 2, 1, 1, 1),
        ("board", 4, 4, 4, 4), ("timetable", 4, 4, 4, 3), ("soft", 3, 3, 3, 3), ("commuter", 3, 3, 3, 2),
        ("nexttwo", 2, 2, 2, 2), ("terminal", 4, 3, 3, 3), ("headline", 3, 3, 3, 3), ("threelines", 4, 4, 4, 3),
        ("countdown", 5, 5, 5, 4), ("ridetime", 4, 3, 3, 3), ("myline", 3, 3, 3, 2), ("nightowl", 2, 2, 2, 1),
        ("boldtimes", 3, 3, 3, 3),
    ]

    @Test func everyPresetNamesThisManyTrainsInTheRoom() async throws {
        #expect(Set(RectangleFitTests.trains.map(\.id)) == Set(WidgetPreset.builtIn.map(\.id)))
        for preset in WidgetPreset.builtIn {
            let row = try #require(RectangleFitTests.trains.first { $0.id == preset.id })
            #expect(await fitted(preset.look, width: 156) == row.wideRoom, "\(preset.name) in 156 points")
            #expect(await fitted(preset.look, width: 145) == row.room, "\(preset.name) in 145 points")
        }
    }

    @Test func theSmallerRoomOnlyEverTakesTrainsAwayAndNeverTheFirst() async throws {
        for preset in WidgetPreset.builtIn {
            let row = try #require(RectangleFitTests.trains.first { $0.id == preset.id })
            #expect(await fitted(preset.look, width: 172) == row.wideSlot, "\(preset.name) in the whole 172-point slot")
            #expect(row.wideRoom <= row.wideSlot && row.room <= row.slot && row.wideRoom >= 1 && row.room >= 1)
        }
        // The presets whose look changed on the widest phones, and on the others.
        #expect(RectangleFitTests.trains.filter { $0.wideRoom != $0.wideSlot }.map(\.id) == ["packed", "arrivals", "terminal", "ridetime"])
        #expect(RectangleFitTests.trains.filter { $0.room != $0.slot }.map(\.id)
            == ["packed", "timetable", "commuter", "threelines", "countdown", "ridetime", "myline", "nightowl"])
    }
}

/// The owner's report (2026-12-02): with a train at "Now", Next two showed only "Now"
/// and Minutes showed nothing where two trains were expected. "Now" must never crowd
/// out or suppress the other text, on any shape or preset.
@Suite("A train leaving now hides nothing else")
struct NowHidesNothingTests {
    private let now = Fixture.date("2026-11-24 07:00")

    /// Trains to 33rd in 20 seconds, 14 and 24 minutes; to WTC in 30 seconds and 9 minutes.
    private func board(_ style: WidgetStyle) -> Board {
        func row(_ target: Station, _ waits: [Double]) -> BoardRow {
            let times = waits.map { now.addingTimeInterval($0 * 60) }
            return BoardRow(label: target.lineLabel, target: target, times: times,
                            arrival: style.showArrival && !style.showsMinutes ? times.first?.addingTimeInterval(22 * 60) : nil,
                            timeFormat: style.timeFormat, showsPeriod: style.showsPeriod, compress: style.compress,
                            minutesFrom: style.showsMinutes ? now : nil, waitFormat: style.waitFormat, ride: style.showsRide ? 22 : nil)
        }
        return Board(station: .journalSquare, rows: [row(.thirtyThirdStreet, [0.33, 14, 24, 34]), row(.worldTradeCenter, [0.5, 9, 19, 29])])
    }

    private func face(_ look: RoundLook) -> RoundFace? {
        RoundFace.make(board: board(look.boardStyle), look: look, line: nil, now: now)
    }

    @Test func nextTwoKeepsTheTrainAfterNow() {
        let look = RoundPreset.builtIn.first { $0.id == "nexttwo" }!.look
        #expect(face(look)?.value == "Now, 14m")
        var short = look
        short.unitStyle = .short
        #expect(face(short)?.value == "Now, 14m")
        var bare = look
        bare.showsUnit = false
        #expect(face(bare)?.value == "Now, 14")
        // The station and the line are still on the face.
        #expect(face(look)?.top == "JSQ" && face(look)?.bottom == "33rd")
    }

    @Test func minutesAskedForTwoTrainsShowsBoth() {
        var look = RoundPreset.builtIn.first { $0.id == "default" }!.look
        // One train: "Now", with the station and the line around it.
        #expect(face(look)?.parts == ["JSQ", "Now", "33rd"])
        look.trains = 2
        #expect(face(look)?.value == "Now, 14m")
        #expect(face(look)?.parts == ["JSQ", "Now, 14m", "33rd"])
        // Big number, set to two trains, the same.
        var big = RoundPreset.builtIn.first { $0.id == "bignumber" }!.look
        big.trains = 2
        #expect(face(big)?.value == "Now, 14m" && face(big)?.bottom == "33rd")
    }

    @Test func noRoundPresetLosesTextToNow() {
        for preset in RoundPreset.builtIn {
            for trains in 1...RoundLook.mostTrains {
                var look = preset.look
                look.trains = trains
                guard let face = face(look) else {
                    Issue.record("\(preset.name) drew nothing")
                    continue
                }
                #expect(!face.parts.isEmpty && face.parts.allSatisfy { !$0.isEmpty }, "\(preset.name)")
                // Every train the look asks for is on the face.
                if look.countsMinutes, look.trainCount == 2 {
                    #expect(face.value.contains("Now") && face.value.contains("14"), "\(preset.name): \(face.value)")
                }
                if look.lineCount == 2 {
                    #expect(face.pairs.count == 2 && face.pairs.allSatisfy { $0.value == "Now" }, "\(preset.name)")
                }
                // The line's name is always somewhere on it.
                #expect(face.parts.contains { $0.contains("33rd") }, "\(preset.name): \(face.parts)")
            }
        }
    }

    @Test func theRectangleAndTheLineAboveTheClockKeepEveryTrain() {
        var style = WidgetStyle()
        style.showsMinutes = true
        #expect(board(style).lines(perLine: 3).map(\.text) == ["33rd Now, 14 min, 24", "WTC Now, 9 min, 19"])
        style.showsRide = true
        #expect(board(style).lines(perLine: 2).first?.text == "33rd Now→22 min, 14 min")
        for preset in InlinePreset.builtIn {
            var look = preset.look
            look.showsMinutes = true
            let face = InlineFace.make(board: board(look.boardStyle), look: look, line: nil, now: now)
            let most = min(look.maxTrains, InlineLook.mostTrains)
            #expect(face.map { $0.candidates.count - $0.leading } == most, "\(preset.name)")
            let full = face?.candidates.first ?? ""
            #expect(full.contains("Now") && (most == 1 || full.contains("14")), "\(preset.name): \(full)")
        }
    }

    @Test func aTrainAnHourAwayStillLeavesTheFaceFull() {
        // The other case where the first wait is not a plain count of minutes.
        let look = RoundPreset.builtIn.first { $0.id == "nexttwo" }!.look
        let times = [65.0, 80].map { now.addingTimeInterval($0 * 60) }
        let board = Board(station: .journalSquare, rows: [BoardRow(label: "33rd", target: .thirtyThirdStreet, times: times)])
        let face = RoundFace.make(board: board, look: look, line: nil, now: now)
        #expect(face?.value == "1h 5m" && face?.parts == ["JSQ", "1h 5m", "33rd"])
    }
}
