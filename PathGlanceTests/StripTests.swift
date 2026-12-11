import Foundation
import SwiftUI
import Testing
@testable import PathGlance

/// The preset strip at the top of the Widget tab: cards at the size and spacing the
/// widgets have on the lock screen, and which card is chosen once the strip rests.
@Suite("The preset strip")
struct StripMetricsTests {
    /// Every width an iPhone that runs the app has, upright.
    static let widths: [CGFloat] = [375, 390, 393, 402, 420, 430, 440]

    @Test func theOwnersPhoneMatchesTheLockScreenPhoto() {
        // Measured on the photo of 2026-12-02: 36 points at each side, 24 between the two.
        let rectangle = StripMetrics.make(.rectangle, screenWidth: 440)
        #expect(rectangle.itemWidth == 172 && rectangle.itemHeight == 76)
        #expect(rectangle.sideMargin == 36 && rectangle.spacing == 24 && rectangle.perScreen == 2)
        #expect(rectangle.pitch == 196, "The second widget starts 196 points after the first, as in the photo")
        // Four circles share the band the two rectangles fill.
        let round = StripMetrics.make(.round, screenWidth: 440)
        #expect(round.itemWidth == 76 && round.perScreen == 4 && round.sideMargin == 36)
        // In the photo the circle is 180 pixels across at 3x: 60 points in its 76-point slot.
        #expect(StripMetrics.roundContentSize(screenWidth: 440) == 60 && round.itemHeight == 60)
        #expect(StripMetrics.roundContentSize(screenWidth: 393) == 57, "The same share of a 72-point slot, assumed (56 until 2026-12-11)")
        #expect(abs(round.spacing - 64.0 / 3) < 0.01)
        // One line, centered, as wide as the line above the clock.
        let inline = StripMetrics.make(.inline, screenWidth: 440)
        #expect(inline.itemWidth == InlineRoom.lineWidth(screenWidth: 440) && inline.perScreen == 1)
        #expect(inline.sideMargin == InlineRoom.sideMargin)
    }

    @Test(arguments: WidgetShape.allCases, widths)
    func theRightNumberOfCardsFitAndTheNextOnlyPeeks(shape: WidgetShape, width: CGFloat) {
        let metrics = StripMetrics.make(shape, screenWidth: width)
        #expect(metrics.perScreen == [.rectangle: 2, .round: 4, .inline: 1][shape])
        let count = CGFloat(metrics.perScreen)
        let used = 2 * metrics.sideMargin + count * metrics.itemWidth + (count - 1) * metrics.spacing
        #expect(abs(used - width) < 0.01, "The whole cards and the margins fill the screen exactly")
        #expect(metrics.spacing >= StripMetrics.leastSpacing)
        // What shows of the next card is what the margin leaves after the gap: a sliver.
        let peek = metrics.sideMargin - metrics.spacing
        #expect(peek > 0 && peek < metrics.itemWidth / 3, "\(shape) at \(width): \(peek) points of the next card show")
        // Cards are the widgets' real size, never scaled.
        switch shape {
        case .rectangle: #expect(CGSize(width: metrics.itemWidth, height: metrics.itemHeight) == StripMetrics.rectangleSize(screenWidth: width))
        case .round:
            // The slot is the documented size; the circle drawn in it is the slot less the margin.
            #expect(metrics.itemWidth == StripMetrics.roundSize(screenWidth: width))
            #expect(metrics.itemHeight == StripMetrics.roundContentSize(screenWidth: width) && metrics.itemHeight == (metrics.itemWidth * 60 / 76).rounded())
        case .inline: #expect(metrics.itemWidth == InlineRoom.lineWidth(screenWidth: width))
        }
    }

    @Test func theFirstWholeCardFollowsTheScrolling() {
        let metrics = StripMetrics.make(.rectangle, screenWidth: 440)
        #expect(metrics.firstVisible(offset: 0, count: 16) == 0, "At the start nothing peeks in from the left")
        #expect(metrics.firstVisible(offset: -30, count: 16) == 0, "Pulled past the start")
        #expect(metrics.firstVisible(offset: 196, count: 16) == 1)
        #expect(metrics.firstVisible(offset: 196 * 3 + 40, count: 16) == 3)
        #expect(metrics.firstVisible(offset: 196 * 3 + 120, count: 16) == 4, "More than half way to the next card")
        #expect(metrics.firstVisible(offset: 196 * 40, count: 16) == 14, "The last two cards are the last pair")
        #expect(metrics.visible(first: 3, count: 16) == 3..<5)
        #expect(metrics.visible(first: 15, count: 16) == 14..<16)
        #expect(StripMetrics.make(.round, screenWidth: 440).visible(first: 2, count: 7) == 2..<6)
        #expect(StripMetrics.make(.round, screenWidth: 440).visible(first: 0, count: 3) == 0..<3, "Fewer cards than fit")
        #expect(StripMetrics.make(.inline, screenWidth: 440).visible(first: 4, count: 6) == 4..<5)
    }

