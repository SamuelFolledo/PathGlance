import CoreGraphics
import Foundation

/// Where a strip of cards that scrolls sideways comes to rest inside the usable part of
/// a screen whose one side has the sensor housing (a phone on its side), which cards are
/// whole there, and which only peek in.
///
/// The strip itself is drawn from one edge of the screen to the other, under the
/// housing too: "horizontally scrolling items with peeks … can always go past safe
/// area" (the owner, 2026-12-12). Only where it rests is kept inside the **usable
/// area**, which is the page's own (`PageSides.edges`): from the housing's inset and a
/// margin on the housing's side to a margin from the screen's edge on the other.
///
/// - **At the first card** the strip rests with that card's leading edge at the usable
///   area's leading edge, whole and clear of the housing; **at the last**, with its
///   trailing edge at the trailing edge.
/// - **In between** the whole cards are centred in the usable area and the card before
///   and the card after peek in by the same amount, measured inside the usable area.
/// - **The gap between cards may grow** to make that peek the one the strip has upright
///   (`basePeek`), to twice the upright gap by choice and two and a half times at the
///   most (`preferredGrowth`, `mostGrowth`; the owner: "dont grow the spacing more than
///   2x or 2.5x"). Past that the gap stays at twice and the peeks are what is left,
///   still equal. **Cards are never resized**: they keep the size they have upright.
/// - **When every card fits** in the usable area there is nothing to scroll and nothing
///   peeks: the cards stand from the leading edge on, left to right, at the upright gap.
/// - **A card is a peek** while any of it is outside the usable area (`isPeek`), and
///   only then is it drawn faded. A card that is whole and not chosen looks like any
///   other that is not chosen.
// TODO: iOS-65 FolledoUI's carousel rests inside the page's usable area and may draw past it; its items keep their size by default (confirmed by the owner, 2026-12-12) and stretching to fill is the caller's opt-in, which nothing here does.
/// How a strip beside the sensor housing shows its peeks: a choice in debug builds only,
/// for the owner to compare (2026-12-13: "I want to know how symmetric would look like.
/// Can you add a settings item for me to see the other options?"). Never stored.
enum StripPeek: String, CaseIterable, Identifiable, Equatable, Sendable {
    /// Equal peeks inside the usable area; the strip runs on to the screen's edges, so
    /// more of the neighbour shows on the housing's side.
    case asBuilt
    /// The same, with the strip faded out at the housing's side where the content edge
    /// is, so the same amount shows past the usable area at both sides.
    case fadeAtHousing
    /// The rests between the two ends moved towards the housing by half the difference
    /// of the two sides, so the neighbours show by the same amount up to both screen edges.
    case equalOnScreen

    var id: String { rawValue }
}

struct StripRest: Equatable, Sendable {
    /// The strip's whole width: the screen's.
    var width: CGFloat
    /// From the strip's leading edge to where content may begin, and from where it has
    /// to end to the strip's trailing edge.
    var leading: CGFloat
    var trailing: CGFloat
    /// One card's width, as upright.
    var itemWidth: CGFloat
    /// The gap between two cards upright.
    var baseSpacing: CGFloat
    /// How much of a neighbour shows at an edge upright.
    var basePeek: CGFloat
    var count: Int
    /// How the peeks show (debug builds compare; `asBuilt` otherwise).
    var peekMode = StripPeek.asBuilt

    /// A peek narrower than this does not read as a card.
    static let leastPeek: CGFloat = 12
    /// The gap grows to this many times the upright gap by choice, and to no more than
    /// `mostGrowth` times when that brings the peek to the upright one exactly.
    static let preferredGrowth: CGFloat = 2
    static let mostGrowth: CGFloat = 2.5
    /// Positions are rounded to pixels.
    static let slack: CGFloat = 0.5

    /// The width content rests in.
    var usable: CGFloat { max(0, width - leading - trailing) }

    /// Every card fits in the usable area at the upright gap: nothing scrolls or peeks.
    var fitsAll: Bool {
        count <= 0 || CGFloat(count) * itemWidth + CGFloat(count - 1) * baseSpacing <= usable + StripRest.slack
    }

    /// How many cards are whole at a rest between the two ends: as many as fit with a
    /// gap at each side and at least the least peek beyond it. Never fewer than one.
    var whole: Int {
        guard !fitsAll else { return max(count, 0) }
        guard itemWidth + baseSpacing > 0 else { return 1 }
        let fit = Int(((usable - baseSpacing - 2 * StripRest.leastPeek) / (itemWidth + baseSpacing)).rounded(.down))
        return min(max(fit, 1), max(count - 1, 1))
    }

    /// The room in the usable area the whole cards leave, for the gaps and two peeks.
    private var spare: CGFloat { max(0, usable - CGFloat(whole) * itemWidth) }

    /// The gap between two cards here.
    var spacing: CGFloat {
        guard !fitsAll else { return baseSpacing }
        // The gap that would leave exactly the upright peek at each side.
        let wanted = (spare - 2 * max(basePeek, StripRest.leastPeek)) / CGFloat(whole + 1)
        if wanted <= baseSpacing { return baseSpacing }
        return wanted <= baseSpacing * StripRest.mostGrowth ? wanted : baseSpacing * StripRest.preferredGrowth
    }

