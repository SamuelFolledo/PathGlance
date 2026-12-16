import SwiftUI

// TODO: iOS-69 UnderlineTabs moves to FolledoUI with its pager (see TrainsView.pages). It depends on Theme.Motion.mark and the app's tint; the package version takes those from its theme, and the detail line's colour stays a parameter.
/// One tab of `UnderlineTabs`: a name, and optionally a second line under it.
struct UnderlineTab<ID: Hashable>: Identifiable {
    let id: ID
    var title: String
    /// Stacked under the title, never beside it.
    var detail: String?
    /// The detail's colour. It keeps its hue on an unselected tab, only quieter.
    var detailColor: Color = .secondary
    /// What VoiceOver says for the title.
    var spokenTitle: String
}

/// Tabs as plain text on a hairline, the selected one underlined in the brand colour.
/// Not a segmented control and not pills.
///
/// Given a pager's `progress`, the underline follows a swipe as it happens, in
/// proportion, and the name emphasised changes as the swipe passes half-way
/// (`TabSlide`). A tap on a tab moves the underline as it always did.
struct UnderlineTabs<ID: Hashable>: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let tabs: [UnderlineTab<ID>]
    let selection: ID?
    /// The pager these tabs turn, when it reports its swipes.
    var progress: PagerProgress?
    let onSelect: (ID) -> Void

    /// The tab whose name is emphasised: the one a swipe in flight is nearest, else the selection.
    private var emphasized: ID? {
        if let leading = progress?.leading, tabs.indices.contains(
            leading
        ) { return tabs[leading].id }
        return selection
    }

    var body: some View {
        let emphasized = emphasized
        HStack(alignment: .bottom, spacing: 0) {
            ForEach(tabs) { tab in
                let isSelected = tab.id == selection
                let isEmphasized = tab.id == emphasized
                Button {
                    onSelect(tab.id)
                } label: {
                    VStack(spacing: 1) {
                        Text(tab.title)
                            .font(.body.weight(.bold))
                            .foregroundStyle(isEmphasized ? .primary : .secondary)
                        if let detail = tab.detail {
                            Text(detail)
                                .font(.footnote)
                                .monospacedDigit()
                                .foregroundStyle(tab.detailColor)
                                .saturation(isEmphasized ? 1 : 0.6)
                                .opacity(isEmphasized ? 1 : 0.6)
                                .contentTransition(.numericText())
                        }
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity)
                    .padding(.top, Theme.Spacing.xs)
                    .padding(.bottom, Theme.Spacing.sm)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.spokenTitle)
                .accessibilityValue(tab.detail ?? "")
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
        .background(alignment: .bottom) { Divider() }
        .overlay {
            if let index = tabs.firstIndex(where: { $0.id == selection }) {
                UnderlineIndicator(progress: progress, index: index, count: tabs.count)
            }
        }
        .animation(reduceMotion ? nil : Theme.Motion.mark, value: emphasized)
    }
}

/// The underline itself: under the selected tab, or wherever a swipe in flight has the
/// pager. A view of its own, so a swipe draws this line again and nothing else.
private struct UnderlineIndicator: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let progress: PagerProgress?
    let index: Int
    let count: Int

    var body: some View {
        GeometryReader { proxy in
            let swipe = progress?.position
            let slot = TabSlide.indicator(
                position: swipe ?? CGFloat(index),
                count: count,
                width: proxy.size.width
            )
            Rectangle()
                .fill(Theme.Colors.brand)
                .frame(width: slot.width, height: 3)
                .offset(x: slot.x)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                // A tap moves it over a moment; a finger has it at once.
                .animation(reduceMotion || swipe != nil ? nil : Theme.Motion.mark, value: index)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

extension View {
    /// For a sideways pager of `pages` pages, each as wide as the pager: tells
    /// `progress` where a swipe has it, for `UnderlineTabs` to follow.
    func pagerProgress(_ progress: PagerProgress, pages: Int) -> some View {
        onScrollGeometryChange(for: PagerPlace.self) { geometry in
            PagerPlace(
                offset: geometry.contentOffset.x + geometry.contentInsets.leading,
                width: geometry.containerSize.width
            )
        } action: { _, place in
            progress.moved(offset: place.offset, pageWidth: place.width, count: pages)
        }
        .onScrollPhaseChange { _, phase in
            // A finger on the pages, or the pages coasting after it. A turn made by a
            // tap on a tab (`animating`) is the tabs' own to show.
            progress.swiping(
                phase == .tracking || phase == .interacting || phase == .decelerating,
                count: pages
            )
        }
        .onDisappear { progress.reset() }
    }
}

extension View {
    /// For a sideways pager whose pages carry `.id(…)`: when its size changes it is put
    /// back at `selection` without an animation, and what it says meanwhile is not
    /// heard (`PagerTurn`). A swipe held through the change ends back at `selection`.
    /// Its own "came to rest" handler asks `progress.landed(page:selection:)`.
    func pagerKeepsSelection<ID: Hashable>(_ selection: ID?, progress: PagerProgress) -> some View {
        modifier(PagerKeepsSelection(selection: selection, progress: progress))
    }
}

private struct PagerKeepsSelection<ID: Hashable>: ViewModifier {
    let selection: ID?
    let progress: PagerProgress

    func body(content: Content) -> some View {
        ScrollViewReader { proxy in
            content
                .onGeometryChange(for: CGSize.self) { CGSize(
                    width: $0.size.width.rounded(),
                    height: $0.size.height.rounded()
                ) } action: { old, new in
                    guard old.width != new.width else { return }
                    progress.sizeChanged()
                    realign(proxy, settling: true)
                }
                .onChange(of: progress.turn.realignsNow) { _, now in
                    if now { realign(proxy, settling: true) }
                }
        }
    }

    /// Puts the pager at the selection at once; `settling`, again once the new size has
    /// been laid out (a turn takes a few tenths of a second), and only then are its
    /// reports heard again.
    private func realign(_ proxy: ScrollViewProxy, settling: Bool) {
        guard progress.turn.realignsNow, let selection else { return }
        var still = Transaction()
        still.disablesAnimations = true
        withTransaction(still) { proxy.scrollTo(selection, anchor: .leading) }
        guard settling else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + PagerTurn.settleDelay) {
            guard progress.turn.realignsNow else { return }
            withTransaction(still) { proxy.scrollTo(selection, anchor: .leading) }
            progress.realigned()
        }
    }
}

private struct PagerPlace: Equatable {
    var offset: CGFloat
    var width: CGFloat
}
