import SwiftUI

// TODO: iOS-69 BackToTop (the rule), BackToTopButton, the two View modifiers and ScrollRun/ScrollRunner are written to move to FolledoUI as they are: they name no app type and take the words, symbol and identifier as parameters. They depend on Theme.Spacing and Theme.Motion (the package's theme) and on the glass button style. UsualSpots has no such button yet (looked 2026-12-11).
/// The button that takes a list back to where it begins, at the bottom right of what it
/// lies over. It slides in from the right edge when it is offered and out again when it
/// is not; with Reduce Motion it fades. When it is offered is `BackToTop`'s to say: this
/// only draws the answer.
struct BackToTopButton: View {
    /// The button's words, in the app's own wording: "Back to top", "Back to now".
    let title: String
    var symbol = "arrow.up"
    var identifier = "backToTop"
    let isShown: Bool
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Where the page's pinned footer stands, when one is showing.
    @Environment(\.pinnedFooterFrame) private var footerFrame
    /// Where the button rests with no footer, on screen.
    @State private var rest = CGRect.zero

    /// How far the button stands above its resting place: its overlap with the footer.
    private var lift: CGFloat {
        PinnedFooterRules.lift(of: rest, over: footerFrame, gap: Theme.Spacing.md)
    }

    var body: some View {
        // The room the button comes into and leaves: it stays, so the button has
        // something to slide across.
        ZStack(alignment: .bottomTrailing) {
            Color.clear
                .allowsHitTesting(false)
            // Never seen: the button where it rests, measured for the footer's rule
            // whether or not the button is showing.
            Button(action: {}) { label }
                .buttonStyle(.glass)
                .padding(.trailing, Theme.Spacing.lg)
                .padding(.bottom, Theme.Spacing.md)
                .hidden()
                .accessibilityHidden(true)
                .allowsHitTesting(false)
                .onGeometryChange(for: CGRect.self) { proxy in
                    let frame = proxy.frame(in: .global)
                    // Without the margins that travel with it.
                    return CGRect(x: frame.minX, y: frame.minY, width: frame.width - Theme.Spacing.lg, height: frame.height - Theme.Spacing.md).integral
                } action: { rest = $0 }
            if isShown {
                Button(action: action) { label }
                .buttonStyle(.glass)
                .accessibilityLabel(title)
                .accessibilityIdentifier(identifier)
                // The margins travel with the button, so it is wholly off the edge
                // before it is gone.
                .padding(.trailing, Theme.Spacing.lg)
                .padding(.bottom, Theme.Spacing.md)
                // Above the page's pinned footer wherever the two would meet. Only this
                // moves when the footer comes and goes, and only up and down: it is the
                // button's own, so a button on its way out to the right keeps the
                // height it left from.
                .offset(y: -lift)
                .animation(reduceMotion ? nil : Theme.Motion.sheet, value: lift)
                .transition(reduceMotion ? .opacity : .move(edge: .trailing).combined(with: .opacity))
            }
        }
        .animation(reduceMotion ? Theme.Motion.mark : Theme.Motion.row, value: isShown)
    }

    private var label: some View {
        Label(title, systemImage: symbol)
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 6)
            .frame(height: 36)
    }
}

extension View {
    /// Lays a `BackToTopButton` over this view, at its bottom right. For a list that
    /// keeps its own place and says itself when the button is offered (the Trains tab).
    func backToTop(_ title: String, symbol: String = "arrow.up", identifier: String = "backToTop",
                   isShown: Bool, action: @escaping () -> Void) -> some View {
        overlay {
            BackToTopButton(title: title, symbol: symbol, identifier: identifier, isShown: isShown, action: action)
        }
    }

    /// For a plain `ScrollView` whose home is the top of its content: watches how far
    /// it has been scrolled, offers the button by `BackToTop`'s rule and scrolls back
    /// to the top when it is tapped. `itemHeight` is the height of one row where the
    /// content is rows of one height; without it only the room counts. What lies over
    /// the scroll view (a header, a tab bar, the keyboard) has to reach it as a safe
    /// area inset, as `glassHeader` and the app's tab bar do: that is how the room is
    /// known. The scroll view must not have a `scrollPosition` of its own.
    func backToTopWhenScrolled(_ title: String, identifier: String = "backToTop", itemHeight: CGFloat? = nil) -> some View {
        modifier(BackToTopScroll(title: title, identifier: identifier, itemHeight: itemHeight))
    }
}

/// A scroll view that offers its own way back to the top (`backToTopWhenScrolled`).
private struct BackToTopScroll: ViewModifier {
    let title: String
    let identifier: String
    let itemHeight: CGFloat?

    @State private var position = ScrollPosition()
    @State private var isShown = false

    func body(content: Content) -> some View {
        content
            .scrollPosition($position)
            .onScrollGeometryChange(for: Bool.self) { geometry in
                BackToTop(top: geometry.contentOffset.y + geometry.contentInsets.top, height: geometry.containerSize.height,
                          covered: geometry.contentInsets.top + geometry.contentInsets.bottom, itemHeight: itemHeight).isShown
            } action: { _, shown in
                isShown = shown
            }
            .backToTop(title, identifier: identifier, isShown: isShown) {
                withMotion(Theme.Motion.scroll) { position.scrollTo(edge: .top) }
            }
    }
}
