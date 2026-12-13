import SwiftUI

// TODO: iOS-69 Carousel, PageDots, PageDotMetrics and StripMetrics move to FolledoUI. They depend on Theme only; the VoiceOver noun ("Preset", "Notice") is already a parameter. Carousel asks Identifiable of its items today; ask only Hashable, as the pager will.
/// The row of dots under something that pages: one per page, the current one solid.
/// Hidden when there is only one page.
///
/// With `onSelect` each dot is a button that goes to its page. A dot stays 6 points
/// across; what takes the touch is a column as wide as the dots' pitch and
/// `PageDotMetrics.hitHeight` tall around it. Sideways and upward that room stands out
/// past the row's own frame, so nothing beside or above the row moves. Downward it is
/// real room, `PageDotMetrics.reachBelow`, which whoever places the row takes back (see
/// `Carousel` and the Widget tab's pinned strip): a touch below a pinned bar's own frame
/// goes to what scrolls under it, so the room has to be inside the bar.
struct PageDots: View {
    let count: Int
    let index: Int
    /// What a page is called, for VoiceOver: "Notice 2 of 3".
    var noun = "Page"
    /// Each page's own name, read after its number: "Preset 2 of 17, Packed".
    var names: [String] = []
    /// A dot was tapped. Without it the dots only show where things stand.
    var onSelect: ((Int) -> Void)?

