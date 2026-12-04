import SwiftUI

/// The row of dots under something that pages: one per page, the current one solid.
/// Hidden when there is only one page.
struct PageDots: View {
    let count: Int
    let index: Int
    /// What a page is called, for VoiceOver: "Notice 2 of 3".
    var noun = "Page"

    var body: some View {
        if count > 1 {
            HStack(spacing: 6) {
                ForEach(0..<count, id: \.self) { dot in
                    Circle()
                        .fill(dot == index ? AnyShapeStyle(.primary) : AnyShapeStyle(.tertiary))
                        .frame(width: 6, height: 6)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(noun) \(index + 1) of \(count)")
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

            PageDots(count: items.count, index: index, noun: noun)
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
        let leading = metrics.first(showing: place, from: first, count: items.count)
        guard leading != first, items.indices.contains(leading) else { return }
        withAnimation(animated && !reduceMotion ? Theme.Motion.page : nil) {
            position.scrollTo(id: items[leading].id, anchor: .leading)
        }
    }

    /// The strip has come to rest. A chosen card that left the screen hands over to the
    /// nearest one still whole on it.
    private func settle() {
        let chosen = StripMetrics.chosen(current: index, visible: metrics.visible(first: first, count: items.count))
        if chosen != index, items.indices.contains(chosen) { selection = items[chosen].id }
    }
}
