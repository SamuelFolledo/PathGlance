import SwiftUI

/// Where the cards of a preset strip sit, so that they are drawn at the size and spacing
/// the widgets have on the lock screen: two Rectangles, four Rounds or one Inline line
/// across the screen, and only a sliver of the next card at each edge.
///
/// Measured from the owner's lock screen photo of 2026-12-02 (a 440-point-wide phone, two
/// Rectangle widgets side by side): the first widget's text starts 43.7 points in and the
/// second's 196 points after it. With the widget 172 points wide, as iOS documents for
/// that phone, that is 36 points clear at each side and 24 between the two. The four
/// Round slots share the same band. Other phones keep the side margin's share of the width.
struct StripMetrics: Equatable {
    /// One card's width and height: the widget's own, in points.
    var itemWidth: CGFloat
    var itemHeight: CGFloat
    /// Between two cards.
    var spacing: CGFloat
    /// Left clear at each side of the screen when the strip is at rest.
    var sideMargin: CGFloat
    /// How many cards are whole on screen at rest.
    var perScreen: Int

    /// From one card's leading edge to the next one's.
    var pitch: CGFloat { itemWidth + spacing }

    /// The photo's screen width and the room it left at each side of the widgets.
    static let photoWidth: CGFloat = 440
    static let photoMargin: CGFloat = 36
    /// Cards never touch, however narrow the phone.
    static let leastSpacing: CGFloat = 8
    /// Between two Inline lines: the next one only just shows.
    static let inlineSpacing: CGFloat = 12
    /// The Inline line itself, and the room kept above and below it inside the chosen
    /// one's outline and outside it: the line alone was too short to swipe with ease.
    static let inlineLineHeight: CGFloat = 28
    static let inlinePadding: CGFloat = 8
    static let inlineOverflow: CGFloat = 6
    /// How tall the Inline strip's swipe area is at least: the outlined line and the
    /// room round it, without counting the name under it.
    static var inlineSwipeHeight: CGFloat { inlineLineHeight + 2 * inlinePadding + 2 * inlineOverflow }

    /// The header's fade behind a pinned strip: fully on from the dots' lower edge
    /// upward, so that nothing that scrolls up under the strip can be read across the
    /// dots or the names, and gone one vertical padding under the dots, where the first
    /// row begins at rest. What scrolls fades out under the dots and nowhere higher.
    ///
    /// Three things differ from the standard, all because of what the strip is. Its
    /// lower edge is `PageDotMetrics.reachBelow` under the dots (room for a touch on a
    /// dot), so that room is the bar's `tail` and everything is measured from the dots.
    /// The standard ramp takes the bottom third of all that is pinned, which here would
    /// run up across the names and the cards with the rows behind them part sharp; the
    /// strip's ramp lies wholly under the dots instead (`solidBelowEdge`). And since
    /// that leaves the ramp only the room under the dots, it takes all of the padding
    /// and not three quarters of it: 14 points, the longest it can be without touching
    /// a row at rest (a row's own text begins 16 points further down).
    static let fade: HeaderFadeStyle = {
        var style = HeaderFadeStyle.standard
        style.tail = PageDotMetrics.reachBelow
        style.solidBelowEdge = fadeClear
        style.reachShare = 1
        return style
    }()
    /// How far under the dots the fade is still fully on, and where it ends.
    static let fadeClear: CGFloat = 0
    static var fadeEnd: CGFloat { fade.reach }

    /// The rectangular lock screen widget's slot: a little larger on the widest phones.
    /// This is the size iOS documents, and what the cards across the screen are spaced by.
    static func rectangleSize(screenWidth: CGFloat) -> CGSize {
        screenWidth >= 430 ? CGSize(width: 172, height: 76) : CGSize(width: 160, height: 72)
    }

    /// The room the Rectangle widget's own view is laid out in: its slot less the margin
    /// at each side, 156 by 60 points on the widest phones (the owner's decision,
    /// 2026-12-04, from their lock screen photos). What fits in a line is decided in
    /// this width, in the preview as on the lock screen. The 144 by 56 of other phones
    /// is the same 8 points taken from their slot, not measured.
    static func rectangleContentSize(screenWidth: CGFloat) -> CGSize {
        let slot = rectangleSize(screenWidth: screenWidth)
        return CGSize(width: slot.width - 2 * contentMargin, height: slot.height - 2 * contentMargin)
    }

    /// The round lock screen widget's slot: a little larger on the widest phones. This
    /// is the size iOS documents, and what the four slots across the screen are spaced by.
    static func roundSize(screenWidth: CGFloat) -> CGFloat {
        screenWidth >= 430 ? 76 : 72
    }

    /// What iOS keeps clear inside a lock screen widget's slot, at every side: the
    /// widget's own view, its dim circle included, is drawn in what is left. Measured on
    /// the owner's lock screen (`marketing/lockscreen/lock-round.png`, 3x, 2026-12-02):
    /// the Round widget's circle is 180 pixels across, 60 points in a 76-point slot. The
    /// Rectangle in the same photo starts its text 7.7 points inside its slot and its top
    /// row is 155 points wide. This one number sets both previews' room.
    static let contentMargin: CGFloat = 8