    @Test func theChosenCardStaysWhileItIsOnScreen() {
        #expect(StripMetrics.chosen(current: 3, visible: 3..<5) == 3)
        #expect(StripMetrics.chosen(current: 4, visible: 3..<5) == 4)
        #expect(StripMetrics.chosen(current: 2, visible: 0..<4) == 2)
    }

    @Test func goneOffTheLeftTheLeftmostWholeCardIsChosen() {
        #expect(StripMetrics.chosen(current: 0, visible: 3..<5) == 3)
        #expect(StripMetrics.chosen(current: 1, visible: 2..<6) == 2)
    }

    @Test func goneOffTheRightTheRightmostWholeCardIsChosenNotThePeekingOne() {
        #expect(StripMetrics.chosen(current: 9, visible: 3..<5) == 4, "Card 5 only peeks in")
        #expect(StripMetrics.chosen(current: 6, visible: 0..<4) == 3)
        #expect(StripMetrics.chosen(current: 5, visible: 2..<3) == 2, "Inline: the one line on screen")
        #expect(StripMetrics.chosen(current: 5, visible: 0..<0) == 5, "No cards: nothing to hand over to")
    }

    @Test func aCardIsBroughtOnScreenByTheShortestMove() {
        let metrics = StripMetrics.make(.round, screenWidth: 440)
        #expect(metrics.first(showing: 2, from: 0, count: 7) == 0, "Already whole on screen: the strip stays")
        #expect(metrics.first(showing: 4, from: 0, count: 7) == 1, "The peeking card at the right comes in as the last of four")
        #expect(metrics.first(showing: 0, from: 3, count: 7) == 0, "The peeking card at the left becomes the first")
        #expect(metrics.first(showing: 6, from: 0, count: 7) == 3)
        let rectangle = StripMetrics.make(.rectangle, screenWidth: 440)
        #expect(rectangle.first(showing: 15, from: 0, count: 16) == 14)
        #expect(rectangle.first(showing: 0, from: 0, count: 16) == 0, "Default leads at the start")
    }

    @Test func aPeekingCardIsFainterAndACircleNeverVanishes() {
        #expect(StripMetrics.opacity(isFullyVisible: true) == 1)
        #expect(StripMetrics.opacity(isFullyVisible: false) == 0.4)
        #expect(StripMetrics.circleOpacity(showsBackground: false) == 0.15, "Thin, never gone")
        #expect(StripMetrics.circleOpacity(showsBackground: true) > StripMetrics.circleOpacity(showsBackground: false))
        #expect(StripMetrics.circleOpacity(showsBackground: true) < 0.5, "A dim circle, as iOS draws it, not a solid one")
    }

    @Test func theChosenOutlineNeverReachesTheNextCard() {
        for width in StripMetricsTests.widths {
            let metrics = StripMetrics.make(.rectangle, screenWidth: width)
            #expect(metrics.outlineOutset > 0 && 2 * metrics.outlineOutset < metrics.spacing)
        }
    }

    /// The room left of the first whole card equals the room right of the last whole
    /// one, wherever the strip rests, so the same amount peeks in at both sides.
    @Test(arguments: WidgetShape.allCases, widths)
    func theSamePaddingAtBothSides(shape: WidgetShape, width: CGFloat) {
        let metrics = StripMetrics.make(shape, screenWidth: width)
        let count = shape == .rectangle ? 16 : 7
        for first in 0...(count - metrics.perScreen) {
            // Resting with `first` leading: it sits at the side margin.
            let leading = metrics.sideMargin
            let lastTrailingEdge = leading + CGFloat(metrics.perScreen) * metrics.itemWidth + CGFloat(metrics.perScreen - 1) * metrics.spacing
            #expect(abs((width - lastTrailingEdge) - leading) < 0.01, "\(shape) at \(width), card \(first) leading")
        }
    }
}

