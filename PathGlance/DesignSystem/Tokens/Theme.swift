import SwiftUI
import UIKit

/* TODO: iOS-69 Theme becomes PathGlance's theme set once at the app's root over FolledoUI's defaults (UsualSpots' values):
   Spacing, Radius, Size, Motion and Colors.brand stay PathGlance's where they differ (16-point margins, PATH blue, the motion
   durations); every `Theme.` use in DesignSystem/ then reads the package's theme from the environment instead of this enum. */
/// The app's one set of measurements. Screens use these names, never their own numbers,
/// so padding, spacing and corners match everywhere.
enum Theme {
    enum Spacing {
        /// The screen's one top padding and the shares worked out from it (`TopPadding`,
        /// the owner, 2026-12-13): 12 over a full-screen page's first content and over a
        /// header's first row, seven sixths of it (14) under a header. Measured from the
        /// top safe edge, or the screen's top where nothing is kept clear there: the same
        /// in every orientation. (Two thirds, 8, over a header's row left the round
        /// button's glass 1.5 points from the screen's top on a phone on its side.)
        static let top = TopPadding(base: 12, headerShare: 1, underHeaderShare: 7.0 / 6)

        static let hairline: CGFloat = 1
        static let xxs: CGFloat = 2
        /// A mark set down to sit level with the first line beside it.
        static let nudge: CGFloat = 3
        static let xs: CGFloat = 4
        /// Beside a small capsule's word: a tab's badge, under a train slot's line.
        static let badgeSide: CGFloat = 5
        /// Above and below a column name or a count field; the tab bar's room over the pill.
        static let tight: CGFloat = 6
        /// Beside a live wait's word in its capsule.
        static let pillSide: CGFloat = 7
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
        /// Beside a tag's word.
        static let tagSide: CGFloat = 9
        /// Above and below a menu's row, a banner's words, a legend's line.
        static let compactRow: CGFloat = 10
        /// Above and below an explanation in its popover: the popover's round corners
        /// crowd a first or last line set closer.
        static let popoverEnds: CGFloat = 22
        /// How far an Issues row's words stand in, clear of its rail and marker.
        static let railIndent: CGFloat = 28
        /// From the screen's edge to content, and from a card's edge to what is in it.
        static let contentSide: CGFloat = 16
        /// Above and below a row's content.
        static let row: CGFloat = 11
        /// The one vertical padding between a header (or a pinned bar, or the tab bar)
        /// and the first content, on every tab: `top.underHeader`. The header's fade is
        /// measured from it: it ends three quarters of this under the header
        /// (`HeaderFadeStyle`).
        static let underHeader = top.underHeader
        /// Over a header's first row, from the top safe edge or the screen's top:
        /// `top.header`, the same in every orientation. The header container adds it
        /// (`glassHeader`); a header's own row has no top padding.
        static let headerTop = top.header
    }

    /// The order a screen's parts stand in. PathGlance takes the default: the tab bar
    /// over sheets, a page's footer under them (the owner, 2026-12-13).
    enum Layers {
        static let screen = ScreenLayers.barAboveSheets
    }

    /// What softens the content under every glass header, and how softly. FolledoUI's
    /// default is Apple's soft scroll edge effect (`HeaderEffect.packageDefault`);
    /// PathGlance keeps its own fade, and a rider can switch in Settings ("Header" card)
    /// and move its softness with the card's slider, which starts from the theme's.
    enum Header {
        /// PathGlance's effect: the custom fade (the owner, 2026-12-14: "PathGlance's default
        /// stays Custom"), where FolledoUI's default is Apple's.
        static let effect = HeaderEffect.custom
        /// How soft the custom fade is by default (`HeaderBlur`). PathGlance sets none of its
        /// own: it takes FolledoUI's default, 75% of Apple's soft edge at every height (the
        /// owner, 2026-12-15; until then 0.15 and 0.20 on the earlier scale of one blur at
        /// every height). A rider can move it in Settings › Header.
        static let softness = HeaderBlur.packageDefault
    }

    enum Radius {
        static let card: CGFloat = 22
        static let sheet: CGFloat = 28
        static let banner: CGFloat = 14
    }

    enum Size {
        /// The tab bar and the accessories beside it (the station button, "Now").
        static let tabBar: CGFloat = 54
        /// The tab bar's pill: three tabs.
        static let tabBarPill: CGFloat = 250
        /// The widest a sheet's card, and content that spans a page (a footer's buttons),
        /// may be (`ContentWidth`). iOS gives a sheet the whole screen on a phone on its
        /// side (measured 2026-12-13: 874 of 874), so this is the app's own cap.
        static let readableWidth: CGFloat = 560
        /// A pinned footer's buttons.
        static let footerButton: CGFloat = 40
        static let roundButton: CGFloat = 32
        static let dot: CGFloat = 8
    }

    /// The app's colours. `brand` is the blue of PATH's logo (#0095D3), a shade deeper in
    /// light mode so small text on white stays readable. It is also the asset catalog's
    /// accent colour, so `.tint` and every system control already use it; name it here
    /// only where a colour has to be passed explicitly.
    enum Colors {
        static let brand = Color("AccentColor")
    }

    /// How long things take to move. An animation lasts between `shortest` and `longest`
    /// depending on how much changes: one row or one mark the shortest, several rows
    /// longer, a whole section opening or closing the longest. Every animation in the app
    /// is named here; none is switched on while Reduce Motion is (`withMotion`, or the
    /// environment's `accessibilityReduceMotion` where an animation is a modifier).
    enum Motion {
        static let shortest: Double = 0.25
        static let longest: Double = 0.5
        /// What each further row adds to the shortest.
        static let perChange: Double = 0.05

        /// How long a change takes that moves `changes` rows or marks: 0.25 s for one,
        /// 0.05 s more for each further one, never over 0.5 s.
        static func duration(changes: Int) -> Double {
            min(longest, shortest + perChange * Double(max(1, changes) - 1))
        }

        /// A tick or a radio mark filling in, a tab's underline moving, a button
        /// appearing: one small thing.
        static let mark: Animation = .easeOut(duration: shortest)
        /// One row sliding in or out, and the rows below making room.
        static let row: Animation = .easeInOut(duration: shortest)
        /// `count` rows coming or going at once.
        static func rows(_ count: Int) -> Animation { .easeInOut(
            duration: duration(changes: count)
        ) }
        /// Several rows, when how many is not known.
        static let several: Animation = rows(3)
        /// A whole section opening or closing, or a look changing from top to bottom.
        static let section: Animation = .easeInOut(duration: longest)
        /// A sheet rising or closing, and a bar of buttons coming into view.
        static let sheet: Animation = .snappy(duration: 0.3)
        /// Content swapped in place: the next train's stops, a banner, the Issues tab's two views.
        static let content: Animation = .smooth(duration: 0.35)
        /// A sideways turn to another page after a tap on its tab.
        static let page: Animation = .snappy(duration: 0.35)
        /// A list carried to another place: back to now, back to the top.
        static let scroll: Animation = .smooth(duration: 0.45)
        /// The side-to-side shake of something that cannot be done.
        static let shake: Animation = .linear(duration: 0.4)
    }
}
