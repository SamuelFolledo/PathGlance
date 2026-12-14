import CoreGraphics
import Foundation

// TODO: iOS-69 HeaderFadeStyle moves to FolledoUI with HeaderFade (CLAUDE.md names them). Its only tie to this app is `standard`
// reading the theme's `underHeader` padding, which becomes the package theme's value.
/// Every number of the header fade, in one place, and the arithmetic that turns a header's
/// height into where the fade ends, where it is fully on, and how its blurs are stacked.
/// `standard` is what the tabs use; the fade behind the tab bar is the same style turned
/// upside down (`bottomExtent`).
///
/// The shape (the owner, 2026-12-11), for a header whose last pinned thing ends `pinned`
/// points below the top of the screen, status bar included:
///
/// - over the **top two thirds** of that height the fade is fully on;
/// - the **ramp** from fully on to nothing takes the bottom third (`rampShare`) and runs
///   on below the pinned edge to end three quarters (`reachShare`) of the vertical
///   padding under it. Content at rest starts half a padding (`clearShare`) below where
///   the ramp ends (the owner, 2026-12-13: "make sure there are always enough padding
///   … between the blurs and the content"), so nothing at rest is blurred;
/// - along the ramp the blur grows evenly, from barely there at the lower edge to the
///   most at the top of the ramp, and the tint follows the same curve.
struct HeaderFadeStyle: Equatable, Sendable {
    /// The room between the last pinned thing and the first content: the app's one
    /// vertical padding (`Theme.Spacing.underHeader`).
    var padding: CGFloat = 14
    /// How far below the pinned edge the fade ends, as a share of `padding`.
    var reachShare: CGFloat = 0.75
    /// How much clear room lies between where the ramp ends and the first content at
    /// rest, as a share of `padding`: half (2026-12-13).
    var clearShare: CGFloat = 0.5
    /// How much of the pinned height, counted up from the pinned edge, the ramp takes.
    var rampShare: CGFloat = 1.0 / 3
    /// For a bar nothing may be read through (a strip of cards with names and dots): the
    /// fade is fully on down to this many points *below* the pinned edge, and the whole
    /// ramp lies under that. `nil` is the usual ramp by `rampShare`.
    var solidBelowEdge: CGFloat?
    /// Room at the end of the page's bar that belongs to the bar but shows nothing (room
    /// for a touch): the pinned edge is that much above the bar's own lower edge.
    var tail: CGFloat = 0
    /// The blur where the fade is fully on, from 0 (none) to 1 (the system's full blur).
    /// Apple's look, 0.25 (`HeaderBlur.apple`), for a style used as it is; a header draws
    /// it at the theme's softness or the rider's (`BlurSetting.style`, `with(blur:)`).
    /// 0.35 from 2026-12-11 ("0.35 definitely looks good and my prefered look"), 0.5 from
    /// 2026-12-03, and 0.7 for part of 2026-12-11.
    var maxBlur: CGFloat = CGFloat(HeaderBlur.apple)
    /// How much of the fade's whole height, counted up from its lower edge, the blurs
    /// come in over; `nil` is the tint's ramp. Apple's soft edge effect blurs a little
    /// more at every height, all the way to the top, while it dims mostly near the
    /// lower edge (measured from pictures, 2026-12-13).
    var blurRampShare: CGFloat?
    /// How many blurs are stacked along the ramp. More is smoother and costs more to draw.
    var steps: Int = 8
    /// Where along the ramp the blurs begin. At 1 they begin at even distances, so the
    /// blur is already about half its most a quarter of the way up (blurs add like the
    /// sides of a right triangle) and a label pinned low in the header is not read
    /// through. At 0.5 the blur itself grows evenly, and rows stay sharp further up.
    var spread: CGFloat = 1
    /// How much of the page's color lies over the blur at the top of the screen, 0 to 1.
    /// 0.5 and 0.2, as approved on 2026-12-03 (0.62 and 0.45 for a day, 2026-12-11).
    var tint: Double = 0.5
    /// How much of it lies over the blur where the ramp ends and the fade is fully on.
    var tintAtFull: Double = 0.2