/// Round: the background has no say in the text's size, and every preset offers the station.
@Suite("Round background and station")
struct RoundBackgroundAndStationTests {
    private func face(_ look: RoundLook) -> RoundFace? {
        RoundFace.make(board: SampleBoard.board(style: look.boardStyle), look: look, line: nil, now: SampleBoard.now)
    }

    @Test(arguments: RoundPreset.builtIn)
    func theTextIsTheSameSizeWithAndWithoutTheBackground(preset: RoundPreset) {
        var with = preset.look, without = preset.look
        with.showsCircle = true
        without.showsCircle = false
        for base: CGFloat in [7, 9, 10, 11, 13, 14, 16, 18, 20, 24, 26, 32, 38] {
            #expect(with.fontSize(base) == without.fontSize(base), "\(preset.name) at \(base)")
        }
        // The words are the same too: only the circle differs.
        #expect(face(with) == face(without))
    }

    @Test(arguments: RoundPreset.builtIn)
    func everyPresetOffersTheStationAndDrawsIt(preset: RoundPreset) throws {
        var look = preset.look
        look.showsFrom = true
        let shown = try #require(face(look))
        #expect(shown.from == "JSQ" && shown.top.contains("JSQ"), "\(preset.name): the station is on top, \(shown.parts)")
        // The station takes priority for the row it needs: one line, whatever is set.
        #expect(shown.pairs.isEmpty && look.lineCount == 1 && look.lines == preset.look.lines, "\(preset.name)")
        #expect(shown.parts.contains { $0.contains("33rd") }, "\(preset.name) keeps the line's name")
        look.showsFrom = false
        let hidden = try #require(face(look))
        #expect(hidden.from.isEmpty && !hidden.parts.contains { $0.contains("JSQ") }, "\(preset.name): off, it is gone")
        #expect(look.layoutSummary.hasPrefix("No station"))
    }

    @Test func bigNumberKeepsEveryPieceOnItsOwnRow() throws {
        // With the station shown nothing shares a row with the number but its unit.
        var look = RoundPreset.builtIn.first { $0.id == "bignumber" }!.look
        look.showsFrom = true
        let face = try #require(face(look))
        #expect(face.top == "JSQ" && face.value == "4" && face.suffix == "min" && face.bottom == "33rd")
    }

    /// The station takes priority for the row it needs (the owner, 2026-12-03, reversing
    /// that morning's station small above both rows): one line is drawn, the 2 is kept.
    @Test func twoLinesGivesWayToTheStation() throws {
        var look = RoundPreset.builtIn.first { $0.id == "twolines" }!.look
        #expect(try #require(face(look)).parts == ["33rd 4m", "WTC 7m"])
        look.showsFrom = true
        let face = try #require(face(look))
        #expect(face.parts == ["JSQ", "4 min", "33rd"] && face.pairs.isEmpty)
        #expect(face.spokenText.hasPrefix("From JSQ"))
        #expect(look.lines == 2 && look.lineCount == 1 && look.linesLimit == .station)
        look.showsFrom = false
        #expect(try #require(self.face(look)).parts == ["33rd 4m", "WTC 7m"], "Hiding the station brings the second line back")
    }
}

/// What makes a preview fade into the next one instead of changing in place.
@MainActor @Suite("Preview changes in place")
struct PreviewStyleKeyTests {
    @Test func rowsAndWordsComeAndGoInPlaceAndOnlyTheTypefaceFades() {
        let base = WidgetLook()
        var font = base, size = base, bold = base, stations = base
        font.font = .serif
        size.style.density = .large
        bold.style.boldTimes = true
        stations.style.boldStations = false
        #expect(font.styleKey != base.styleKey && size.styleKey != base.styleKey && bold.styleKey != base.styleKey && stations.styleKey != base.styleKey)
        // Everything that adds or removes a word, a train or a row is animated in place.
        let inPlace: [(String, (inout WidgetStyle) -> Void)] = [
            ("AM and PM", { $0.showsPeriod.toggle() }), ("after every time", { $0.showsPeriod = true; $0.periodOnEvery = true }),
            ("the arrival", { $0.showArrival.toggle() }), ("minutes", { $0.showsMinutes.toggle() }),
            ("units", { $0.showsMinutes = true; $0.showsUnits = false }), ("unit style", { $0.showsMinutes = true; $0.unitStyle = .short }),
            ("the ride", { $0.showsMinutes = true; $0.showsRide = true }), ("compact text", { $0.isCompact.toggle() }),
            ("trains", { $0.maxTimes = 2 }), ("skip", { $0.skipNext.toggle() }), ("the station", { $0.showsHeader.toggle() }),
            ("lines", { $0.lines = 1 }), ("fill", { $0.fillsRoom.toggle() }),
        ]
        for (name, change) in inPlace {
            var look = base
            change(&look.style)
            #expect(look != base && look.styleKey == base.styleKey, "\(name) changes in place")
        }

        var circle = RoundLook(), from = RoundLook(), roundFont = RoundLook()
        circle.showsCircle = false
        from.showsFrom = false
        roundFont.font = .rounded
        #expect(circle.styleKey == RoundLook().styleKey && from.styleKey == RoundLook().styleKey)
        #expect(roundFont.styleKey != RoundLook().styleKey)
        // Inline is drawn in the system's font: nothing fades the whole line.
        for preset in InlinePreset.builtIn {
            #expect(preset.look.styleKey == InlineLook().styleKey, "\(preset.name)")
        }
    }

