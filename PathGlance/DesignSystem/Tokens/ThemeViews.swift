import SwiftUI

/// `withAnimation`, unless Reduce Motion is on: then the change is made at once.
func withMotion<Result>(_ animation: Animation, _ body: () throws -> Result) rethrows -> Result {
    try withAnimation(UIAccessibility.isReduceMotionEnabled ? nil : animation, body)
}

extension View {
    /// A grouped card: the surface rows and sections sit on, with the standard corners.
    /// On a page under a `glassHeader` its surface reaches out across the page's sides
    /// (`PageSides.bleed`), so it ends as far from the screen's edge on its side as
    /// upright, while what is on it stays inside them.
    func card() -> some View {
        modifier(CardModifier())
    }
}

private struct CardModifier: ViewModifier {
    @Environment(\.pageSides) private var sides

    func body(content: Content) -> some View {
        content.background {
            RoundedRectangle(cornerRadius: Theme.Radius.card)
                .fill(Color(.secondarySystemGroupedBackground))
                .padding(.leading, sides.bleed.leading)
                .padding(.trailing, sides.bleed.trailing)
        }
    }
}