    /// The circle the Round widget really draws in: its slot less the margin at each side.
    /// The widget's text is laid out in this, which is why it fills the circle.
    static func roundContentSize(screenWidth: CGFloat) -> CGFloat {
        roundSize(screenWidth: screenWidth) - 2 * contentMargin
    }

    static func make(_ shape: WidgetShape, screenWidth: CGFloat) -> StripMetrics {
        switch shape {
        case .rectangle:
            let size = rectangleSize(screenWidth: screenWidth)
            return row(width: size.width, height: size.height, perScreen: 2, screenWidth: screenWidth)
        case .round:
            // Four slots across, as on the lock screen; the circle drawn in each is smaller.
            let size = roundSize(screenWidth: screenWidth)
            var metrics = row(width: size, height: size, perScreen: 4, screenWidth: screenWidth)
            metrics.itemHeight = roundContentSize(screenWidth: screenWidth)
            return metrics
        case .inline:
            // The line above the clock: one, centered, nearly as wide as the screen.
            let width = InlineRoom.lineWidth(screenWidth: screenWidth)
            return StripMetrics(itemWidth: width, itemHeight: inlineLineHeight, spacing: inlineSpacing, sideMargin: max((screenWidth - width) / 2, 0), perScreen: 1)
        }
    }

    /// `perScreen` cards of `width` spread over the band the lock screen gives its widgets.
    private static func row(width: CGFloat, height: CGFloat, perScreen: Int, screenWidth: CGFloat) -> StripMetrics {
        let count = CGFloat(perScreen)
        var margin = (screenWidth * photoMargin / photoWidth).rounded()
        var spacing = (screenWidth - 2 * margin - count * width) / (count - 1)
        if spacing < leastSpacing {
            // A narrow phone: keep the cards their real size and take the room from the sides.
            spacing = leastSpacing
            margin = max((screenWidth - count * width - (count - 1) * spacing) / 2, 0)
        }
        return StripMetrics(itemWidth: width, itemHeight: height, spacing: spacing, sideMargin: margin, perScreen: perScreen)
    }

    /// The first card that is whole on screen when the strip has been scrolled `offset`
    /// points from its start.
    func firstVisible(offset: CGFloat, count: Int) -> Int {
        guard pitch > 0 else { return 0 }
        return min(max(Int((offset / pitch).rounded()), 0), max(count - perScreen, 0))
    }

    /// How far the strip is scrolled when card `leading` is the first whole one: the
    /// reverse of `firstVisible`, less the side margin the strip starts inset by.
    func offset(leading: Int) -> CGFloat {
        CGFloat(max(leading, 0)) * pitch - sideMargin
    }

    /// The cards that are whole on screen when `first` leads them.
    func visible(first: Int, count: Int) -> Range<Int> {
        let start = min(max(first, 0), max(count - perScreen, 0))
        return start..<min(start + perScreen, count)
    }

    /// Which card is chosen once the strip rests: the one that was, while it is still
    /// whole on screen. Gone off the left, the leftmost whole card takes over; gone off
    /// the right, the rightmost whole one (never the card that only peeks in).
    static func chosen(current: Int, visible: Range<Int>) -> Int {
        guard !visible.isEmpty else { return current }
        return min(max(current, visible.lowerBound), visible.upperBound - 1)
    }

    /// The card that should lead the strip so that card `index` is whole on screen,
    /// moving the strip as little as possible from where `first` leads it.
    func first(showing index: Int, from first: Int, count: Int) -> Int {
        var start = first
        if index < first { start = index } else if index >= first + perScreen { start = index - perScreen + 1 }
        return min(max(start, 0), max(count - perScreen, 0))
    }

    /// How see-through a whole card is: one that only peeks in at an edge is faded.
    static func opacity(isFullyVisible: Bool) -> Double { isFullyVisible ? 1 : 0.4 }

    /// How solid the grey circle behind a Round preview is: the dim circle iOS draws.
    /// With "Show a background" off it thins out but never goes: the eye still needs to
    /// see where the widget ends. The text is drawn over it at full strength either way.
    static func circleOpacity(showsBackground: Bool) -> Double { showsBackground ? 0.35 : 0.15 }

    /// How far the chosen Rectangle card's outline stands outside the widget's own
    /// frame: a third of the gap, so it never reaches the card beside it.
    var outlineOutset: CGFloat { min(spacing / 3, 8) }

    /// The card to bring to the leading edge so that card `place` is whole on screen, or
    /// `nil` when the strip does not have to move.
    func scrollTarget(showing place: Int, from first: Int, count: Int) -> Int? {
        let leading = self.first(showing: place, from: first, count: count)
        guard leading != first, (0..<count).contains(leading) else { return nil }
        return leading
    }

    /// The strip has come to rest with card `first` leading: the card the choice passes
    /// to when the chosen one has left the screen, or `nil` when it stays.
    func handover(current: Int, first: Int, count: Int) -> Int? {
        let chosen = StripMetrics.chosen(current: current, visible: visible(first: first, count: count))
        guard chosen != current, (0..<count).contains(chosen) else { return nil }
        return chosen
    }
}