    /// This style with another blur where the fade is fully on, and nothing else changed.
    func with(blur: Double) -> HeaderFadeStyle {
        var style = self
        style.maxBlur = CGFloat(HeaderBlur.clamped(blur))
        return style
    }

    /// The style a fade at the bottom of the screen draws with: the header's blur
    /// (`blur`, the setting), so the two match, unless the caller keeps its own
    /// (`followsHeader` false). (The owner, 2026-12-12: "I want the default to be yes
    /// so they match (unless the tabbar, footer or the header was set to be solid)".
    /// A solid bar draws no fade at all, so nothing follows there.)
    func bottom(headerBlur blur: Double, followsHeader: Bool) -> HeaderFadeStyle {
        followsHeader ? with(blur: blur) : self
    }

    /// How far below the pinned edge the fade ends, in points.
    var reach: CGFloat { max(0, padding * reachShare) }

    /// The clear room between the end of the fade and the first content, in points.
    var clearance: CGFloat { max(0, padding * clearShare) }

    /// How far below the pinned edge the first content starts at rest: where the fade
    /// ends, and the clearance under that, on a whole point. 18 with the app's padding
    /// (10.5 + 7, up); it was one padding, 14, until 2026-12-13, and the ramp's last
    /// 3.5 points lay under it.
    var contentStart: CGFloat { (reach + clearance).rounded(.up) }

    /// A fade's size: how high it is, and how much of that, from its outer edge inward,
    /// is the ramp.
    struct Extent: Equatable {
        var height: CGFloat
        var ramp: CGFloat
    }

    /// One stacked blur. Distances are in points from the fade's outer edge inward (up,
    /// for a header's fade).
    struct Layer: Equatable {
        /// At and below this the layer is not there at all.
        var clearBelow: CGFloat
        /// At and above this it is there in full.
        var fullAbove: CGFloat
        /// How far into the system's blur it is held, 0 to 1.
        var blur: CGFloat
    }

    /// How far below the top of the screen the last pinned thing ends: the header, then
    /// the page's bar less its `tail`. A page with no bar of its own does not count the
    /// room the header keeps under itself.
    func pinned(header: CGFloat, headerPadding: CGFloat, bar: CGFloat) -> CGFloat {
        max(0, header + bar - (bar > 0 ? tail : headerPadding))
    }

    /// The fade of a header: from the top of the screen to `reach` under the pinned edge.
    func extent(header: CGFloat, headerPadding: CGFloat, bar: CGFloat) -> Extent {
        let pinned = pinned(header: header, headerPadding: headerPadding, bar: bar)
        guard pinned > 0 else { return Extent(height: 0, ramp: 0) }
        let height = pinned + reach
        let ramp = solidBelowEdge.map { reach - $0 } ?? (max(0, min(1, rampShare)) * pinned + reach)
        return Extent(height: height, ramp: min(height, max(1, ramp)))
    }

    /// The fade behind a bar at the bottom of the screen, `bar` points high (down to the
    /// very bottom edge): it reaches one padding above the bar and its ramp is the top
    /// `rampShare` of the whole.
    func bottomExtent(bar: CGFloat) -> Extent {
        guard bar > 0 else { return Extent(height: 0, ramp: 0) }
        let height = bar + max(0, padding)
        return Extent(height: height, ramp: min(height, max(1, max(0, min(1, rampShare)) * height)))
    }

    /// Where the first content starts under a page's top inset (the header, and the bar
    /// when there is one), so that it rests `contentStart` under the pinned edge.
    func firstContentGap(headerPadding: CGFloat, hasBar: Bool) -> CGFloat {
        contentStart - (hasBar ? tail : headerPadding)
    }

