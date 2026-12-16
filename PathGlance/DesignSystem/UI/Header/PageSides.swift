import CoreGraphics
import Foundation

/// Which way up the interface stands, as the window's scene says it.
enum ScreenTurn: Equatable, Sendable {
    case upright
    case upsideDown
    /// The interface's "landscape left": the device's top, and with it the sensor
    /// housing, is at the **right** of the screen (the home indicator's end is at the left).
    case landscapeLeft
    /// The interface's "landscape right": the device's top is at the **left**.
    case landscapeRight
}

/// The side of the screen the sensor housing (the island, a notch) stands at with the
/// phone on its side, or `none`: upright, or a device that has none (an iPad, a phone
/// with a home button, whose side insets are zero).
///
/// The system keeps both sides of the screen equally clear with a phone on its side,
/// though the housing is only at one of them. Which one follows from the way the
/// interface is turned, which the window's scene says; nothing private is asked.
// TODO: iOS-65 FolledoUI's page container works this out once at the app's root and hands it down; a screen never asks which way the device is turned.
enum SensorHousing: Equatable, Sendable {
    case none
    case left
    case right

    /// `left` and `right` are what the screen keeps clear at its two sides. A side that
    /// keeps nothing clear has no housing, whichever way the interface is turned.
    init(turn: ScreenTurn, left: CGFloat, right: CGFloat) {
        switch turn {
        case .landscapeRight where left > 0: self = .left
        case .landscapeLeft where right > 0: self = .right
        default: self = .none
        }
    }
}

/// The room at a page's two sides that words, controls and cards keep clear of, in
/// points from the screen's left and right edges (the app is laid out left to right).
///
/// The rule (the owner, 2026-12-12): with the phone on its side, **content starts at
/// the housing's inset plus the page margin on the side the housing is at, and ends one
/// page margin from the screen's edge on the other side**, not that inset and a margin
/// again: "when the camera notch is on the left, then the right constraints should go
/// further since there is no notch there… the content's left padding from the notch
/// should be the same as the right side's padding to the edge of the screen." Upright,
/// and on a device with no housing, there is the page margin at both sides. When the
/// screen keeps its sides clear and the housing's side is not known, both insets stand.
///
/// `leading` and `trailing` are the room without the margin; the page adds its margin
/// inside them (`edges(width:margin:)` gives both together). A page's background and
/// its header fade run across the sides to the screen's edges; everything else of the
/// page, its cards included, stays inside them (until 2026-12-12 cards ran across too).
///
/// Two things do not follow it: a strip that scrolls sideways with a card peeking in at
/// each end is drawn to the screen's edges and only comes to rest inside the sides
/// (`StripRest`); and a header's own row (its title, buttons and tabs) keeps both of the
/// screen's insets, so that it clears the rounded corners whichever way the phone lies.
// TODO: iOS-65 FolledoUI's page container owns this: full-width backgrounds and fade, content inside the housing's inset on its side and a margin from the edge on the other, in every orientation, on every device.
struct PageSides: Equatable, Sendable {
    var leading: CGFloat = 0
    var trailing: CGFloat = 0

    static let none = PageSides()

    init(leading: CGFloat = 0, trailing: CGFloat = 0) {
        self.leading = max(0, leading.rounded())
        self.trailing = max(0, trailing.rounded())
    }

    /// The sides of a page on a screen that keeps `left` and `right` clear, with the
    /// housing at `housing`.
    init(left: CGFloat, right: CGFloat, housing: SensorHousing) {
        switch housing {
        case .left: self.init(leading: left, trailing: 0)
        case .right: self.init(leading: 0, trailing: right)
        case .none: self.init(leading: left, trailing: right)
        }
    }

    var total: CGFloat { leading + trailing }

    /// The width left between the sides in a page `width` wide, never under zero.
    func inner(_ width: CGFloat) -> CGFloat { max(0, width - total) }

    /// Where content begins and ends in a page `width` wide whose margin is `margin`,
    /// from the page's leading edge: the two edges a card, a row or a banner has.
    func edges(width: CGFloat, margin: CGFloat) -> (leading: CGFloat, trailing: CGFloat) {
        let start = leading + max(0, margin)
        return (start, max(start, width - trailing - max(0, margin)))
    }

    /// What is left of these sides for something already standing inside `inner`
    /// ones (a header inside the screen's own insets): how far it has to reach out, at
    /// each side, to stand at these. Never under zero: it does not move further in.
    func slack(inside inner: PageSides) -> PageSides {
        PageSides(
            leading: max(0, inner.leading - leading),
            trailing: max(0, inner.trailing - trailing)
        )
    }
}