    var body: some View {
        if count > 1 {
            if let onSelect {
                HStack(spacing: 0) {
                    ForEach(0..<count, id: \.self) { dot in
                        Button {
                            onSelect(dot)
                        } label: {
                            Circle()
                                .fill(dot == index ? AnyShapeStyle(.primary) : AnyShapeStyle(.tertiary))
                                .frame(width: PageDotMetrics.dot, height: PageDotMetrics.dot)
                                // The first and last dots take the touch a little past
                                // the row's ends too.
                                .padding(.leading, PageDotMetrics.sidePadding(dot: dot, count: count).leading)
                                .padding(.trailing, PageDotMetrics.sidePadding(dot: dot, count: count).trailing)
                                .padding(.top, PageDotMetrics.reachAbove)
                                .padding(.bottom, PageDotMetrics.reachBelow)
                                .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(PageDotMetrics.label(noun: noun, page: dot, count: count, names: names))
                        .accessibilityAddTraits(dot == index ? .isSelected : [])
                        .accessibilityIdentifier("pageDot-\(dot)")
                    }
                }
                // Laid out as the bare dots are: the room the touch takes is given back.
                .padding(.horizontal, -PageDotMetrics.endReach)
                .padding(.top, -PageDotMetrics.reachAbove)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("pageDots")
            } else {
                HStack(spacing: PageDotMetrics.spacing) {
                    ForEach(0..<count, id: \.self) { dot in
                        Circle()
                            .fill(dot == index ? AnyShapeStyle(.primary) : AnyShapeStyle(.tertiary))
                            .frame(width: PageDotMetrics.dot, height: PageDotMetrics.dot)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(PageDotMetrics.place(noun: noun, index: index, count: count))
            }
        }
    }
}

/// Cards in a row at the size and spacing `metrics` gives them, several whole on screen at
/// once and a sliver of the next at each edge. Tap a card to choose it; swipe and the row
/// snaps to cards. Dots under the row say which one is chosen.
///
/// The choice does not follow the scrolling: it only moves when the chosen card has left
/// the screen, and then to the nearest card still whole on it (`StripMetrics.chosen`),
/// once the swipe has come to rest, so whatever the choice drives is not redone for every
/// card that passes.
///
/// On a page whose two sides differ (a phone on its side: the sensor housing is at one
/// of them, `PageSides`) the strip is still drawn from edge to edge, but it rests
/// inside the page's usable area, with the same peek at both sides (`StripRest`). The
/// cards keep the size `metrics` gives them, there as everywhere.
// TODO: iOS-65 In FolledoUI the carousel's items keep their size by default (confirmed by the owner, 2026-12-12); stretching to fill is a caller's opt-in, not built here.
struct Carousel<Item: Identifiable, Card: View>: View {
    let items: [Item]
    @Binding var selection: Item.ID
    let metrics: StripMetrics
    /// Room kept above and below the cards for what a card draws past its own frame
    /// (its backdrop, the ring round the chosen one): a scroll view cuts off the rest.
    var overflow: CGFloat = 0
    var noun = "Page"
    /// Each card's name, for the dot that goes to it.
    var names: [String] = []
    /// The page's margin, inside its sides: where the usable area begins and ends.
    var margin = Theme.Spacing.contentSide
    /// Draws one card. The flag says whether it is the chosen one.
    @ViewBuilder let card: (Item, Bool) -> Card

    @State private var position = ScrollPosition(idType: Item.ID.self)
    /// The first card that is whole on screen.
    @State private var first = 0
    /// The strip's own width, and the cards whole in the usable area (`StripRest`).
    @State private var width: CGFloat = 0
    @State private var whole: Range<Int>?
    /// How far the strip is scrolled, as its scroll view last said. A plain box: it
    /// changes with every point, and nothing is drawn again for it.
    @State private var scrolled = StripOffsetBox()
    /// Its size changed and it has not been put back at the chosen card yet: no swipe
    /// that comes to rest meanwhile chooses (`PagerTurn`, 2026-12-13).
    @State private var turn = PagerTurn()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.pageSides) private var sides
    /// How the peeks show beside the housing: a debug comparison (`StripPeek`).
    @Environment(\.stripPeek) private var peekMode

    private var index: Int {
        items.firstIndex { $0.id == selection } ?? 0
    }

    /// Where the strip rests beside the sensor housing; `nil` where the page's two
    /// sides are alike (upright, an iPad), and the strip is laid out as `metrics` says.
    private var rest: StripRest? {
        guard sides.leading != sides.trailing, width > 0 else { return nil }
        return StripRest(width: width, leading: sides.leading + margin, trailing: sides.trailing + margin, itemWidth: metrics.itemWidth,
                         baseSpacing: metrics.spacing, basePeek: max(metrics.sideMargin - metrics.spacing, 0), count: items.count, peekMode: peekMode)
    }

    var body: some View {
        let rest = rest
        let visible = rest.map { whole ?? $0.wholeCards(at: scrolled.offset) } ?? metrics.visible(first: first, count: items.count)
        VStack(spacing: Theme.Spacing.sm) {
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: rest?.spacing ?? metrics.spacing) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { place, item in
                        let isSelected = item.id == selection
                        card(item, isSelected)
                            .frame(width: metrics.itemWidth)
                            // A card that only peeks in is fainter as a whole; one that is
                            // whole and not chosen looks like any other.
                            .opacity(StripMetrics.opacity(isFullyVisible: visible.contains(place)))
                            .contentShape(.rect)
                            // The chosen card keeps its own controls; any other is one button.
                            .onTapGesture {
                                if !isSelected { choose(place) }
                            }
                    }
                }
                // On the row itself, before anything wraps it: wrapped, the whole row is
                // the one target and every swipe snaps back to the start.
                .scrollTargetLayout()
                .padding(.vertical, overflow)
            }
            .contentMargins(.leading, rest?.leading ?? metrics.sideMargin, for: .scrollContent)
            .contentMargins(.trailing, rest?.trailing ?? metrics.sideMargin, for: .scrollContent)
            .scrollTargetBehavior(rest.map { AnyScrollTargetBehavior(StripRestBehavior(rest: $0)) } ?? AnyScrollTargetBehavior(.viewAligned))
            .scrollPosition($position)
            .scrollIndicators(.hidden)
            // Debug comparison only: the wider side's peek faded down to the other's.
            .mask { StripPeekMask(hidden: rest?.hidden ?? (0, 0)) }
            // Every card fits: there is nothing to scroll to.
            .scrollDisabled(rest?.fitsAll == true)
            .onGeometryChange(for: CGFloat.self) { $0.size.width.rounded() } action: { old, new in
                width = new
                guard old > 0, old != new else { return }
                // Turned or resized: back to the chosen card once the new size is laid
                // out, whatever the strip says meanwhile.
                turn.sizeChanged()
                DispatchQueue.main.asyncAfter(deadline: .now() + PagerTurn.settleDelay) { realignIfDue() }
            }
            .onScrollGeometryChange(for: Int.self) { geometry in
                metrics.firstVisible(offset: geometry.contentOffset.x + geometry.contentInsets.leading, count: items.count)
            } action: { _, leading in
                withAnimation(reduceMotion ? nil : Theme.Motion.mark) { first = leading }
            }
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                (geometry.contentOffset.x + geometry.contentInsets.leading).rounded()
            } action: { _, offset in
                scrolled.offset = offset
                guard let rest else { return }
                let cards = rest.wholeCards(at: offset)
                if cards != whole { withAnimation(reduceMotion ? nil : Theme.Motion.mark) { whole = cards } }
            }
            .onScrollPhaseChange { _, phase in
                turn.phase(isFinger: phase == .interacting || phase == .tracking, isMoving: phase != .idle)
                guard phase == .idle else { return }
                if turn.needsRealign { realignIfDue() } else if turn.choosesOnRest() { settle() }
            }