    /// The stacked blurs. Every layer blurs by the same amount, and blurs laid over each
    /// other add up like the sides of a right triangle, so that amount is `maxBlur` over
    /// the root of the count. They begin one after another along the whole ramp
    /// (`spread`), each still coming in when the next begins, so no step shows: the
    /// blur is barely there at the lower edge and the most where the ramp ends.
    func layers(_ extent: Extent) -> [Layer] {
        let count = max(1, steps)
        guard extent.height > 0, maxBlur > 0 else { return [] }
        let ramp = min(extent.height, max(1, blurRampShare.map { extent.height * max(0, min(1, $0)) } ?? extent.ramp))
        let blur = min(1, maxBlur / CGFloat(count).squareRoot())
        let power = max(0.1, spread)
        func place(_ step: Int) -> CGFloat { ramp * CGFloat(pow(Double(min(step, count)) / Double(count), Double(power))) }
        return (0..<count).map { index in
            Layer(clearBelow: place(index), fullAbove: max(place(index + 2), min(ramp, place(index) + 1)), blur: blur)
        }
    }

    /// How strong the page's color is over the blur, `up` points in from the fade's outer
    /// edge: nothing at the edge, `tintAtFull` where the ramp ends, on the same eased
    /// curve as the blur, then evenly up to `tint` at the far end.
    func tintOpacity(up: CGFloat, _ extent: Extent) -> Double {
        guard extent.height > 0, up > 0 else { return 0 }
        let ramp = min(extent.height, max(1, extent.ramp))
        if up < ramp { return tintAtFull * HeaderFadeStyle.ease(Double(up / ramp)) }
        guard extent.height > ramp else { return tintAtFull }
        let part = min(1, Double((up - ramp) / (extent.height - ramp)))
        return tintAtFull + (tint - tintAtFull) * part
    }

    /// The places, in points in from the outer edge, where the tint's gradient is pinned:
    /// close together along the ramp, where the curve bends, and one at the far end.
    func tintStops(_ extent: Extent) -> [CGFloat] {
        guard extent.height > 0 else { return [] }
        let ramp = min(extent.height, max(1, extent.ramp))
        let along = (0...HeaderFadeStyle.rampStops).map { ramp * CGFloat($0) / CGFloat(HeaderFadeStyle.rampStops) }
        return extent.height > ramp ? along + [extent.height] : along
    }

    static let rampStops = 10

    /// Slow at both ends, 0 to 1: a ramp with no edge to see where it begins or ends.
    static func ease(_ x: Double) -> Double {
        let t = min(1, max(0, x))
        return t * t * (3 - 2 * t)
    }
}

extension HeaderFadeStyle {
    /// What every tab and sheet uses: **Apple's soft scroll edge effect, matched**
    /// (the owner, 2026-12-13: "Apple's built in blurry implementation on header looks so
    /// much better… Can you match the look as much as possible in our custom header?";
    /// then: "make Apple's blurriness the default value"). Measured side by side with
    /// `scrollEdgeEffectStyle(.soft, for: .top)` under a `safeAreaBar`, the same rows under
    /// the same header, dark and light: Apple dims most of the way at once just above the
    /// bar's lower edge and on up to nearly the page's colour at the top, and blurs a
    /// little more at every height, the most at the top. So: the dimming comes in over a
    /// short ramp (`rampShare` 0.08 of the pinned height, and the reach under it) to half
    /// (`tintAtFull` 0.5), then to 0.85 at the top; the blurs come in over the whole
    /// height (`blurRampShare` 1), to 0.25 of the system's blur at the top
    /// (`HeaderBlur.standard`, the middle of the Settings slider). Until 2026-12-13: the
    /// blur fully on over the top two thirds, at 0.35, the dimming 0.2 to 0.5.
    static let standard = HeaderFadeStyle(padding: Theme.Spacing.underHeader, rampShare: 0.08, blurRampShare: 1, tint: 0.85, tintAtFull: 0.5)
}

