import SwiftUI

// TODO: iOS-69 FolledoUI's tab container draws the bar: UsualSpots uses the system's `TabView`, whose bar is the system's glass, and puts its round button beside it with `Glass.regular`, not interactive, in a circle (`GlassIfNeeded` in its `UI+Button.swift`). PathGlance's bar is its own (a station button beside it, sheets that run under it), so it asks for the same glass here; when the package's bar takes its place this modifier goes.
extension View {
    /// The glass of a floating bar or of the round button beside it: the system's
    /// regular Liquid Glass in `shape`, **with nothing behind it**, so what scrolls
    /// under the bar shows through it. Not the interactive kind: a bar does not lift
    /// under a finger. With Reduce Transparency on, the system's regular material stands
    /// behind it and the bar is a plain readable surface.
    ///
    /// Until 2026-12-12 the bar had the regular material behind its glass at all times,
    /// "so rows do not show through the labels": that is what made it a flat grey fill
    /// where UsualSpots' bar is glass (the owner, 2026-12-12).
    func barGlass<S: Shape>(in shape: S) -> some View {
        modifier(BarGlass(shape: shape))
    }
}

private struct BarGlass<S: Shape>: ViewModifier {
    let shape: S
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        content
            .background { if reduceTransparency { Rectangle().fill(
                .regularMaterial
            ).clipShape(shape) } }
            .glassEffect(.regular, in: shape)
    }
}

// TODO: iOS-69 The package's pager clips its own pages; this goes with the three hand-made pagers.
extension View {
    /// Clips this view at its left and right edges only: what it draws above and below
    /// its frame (a list running on under a header or a tab bar) stays. For a sideways
    /// pager, so that the page beside the one showing never shows in the screen's side
    /// insets when the phone is on its side.
    func clippedSideways() -> some View {
        clipShape(SidewaysClip())
    }
}

private struct SidewaysClip: Shape {
    func path(in rect: CGRect) -> Path {
        Path(rect.insetBy(dx: 0, dy: -10_000))
    }
}