            // A dot goes to its card and chooses it, as a tap on the card does. Under the
            // dots is the room their touch reaches down into (`PageDotMetrics.reachBelow`).
            PageDots(count: items.count, index: index, noun: noun, names: names) { place in
                if items.indices.contains(place), place != index { choose(place) }
            }
        }
        .onAppear {
            show(index, animated: false)
            // Drawn anew (on its side the Widget tab's strip moves from the header into
            // the page): its scroll view may not take that first place, so it is put at
            // the chosen card again once laid out, and nothing chooses meanwhile.
            turn.sizeChanged()
            DispatchQueue.main.asyncAfter(deadline: .now() + PagerTurn.settleDelay) { realignIfDue() }
        }
        .onChange(of: selection) { show(index, animated: true) }
        // Turned on its side, to the other side or back: the strip takes its rest for
        // the room there is, with the chosen card whole.
        .onChange(of: rest) { _, rest in
            whole = rest?.wholeCards(at: scrolled.offset)
            align(to: rest)
        }
    }

    /// A tap: the card is chosen, and brought whole on screen if it was only peeking in.
    private func choose(_ place: Int) {
        selection = items[place].id
        show(place, animated: true)
    }

    /// Scrolls just far enough for card `place` to be whole on screen.
    private func show(_ place: Int, animated: Bool) {
        if let rest {
            guard let offset = rest.rest(showing: place, from: scrolled.offset) else { return }
            withAnimation(animated && !reduceMotion ? Theme.Motion.page : nil) {
                // Counted from the content's own start: the scroll view takes its
                // leading margin off itself (measured 2026-12-12).
                position.scrollTo(x: offset)
            }
            return
        }
        guard let leading = metrics.scrollTarget(showing: place, from: first, count: items.count) else { return }
        withAnimation(animated && !reduceMotion ? Theme.Motion.page : nil) {
            // By distance, not by card: asked to bring a far card to the leading edge
            // (a tap on a dot), the strip came to rest one card short.
            position.scrollTo(x: metrics.offset(leading: leading))
        }
    }

    /// The room changed under the strip: it is put at a rest of the new room, the
    /// chosen card whole, without an animation of its own.
    private func align(to rest: StripRest?) {
        if let rest {
            let offset = rest.rest(showing: index, from: scrolled.offset) ?? rest.rest(nearest: scrolled.offset)
            position.scrollTo(x: offset)
        } else {
            let leading = metrics.first(showing: index, from: metrics.firstVisible(offset: scrolled.offset, count: items.count), count: items.count)
            position.scrollTo(x: metrics.offset(leading: leading))
        }
    }

    /// Puts the strip back at the chosen card after a change of size, unless a finger
    /// still has it (then when it lets go).
    private func realignIfDue() {
        guard turn.realignsNow else { return }
        align(to: rest)
        turn.realigned()
    }

    /// The strip has come to rest. A chosen card that left the screen hands over to the
    /// nearest one still whole on it.
    private func settle() {
        guard !turn.ignoresPlace else { return }
        if let rest {
            if let chosen = rest.handover(current: index, at: scrolled.offset) { selection = items[chosen].id }
            return
        }
        if let chosen = metrics.handover(current: index, first: first, count: items.count) { selection = items[chosen].id }
    }
}

/// What of a strip shows at its screen edges: all of it, unless a side is to be hidden
/// (`StripRest.hidden`), which then fades out over a short distance.
private struct StripPeekMask: View {
    let hidden: (leading: CGFloat, trailing: CGFloat)
    /// The fade at a hidden side.
    static let fade: CGFloat = 12

    var body: some View {
        HStack(spacing: 0) {
            side(hidden.leading, from: .clear, to: .black)
            Color.black
            side(hidden.trailing, from: .black, to: .clear)
        }
    }

    @ViewBuilder
    private func side(_ hide: CGFloat, from: Color, to: Color) -> some View {
        if hide > 0 {
            let fade = min(StripPeekMask.fade, hide)
            HStack(spacing: 0) {
                if from == .clear { Color.clear.frame(width: hide - fade) }
                LinearGradient(colors: [from, to], startPoint: .leading, endPoint: .trailing).frame(width: fade)
                if to == .clear { Color.clear.frame(width: hide - fade) }
            }
        }
    }
}

extension EnvironmentValues {
    /// How a strip beside the sensor housing shows its peeks (`StripPeek`): a debug
    /// comparison set at the app's root, `asBuilt` otherwise.
    @Entry var stripPeek = StripPeek.asBuilt
}

/// How far a strip is scrolled, kept beside its view without drawing it again.
private final class StripOffsetBox {
    var offset: CGFloat = 0
}

/// A swipe on a strip comes to rest at one of `StripRest`'s rests.
private struct StripRestBehavior: ScrollTargetBehavior {
    let rest: StripRest

    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        // A target is counted from the content's own start, as the strip's rests are
        // (measured 2026-12-12: the scroll view takes its leading margin off itself).
        target.rect.origin.x = rest.rest(nearest: target.rect.origin.x)
    }
}