// TODO: iOS-65 FolledoUI: the custom fade's softness is a theme value the client sets once (`t.header.fadeSoftness`);
// unset, it is `HeaderBlur.packageDefault`, half as soft as Apple's effect. The package has no slider for it.
/// How softly the custom fade (`HeaderFade`) blurs what scrolls under a header: its
/// **softness**, the strength of its blur, on one scale where Apple's soft scroll edge
/// effect, matched, is 0.25 (`apple`).
///
/// - **The softness is the theme's** (the owner, 2026-12-14: "Custom's softness is a
///   parameter the client sets once in its theme; if the client doesn't set it, the
///   default is half as soft as Apple's built-in effect"): `Theme.Header.softness`, which
///   PathGlance leaves at the package's default, `packageDefault`, 0.125. That is the
///   default the headers draw at and where Reset and Restore defaults return to
///   (`standard`). Until 2026-12-14 the default was Apple's look, 0.25.
/// - **PathGlance's Settings slider** (the "Header" card) still lets a rider move it, in
///   steps of 0.025 from 0.05 to 0.45; nothing of it goes to FolledoUI.
enum HeaderBlur {
    /// From a little over a third as soft as Apple's look to nearly twice as soft.
    static let range: ClosedRange<Double> = 0.05...0.45
    /// Fine enough that the default, half of Apple's, is a stop (0.05 until 2026-12-14).
    static let step = 0.025
    /// Apple's soft edge effect, matched (`HeaderFadeStyle.standard`): the custom fade at
    /// this softness reads like Apple's.
    static let apple = 0.25
    /// FolledoUI's default softness, for a client that sets none: half as soft as Apple's
    /// effect, so less blurry (the owner, 2026-12-14).
    static let packageDefault = apple / 2
    /// The default the headers draw at, and where Reset and Restore defaults return to:
    /// the theme's softness.
    static let standard = Theme.Header.softness
    /// The default of the old scale (0.15 to 0.70, 2026-12-11 to 2026-12-13).
    static let legacyStandard = 0.35

    /// A value stored on the old scale, brought onto this one: as far from Apple's look as
    /// it was from the old default, in range. The old default becomes Apple's look, which
    /// was the default when this scale came in (2026-12-13).
    static func migrated(legacy value: Double?) -> Double {
        guard let value, value.isFinite else { return standard }
        return clamped(apple + (value - legacyStandard))
    }
    /// The words at the slider's two ends.
    static let lowerWord = "Sharper"
    static let upperWord = "Softer"

    /// `value` brought into the range and onto a step; anything that is not a number
    /// (nothing stored, a stored word) is the standard.
    static func clamped(_ value: Double?) -> Double {
        guard let value, value.isFinite else { return standard }
        let stepped = (value / step).rounded() * step
        return (min(max(stepped, range.lowerBound), range.upperBound) * 1000).rounded() / 1000
    }

    /// "35%", or "12.5%" between two whole percents, for the row's value and VoiceOver.
    static func text(_ value: Double) -> String {
        let tenths = Int((clamped(value) * 1000).rounded())
        return tenths % 10 == 0 ? "\(tenths / 10)%" : "\(tenths / 10).\(tenths % 10)%"
    }

    /// Whether `value` is the standard: Restore has nothing to do.
    static func isStandard(_ value: Double) -> Bool { clamped(value) == standard }
}

/// When a fade's stacked blurs are made new. A blur is held part-way into the system's
/// effect once and cannot be held again in place: whenever the system works the effect
/// out again (a change between light and dark, which it also makes by itself for the app
/// switcher's pictures) the view shows the whole of its blur. So after such a change every
/// blur is thrown away and made new, once, on the next turn of the run loop; and a blur
/// whose strength is to be another is replaced, with every one after it.
struct BlurRebuild: Equatable, Sendable {
    /// A rebuild has been asked for and not made yet.
    private(set) var isPending = false

    /// Something asked for new blurs. Says whether a rebuild has to be put on the run
    /// loop now: only the first asking of a turn does.
    mutating func ask() -> Bool {
        guard !isPending else { return false }
        isPending = true
        return true
    }

    /// The rebuild was made.
    mutating func done() { isPending = false }

    /// Where in the run loop's last step before it waits a held animation is stopped:
    /// right behind the system's own observer that commits the layers' changes (its
    /// order is 2,000,000), so the animation is on the layers and nothing else has run.
    static let afterCommit = 2_000_001

