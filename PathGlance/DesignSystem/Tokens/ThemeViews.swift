import SwiftUI

/// `withAnimation`, unless Reduce Motion is on: then the change is made at once.
func withMotion<Result>(_ animation: Animation, _ body: () throws -> Result) rethrows -> Result {
    try withAnimation(UIAccessibility.isReduceMotionEnabled ? nil : animation, body)
}

extension View {
    /// A grouped card: the surface rows and sections sit on, with the standard corners.
    func card() -> some View {
        background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: Theme.Radius.card))
    }
}