    /// How much of the card before and of the card after shows inside the usable area
    /// at a rest between the two ends: the same at both sides.
    var peek: CGFloat {
        fitsAll ? 0 : max(0, (spare - CGFloat(whole + 1) * spacing) / 2)
    }

    /// How far the rests between the two ends are moved on (towards the leading side)
    /// for the neighbours to show equally up to both screen edges: half the difference
    /// of the two sides. Zero unless asked (`equalOnScreen`).
    var shift: CGFloat {
        peekMode == .equalOnScreen ? (leading - trailing) / 2 : 0
    }

    /// How much of the strip is hidden at each screen edge, under a fade: past the
    /// usable area, the wider side keeps only as much as the narrower one shows. Zero
    /// unless asked (`fadeAtHousing`).
    var hidden: (leading: CGFloat, trailing: CGFloat) {
        guard peekMode == .fadeAtHousing else { return (0, 0) }
        return (max(0, leading - trailing), max(0, trailing - leading))
    }

    /// How much of the neighbour before and of the one after shows on screen at a rest
    /// between the two ends, from the screen's edges (with what a fade hides taken off).
    var onScreenPeeks: (leading: CGFloat, trailing: CGFloat) {
        let hide = hidden
        return (peek + leading - shift - hide.leading, peek + trailing + shift - hide.trailing)
    }

    /// From one card's leading edge to the next one's.
    var pitch: CGFloat { itemWidth + spacing }

    /// How far the strip can be scrolled: the last card's trailing edge at the usable
    /// area's trailing edge.
    var farthest: CGFloat {
        max(0, CGFloat(count) * itemWidth + CGFloat(max(count - 1, 0)) * spacing - usable)
    }

    /// Every place the strip rests, as how far it is scrolled, from the start on: the
    /// first card at the leading edge; then each rest with a peek at both sides; then
    /// the last card at the trailing edge.
    var offsets: [CGFloat] {
        guard !fitsAll, farthest > StripRest.slack else { return [0] }
        var all: [CGFloat] = [0]
        var lead = 1
        while lead + whole < count {
            let offset = CGFloat(lead) * pitch - peek - spacing + shift
            if offset > (all.last ?? 0) + StripRest.slack, offset < farthest - StripRest.slack { all.append(offset) }
            lead += 1
        }
        all.append(farthest)
        return all
    }

    /// The rest nearest to `offset`: where a swipe that would end there comes to rest.
    func rest(nearest offset: CGFloat) -> CGFloat {
        offsets.min { abs($0 - offset) < abs($1 - offset) } ?? 0
    }

    /// Where card `index` begins and ends in the usable area while the strip is
    /// scrolled by `offset`: zero is the usable area's leading edge.
    func span(of index: Int, at offset: CGFloat) -> ClosedRange<CGFloat> {
        let start = CGFloat(index) * pitch - offset
        return start...(start + itemWidth)
    }

    /// How much of card `index` is inside the usable area, from 0 to 1.
    func visibleShare(of index: Int, at offset: CGFloat) -> CGFloat {
        guard itemWidth > 0 else { return 0 }
        let span = span(of: index, at: offset)
        return min(max((min(span.upperBound, usable) - max(span.lowerBound, 0)) / itemWidth, 0), 1)
    }

    /// Whether card `index` only peeks in: any of it is outside the usable area (which
    /// reaches `shift` further on the leading side when the rests are moved that way).
    func isPeek(_ index: Int, at offset: CGFloat) -> Bool {
        let span = span(of: index, at: offset)
        return span.lowerBound < -max(shift, 0) - StripRest.slack || span.upperBound > usable + max(-shift, 0) + StripRest.slack
    }

    /// The cards that are whole inside the usable area while the strip is scrolled by
    /// `offset`.
    func wholeCards(at offset: CGFloat) -> Range<Int> {
        guard count > 0 else { return 0..<0 }
        guard let first = (0..<count).first(where: { !isPeek($0, at: offset) }) else { return 0..<0 }
        var end = first
        while end < count, !isPeek(end, at: offset) { end += 1 }
        return first..<end
    }

    /// Where to scroll for card `index` to be whole, moving the strip as little as
    /// possible from `offset`; `nil` when it is whole where the strip stands.
    func rest(showing index: Int, from offset: CGFloat) -> CGFloat? {
        guard (0..<count).contains(index), isPeek(index, at: offset) else { return nil }
        return offsets.filter { !isPeek(index, at: $0) }.min { abs($0 - offset) < abs($1 - offset) }
    }

    /// The card the choice passes to when the strip has come to rest at `offset` and
    /// the chosen one, `current`, is no longer whole: the nearest whole one. `nil` when
    /// the choice stays.
    func handover(current: Int, at offset: CGFloat) -> Int? {
        let whole = wholeCards(at: offset)
        guard !whole.isEmpty else { return nil }
        let chosen = min(max(current, whole.lowerBound), whole.upperBound - 1)
        return chosen == current ? nil : chosen
    }
}
