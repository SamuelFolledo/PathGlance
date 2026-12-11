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
    /// Draws one card. The flag says whether it is the chosen one.
    @ViewBuilder let card: (Item, Bool) -> Card

    @State private var position = ScrollPosition(idType: Item.ID.self)
    /// The first card that is whole on screen.
    @State private var first = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var index: Int {
        items.firstIndex { $0.id == selection } ?? 0
    }

    var body: some View {
        let visible = metrics.visible(first: first, count: items.count)
        VStack(spacing: Theme.Spacing.sm) {
            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: metrics.spacing) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { place, item in
                        let isSelected = item.id == selection
                        card(item, isSelected)
                            .frame(width: metrics.itemWidth)
                            // A card that only peeks in is fainter as a whole.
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
            .contentMargins(.horizontal, metrics.sideMargin, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition($position)
            .scrollIndicators(.hidden)
            .onScrollGeometryChange(for: Int.self) { geometry in
                metrics.firstVisible(offset: geometry.contentOffset.x + geometry.contentInsets.leading, count: items.count)
            } action: { _, leading in
                withAnimation(reduceMotion ? nil : Theme.Motion.mark) { first = leading }
            }
            .onScrollPhaseChange { _, phase in
                if phase == .idle { settle() }
            }

            // A dot goes to its card and chooses it, as a tap on the card does. Under the
            // dots is the room their touch reaches down into (`PageDotMetrics.reachBelow`).
            PageDots(count: items.count, index: index, noun: noun, names: names) { place in
                if items.indices.contains(place), place != index { choose(place) }
            }
        }
        .onAppear { show(index, animated: false) }
        .onChange(of: selection) { show(index, animated: true) }
    }

    /// A tap: the card is chosen, and brought whole on screen if it was only peeking in.
    private func choose(_ place: Int) {
        selection = items[place].id
        show(place, animated: true)
    }

    /// Scrolls just far enough for card `place` to be whole on screen.
    private func show(_ place: Int, animated: Bool) {
        guard let leading = metrics.scrollTarget(showing: place, from: first, count: items.count) else { return }
        withAnimation(animated && !reduceMotion ? Theme.Motion.page : nil) {
            // By distance, not by card: asked to bring a far card to the leading edge
            // (a tap on a dot), the strip came to rest one card short.
            position.scrollTo(x: metrics.offset(leading: leading))
        }
    }

    /// The strip has come to rest. A chosen card that left the screen hands over to the
    /// nearest one still whole on it.
    private func settle() {
        if let chosen = metrics.handover(current: index, first: first, count: items.count) { selection = items[chosen].id }
    }
}