    @Test func aChangeIsQuick() {
        #expect(PreviewMotion.duration == 0.25)
    }
}

/// The header's fade behind a pinned strip: fully on behind the dots, gone a little under them.
@Suite("The fade under a strip")
struct StripFadeTests {
    /// A strip `bar` points high ends `reachBelow` under its dots; the header is 150 high.
    private let bar: CGFloat = 120
    private var extent: HeaderFadeStyle.Extent { StripMetrics.fade.extent(header: 150, headerPadding: 8, bar: bar) }
    private var dotsLowerEdge: CGFloat { 150 + bar - PageDotMetrics.reachBelow }

    @Test func itIsMeasuredFromTheDotsAndEndsOnePaddingUnderThem() {
        #expect(StripMetrics.fade.pinned(header: 150, headerPadding: 8, bar: bar) == dotsLowerEdge)
        #expect(extent.height - dotsLowerEdge == 14, "Where the first row begins at rest, and no further")
        #expect(StripMetrics.fadeEnd == 14 && StripMetrics.fadeClear == 0)
    }

    @Test func itIsFullyOnFromTheDotsUpward() {
        #expect(extent.ramp == 14)
        #expect(extent.height - extent.ramp == dotsLowerEdge, "Nothing that scrolls is sharp across the dots or the names")
        let layers = StripMetrics.fade.layers(extent)
        #expect(layers.allSatisfy { $0.fullAbove <= 14 }, "Every blur is whole under the dots")
        // The standard ramp, measured the same way, would run 90 points up across the names and the cards.
        var standard = StripMetrics.fade
        standard.solidBelowEdge = nil
        let usual = standard.extent(header: 150, headerPadding: 8, bar: bar)
        #expect(usual.height - usual.ramp - dotsLowerEdge == -82)
    }

    @Test func theFirstRowStartsOnePaddingUnderTheDots() {
        // The strip's own frame ends 24 under the dots, so the page starts 10 higher than the strip's edge.
        #expect(StripMetrics.fade.firstContentGap(headerPadding: 8, hasBar: true) == -10)
    }

    @Test func everyOtherNumberIsTheStandardFades() {
        var fade = StripMetrics.fade
        fade.tail = 0
        fade.solidBelowEdge = nil
        fade.reachShare = HeaderFadeStyle.standard.reachShare
        #expect(fade == .standard)
    }
}

/// An issue update's date stands above its time, not beside it.
@Suite("Issue update stamps")
struct IssueStampTests {
    @Test func todayIsTheTimeAloneAndAnotherDayIsDateOverTime() {
        let calendar = PathTime.calendar
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 3, hour: 9, minute: 16))!
        let earlier = calendar.date(from: DateComponents(year: 2026, month: 12, day: 3, hour: 0, minute: 7))!
        let yesterday = calendar.date(from: DateComponents(year: 2026, month: 12, day: 2, hour: 23, minute: 54))!
        #expect(PathFormat.stampLines(earlier, now: now) == [CompactTimes.clockWithPeriod(earlier)])
        let lines = PathFormat.stampLines(yesterday, now: now)
        #expect(lines == [PathFormat.monthDay(yesterday), CompactTimes.clockWithPeriod(yesterday)], "Date first, time under it")
        #expect(lines.count == 2 && lines[0].contains("2") && lines[1].contains("11:54"))
    }
}
