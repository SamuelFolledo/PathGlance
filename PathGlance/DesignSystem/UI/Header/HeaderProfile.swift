import CoreGraphics
import Foundation

// TODO: iOS-69 HeaderProfile moves to FolledoUI with HeaderFadeStyle: the package draws its custom fade as a share of
// Apple's soft edge, 75% by default (`HeaderBlur.packageDefault`).
/// **Apple's soft scroll edge effect as measured, height by height**, and what the custom
/// fade draws to give a share of it (the owner, 2026-12-15: "if Apple's bottom-most is 20%
/// blurry, Custom's default should be 15% … at the top Apple's goes up to 80%, so Custom's
/// default should be 60%").
///
/// Measured on 2026-12-15 in the iPhone 17 Pro Max simulator (iOS 27), the Trains tab
/// upright, its pinned edge 212.7 points down: seven pictures of Apple's effect over the
/// train rows at scroll positions 6 points apart, light and dark, each against the same
/// rows with no effect at all. In each 10-point band, pooled over the seven:
///
/// - **the blur** is the Gaussian that best explains the band in dark (where the page's
///   colour is far from the card's), its contrast held at what the band's dimming leaves:
///   about 1 point at the pinned edge, 2.5 at 28 points above it and about 7 from 50 points
///   up to the top of the screen (6.25 to 8.5 band by band);
/// - **the dimming** is the contrast the band loses, read with that blur held: 0.2 at the
///   pinned edge, 0.5 at 28 points above it, 0.7 from half way up (0.68 in light, 0.72 in
///   dark).
///
/// Every number: docs/shared/ui.md, "Measured".
enum HeaderProfile {
    /// Apple's effect at one height.
    struct Stop: Equatable, Sendable {
        /// How far above the pinned edge, as a share of the pinned height: 0 at the edge, 1 at
        /// the top of the screen.
        var above: CGFloat
        /// The blur, as a Gaussian of this many points.
        var blur: CGFloat
        /// The share of the content's contrast taken away, 0 to 1.
        var dimming: Double
    }

    /// Apple's effect from the pinned edge up, as measured (the edge 212.7 points down).
    static let apple: [Stop] = [
        Stop(above: 0, blur: 1.0, dimming: 0.2),
        Stop(above: 0.036, blur: 1.25, dimming: 0.32),
        Stop(above: 0.06, blur: 1.5, dimming: 0.37),
        Stop(above: 0.083, blur: 1.75, dimming: 0.42),
        Stop(above: 0.107, blur: 2.0, dimming: 0.46),
        Stop(above: 0.13, blur: 2.5, dimming: 0.51),
        Stop(above: 0.19, blur: 4.75, dimming: 0.59),
        Stop(above: 0.25, blur: 7.0, dimming: 0.62),
        Stop(above: 0.41, blur: 7.0, dimming: 0.67),
        Stop(above: 0.5, blur: 7.0, dimming: 0.7),
        Stop(above: 1, blur: 7.0, dimming: 0.7),
    ]

    /// The custom fade's stacked blurs as measured the same way (2026-12-15): their whole
    /// strength, a share of the system's blur for all the layers together, and the Gaussian
    /// blur in points it draws. Not in proportion: the system's material comes in between
    /// 0.08 and 0.10.
    static let drawn: [(strength: CGFloat, blur: CGFloat)] = [
        (0, 0), (0.02, 0.7), (0.04, 1.0), (0.06, 1.5), (0.08, 1.75), (0.10, 3.2),
        (0.13, 4.6), (0.16, 5.0), (0.20, 6.1), (0.25, 6.8), (0.30, 8.0), (0.35, 9.0),
    ]

    /// How much of the content's contrast the stacked blurs keep, by their whole strength,
    /// before any dimming (measured 2026-12-15): in dark all of it up to 0.08 and 0.85 from
    /// 0.13, where the system's material lifts the dark page; in light all of it up to 0.15
    /// and 0.87 from 0.20, where it whitens what is under it.
    static let darkContrast: [(strength: CGFloat, kept: Double)] = [
        (0, 1), (0.08, 1), (0.10, 0.9), (0.13, 0.85), (0.35, 0.85),
    ]
    static let lightContrast: [(strength: CGFloat, kept: Double)] = [
        (0, 1), (0.15, 1), (0.20, 0.87), (0.35, 0.87),
    ]

    /// The most the custom fade dims at any share: what scrolls always shows a little.
    static let mostDimming = 0.97

    /// Apple's effect at `above` (a share of the pinned height above the edge), between
    /// the two measured heights it falls between; below the edge, the edge's; above the
    /// top, the top's.
    static func apple(at above: CGFloat) -> Stop {
        let a = min(max(above, 0), 1)
        guard let upper = apple.firstIndex(
            where: { $0.above >= a }
        ) else { return apple[apple.count - 1] }
        guard upper > 0 else { return apple[0] }
        let low = apple[upper - 1], high = apple[upper]
        let part = high.above > low.above ? (a - low.above) / (high.above - low.above) : 0
        return Stop(
            above: a,
            blur: low.blur + (high.blur - low.blur) * part,
            dimming: low.dimming + (high.dimming - low.dimming) * Double(part)
        )
    }

    /// The stacked blurs' whole strength that draws a blur of `points`, between the two
    /// measured strengths it falls between; never past the strongest measured.
    static func strength(forBlur points: CGFloat) -> CGFloat {
        guard points > 0 else { return 0 }
        guard let upper = drawn.firstIndex(
            where: { $0.blur >= points }
        ) else { return drawn[drawn.count - 1].strength }
        let low = drawn[upper - 1], high = drawn[upper]
        return low.strength + (high.strength - low.strength) * (points - low.blur) / (high.blur - low.blur)
    }

    /// The blur the custom fade draws at `above` for `share` of Apple's (1 is Apple's).
    static func blur(at above: CGFloat, share: Double) -> CGFloat {
        apple(at: above).blur * CGFloat(max(0, share))
    }

    /// The contrast `share` of Apple's dimming at `above` takes away, never past
    /// `mostDimming`.
    static func dimming(at above: CGFloat, share: Double) -> Double {
        min(mostDimming, apple(at: above).dimming * max(0, share))
    }

    /// How much contrast the stacked blurs of `strength` keep before any dimming, between
    /// the two measured strengths it falls between.
    static func contrastKept(strength: CGFloat, isDark: Bool) -> Double {
        let table = isDark ? darkContrast : lightContrast
        guard let upper = table.firstIndex(
            where: { $0.strength >= strength }
        ) else { return table[table.count - 1].kept }
        guard upper > 0 else { return 1 }
        let low = table[upper - 1], high = table[upper]
        let part = Double((strength - low.strength) / (high.strength - low.strength))
        return low.kept + (high.kept - low.kept) * part
    }

    /// The page's colour to lay over blurs that keep `kept` of the contrast so that
    /// `dimming` of it is taken away in all: what is left, `1 − dimming`, is
    /// `(1 − drawn) × kept`. Never below 0 nor past `mostDimming`.
    static func drawnDimming(_ dimming: Double, kept: Double) -> Double {
        guard kept > 0 else { return mostDimming }
        return min(mostDimming, max(0, 1 - (1 - dimming) / kept))
    }
}
