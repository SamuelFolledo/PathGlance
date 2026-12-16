import SwiftUI

/// `withAnimation`, unless Reduce Motion is on: then the change is made at once.
func withMotion<Result>(_ animation: Animation, _ body: () throws -> Result) rethrows -> Result {
    try withAnimation(UIAccessibility.isReduceMotionEnabled ? nil : animation, body)
}

extension View {
    /// A grouped card: the surface rows and sections sit on, with the standard corners.
    /// It is as wide as what is on it: on a page under a `glassHeader` that is inside
    /// the page's sides (`PageSides`), with the phone on its side too. (For a day,
    /// 2026-12-12, it reached out across the sides to the screen's edges there.)
    func card() -> some View {
        background(
            Color(.secondarySystemGroupedBackground),
            in: .rect(cornerRadius: Theme.Radius.card)
        )
    }
}