    /// Seconds between two looks at a held animation: a frame.
    static let wait = 1.0 / 60.0
    /// A held animation is left alone this long at least: six frames, so the layers
    /// have been drawn with it.
    static let leastHold = 0.1

    /// Whether a held animation is stopped, the run loop having committed the layers'
    /// changes `afterCommits` times since the hold, `elapsed` seconds ago. The first
    /// commit may be the very one whose layout pass made the hold, which carries
    /// nothing of it yet; and a hold stopped within a few thousandths of a second,
    /// two commits or not, sometimes kept nothing and showed no blur (16 of 6,664
    /// holds, each stopped 6 to 8 ms after it began; measured 2026-12-12).
    static func stops(afterCommits: Int, elapsed: Double) -> Bool {
        afterCommits >= 2 && elapsed >= leastHold
    }

    /// Whether a blur is held now: not yet held, on screen, and with a size. A blur
    /// with no size has no layers drawn to hold anything on.
    static func holdsNow(isHeld: Bool, inWindow: Bool, size: CGSize) -> Bool {
        !isHeld && inWindow && size.width > 0 && size.height > 0
    }

    /// How many of the blurs there are (`parts`, each one's strength) can stay when the
    /// strengths wanted are `wanted`: the ones from the first on that are already as
    /// wanted. From the first that differs, all are made new, so they keep their order.
    static func kept(parts: [CGFloat], wanted: [CGFloat]) -> Int {
        var kept = 0
        while kept < parts.count, kept < wanted.count, abs(parts[kept] - wanted[kept]) < 0.0001 { kept += 1 }
        return kept
    }
}

/// The room of a header that has a part which comes and goes as its page is scrolled
/// (a banner that belongs to the day scrolled to, a banner that leaves with the title).
///
/// The pages under a header are inset by its height, and where a page stands decides
/// what such a part shows. So if the inset followed the part, each would move the
/// other: the part goes, the inset shrinks, the page's first row is another one, the
/// part comes back, without end (seen as the train list thrown back, and the app
/// hanging, where a day's banner ended, 2026-12-12). The rule that breaks the circle:
/// **the inset is the header's height at rest, whatever is drawn**. The part that
/// changes is laid out at its resting height (`rest`) and drawn at its own (`shown`);
/// what it does not use is given back to the eye only: the page's pinned bar and the
/// fade are drawn that much higher, and the scroll view is told nothing.
// TODO: iOS-65 A FolledoUI rule of the header container: a header's inset for its pages never depends on how far a page is scrolled; a part that comes and goes with the scrolling gives its room back to what is drawn, not to the scroll view.
struct HeaderRoom: Equatable, Sendable {
    /// The changing part's height with the page at rest.
    var rest: CGFloat
    /// Its height as it is drawn now: less when it has left, more when it shows more.
    var shown: CGFloat

    init(rest: CGFloat, shown: CGFloat) {
        self.rest = max(0, rest.rounded())
        self.shown = max(0, shown.rounded())
    }

    /// How much of the header's resting height stands empty at its lower end. Below
    /// zero when the part is taller now than at rest: it then runs on under the
    /// header's own room, over the page.
    var givesBack: CGFloat { rest - shown }

    /// Where a header whose resting height ends `inset` below the top of the screen
    /// ends as it is drawn now. Never above the top of the screen.
    static func drawn(inset: CGFloat, givesBack: CGFloat) -> CGFloat {
        max(0, inset - givesBack)
    }
}

/// Whether a part pinned under a header stays pinned (the owner, 2026-12-12: "very
/// tall headers on compact landscape on iPhone only … I want it to still be pinned on
/// iPhone duo"). A part marked `tall` (a strip of previews) is released when the
/// height is compact, which is an iPhone on its side: it then scrolls away with the
/// page's content. In regular height (upright, an iPad, a wide foldable) it stays
/// pinned. Everything else stays pinned in every height.
// TODO: iOS-65 A FolledoUI rule of the header container: a pinned part marked tall is released in compact height.
enum PinnedPart: Equatable, Sendable {
    case regular
    case tall

    func isPinned(compactHeight: Bool) -> Bool {
        self == .regular || !compactHeight
    }
}
