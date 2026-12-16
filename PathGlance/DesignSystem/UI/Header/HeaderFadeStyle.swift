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
    /// The softness (`HeaderBlur`). With `followsApple`, the share of Apple's soft edge drawn
    /// at every height, 1 for a style used as it is; a header draws it at the theme's
    /// softness, 0.75 (`BlurSetting.style`, `with(blur:)`). Without, the blur where the fade
    /// is fully on, as a share of the system's full blur once scaled by `blurScale`.
    /// Until 2026-12-15 the latter for every header (0.20 Apple's look as then measured;
    /// 0.35 from 2026-12-11, 0.5 from 2026-12-03, 0.7 for part of 2026-12-11).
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
    /// How the tint comes in along the ramp, from the fade's outer edge.
    var tintCurve: Curve = .smooth
    /// How far below the pinned edge a light dimming runs on, with no blur: Apple's soft
    /// edge dims what scrolls for about 40 points under the pinned bar, so the first row
    /// at rest keeps 87 to 93% of its contrast (measured 2026-12-15). 0 is no tail: the
    /// fade ends `reach` under the edge. Content at rest still starts `contentStart` under
    /// the edge: the tail lies over it.
    var tailReach: CGFloat = 0
    /// How the tail's dimming thins out: the dimming at the pinned edge times
    /// `(1 − d / tailReach)` to this power, `d` points under the edge.
    var tailPower: Double = 1.8
    /// How much of the system's blur one unit of `maxBlur` puts where the fade is fully
    /// on. 1 for a style used as it is; the standard style's softness, 0.20, is Apple's
    /// blur at 0.375 (2026-12-14).
    var blurScale: CGFloat = 1
    /// Draws **a share of Apple's soft edge, height by height**, the softness (`maxBlur`, 1
    /// at Apple's look): the blur and the dimming Apple's effect was measured to have at each
    /// height above the pinned edge (`HeaderProfile`, 2026-12-15) times it, and under the
    /// edge the dimming tail (`tailReach`, `tailPower`) from the dimming at the edge, with no
    /// blur past 8 points. `rampShare`, `tint`, `tintAtFull`, `tintCurve`, `blurRampShare`,
    /// `spread` and `blurScale` are not used then. The standard style does (the owner,
    /// 2026-12-15: "Apple's effect visibly gets gradually blurrier toward the top … Custom
    /// doesn't"); `false` is the shape kept for a style used as it is.
    var followsApple = false
    /// The page is drawn dark. With `followsApple`, the page's colour laid over is lowered
    /// where the system's material takes some contrast itself, which it does differently in
    /// light and dark (`HeaderProfile.contrastKept`), so the dimming seen is the share of
    /// Apple's. Set by the view that draws the fade.
    var isDark = false

    /// How a value comes in along a ramp, 0 to 1.
    enum Curve: Equatable, Sendable {
        /// Slow at both ends (`ease`).
        case smooth
        /// Quick from the outer edge, slow into the top (`rise`): Apple's soft edge
        /// dims half of its most by the pinned edge (measured 2026-12-14).
        case quick

        func value(_ x: Double) -> Double {
            self == .smooth ? HeaderFadeStyle.ease(x) : HeaderFadeStyle.rise(x)
        }
    }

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
        /// The dimming-only tail at the outer edge, under the blurs: `height` counts it,
        /// `ramp` does not (`tailReach`).
        var tail: CGFloat = 0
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
        return Extent(height: height + dimTail, ramp: min(height, max(1, ramp)), tail: dimTail)
    }

    /// How much longer than `reach` the dimming runs under the pinned edge.
    var dimTail: CGFloat { max(0, tailReach - reach) }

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
        if followsApple { return appleLayers(extent) }
        let count = max(1, steps)
        let tail = min(max(0, extent.tail), extent.height)
        let height = extent.height - tail
        guard height > 0, maxBlur > 0 else { return [] }
        let shared = blurRampShare.map { height * max(0, min(1, $0)) }
        let ramp = min(height, max(1, shared ?? extent.ramp))
        let blur = min(1, maxBlur * max(0, blurScale) / CGFloat(count).squareRoot())
        let power = max(0.1, spread)
        func place(_ step: Int) -> CGFloat {
            ramp * CGFloat(pow(Double(min(step, count)) / Double(count), Double(power)))
        }
        // The blurs begin above the tail: under the pinned edge only the dimming reaches.
        return (0..<count).map { index in
            Layer(
                clearBelow: tail + place(index),
                fullAbove: tail + max(place(index + 2), min(ramp, place(index) + 1)),
                blur: blur
            )
        }
    }

    /// How strong the page's color is over the blur, `up` points in from the fade's outer
    /// edge: nothing at the edge, `tintAtFull` where the ramp ends, on the same eased
    /// curve as the blur, then evenly up to `tint` at the far end.
    func tintOpacity(up: CGFloat, _ extent: Extent) -> Double {
        guard followsApple else { return shapeTint(up: up, extent) }
        return appleTint(up: up, extent)
    }

    /// The share of Apple's dimming at `up`, as measured above the pinned edge and under it
    /// the tail from the dimming at the edge, turned into the page's colour to lay over the
    /// blurs there.
    private func appleTint(up: CGFloat, _ extent: Extent) -> Double {
        guard extent.height > 0, up > 0 else { return 0 }
        let edge = pinnedEdge(extent)
        let share = Double(maxBlur)
        guard up >= edge else {
            let atEdge = HeaderProfile.dimming(at: 0, share: share)
            return atEdge * pow(Double(up / max(edge, 0.001)), tailPower)
        }
        let height = above(up: up, extent)
        let kept = HeaderProfile.contrastKept(strength: appleStrength(at: height), isDark: isDark)
        return HeaderProfile.drawnDimming(
            HeaderProfile.dimming(at: height, share: share),
            kept: kept
        )
    }

    /// The dimming of the shape: a style used as it is.
    private func shapeTint(up: CGFloat, _ extent: Extent) -> Double {
        guard extent.height > 0, up > 0 else { return 0 }
        let tail = min(max(0, extent.tail), extent.height)
        guard tail > 0 else { return mainTint(up: up, height: extent.height, ramp: extent.ramp) }
        // The tail runs from the outer edge to the pinned edge, `reach` above its end:
        // there the dimming is the main fade's at the pinned edge, thinning out below.
        let edge = min(tail + reach, extent.height)
        let height = extent.height - tail
        if up >= edge { return mainTint(up: up - tail, height: height, ramp: extent.ramp) }
        let atEdge = mainTint(up: edge - tail, height: height, ramp: extent.ramp)
        return atEdge * pow(Double(up / edge), tailPower)
    }

    /// The fade's dimming without a tail, `up` points in from its outer edge.
    private func mainTint(up: CGFloat, height: CGFloat, ramp extentRamp: CGFloat) -> Double {
        guard height > 0, up > 0 else { return 0 }
        let ramp = min(height, max(1, extentRamp))
        if up < ramp { return tintAtFull * tintCurve.value(Double(up / ramp)) }
        guard height > ramp else { return tintAtFull }
        let part = min(1, Double((up - ramp) / (height - ramp)))
        return tintAtFull + (tint - tintAtFull) * part
    }

    /// The places, in points in from the outer edge, where the tint's gradient is pinned:
    /// close together along the ramp, where the curve bends, and one at the far end.
    func tintStops(_ extent: Extent) -> [CGFloat] {
        if followsApple, extent.height > 0 {
            // Ten along the tail; above the pinned edge every height measured and twenty
            // more evenly.
            let edge = pinnedEdge(extent)
            let pinned = extent.height - edge
            let shares = (0...20).map { CGFloat($0) / 20 } + HeaderProfile.apple.map(\.above)
            let tail = (0..<HeaderFadeStyle.rampStops).map { edge * CGFloat($0) / CGFloat(
                HeaderFadeStyle.rampStops
            ) }
            let places = tail + shares.map { edge + pinned * $0 }
            return Set(places.map { ($0 * 1000).rounded() / 1000 }).sorted()
        }
        return shapeStops(extent)
    }

    /// The places the shape's dimming is pinned at.
    private func shapeStops(_ extent: Extent) -> [CGFloat] {
        guard extent.height > 0 else { return [] }
        let tail = min(max(0, extent.tail), extent.height)
        let edge = min(tail + reach, extent.height)
        let ramp = min(extent.height - tail, max(1, extent.ramp))
        let stops = HeaderFadeStyle.rampStops
        // Under the pinned edge, where the tail thins out; then the ramp above the tail.
        let underEdge = tail > 0 ? (0...stops).map { edge * CGFloat($0) / CGFloat(stops) } : []
        let along = (0...stops).map { tail + ramp * CGFloat($0) / CGFloat(stops) }.filter { tail == 0 || $0 > edge }
        let top = extent.height > tail + ramp ? [extent.height] : []
        return underEdge + along + top
    }

    // MARK: A share of Apple's, height by height (`followsApple`)

    /// Where the pinned edge is, in points up from the fade's outer edge: the tail and the
    /// reach under it.
    func pinnedEdge(_ extent: Extent) -> CGFloat {
        min(max(0, extent.tail) + reach, extent.height)
    }

    /// How far above the pinned edge `up` is, as a share of the pinned height; below the
    /// edge, less than 0.
    func above(up: CGFloat, _ extent: Extent) -> CGFloat {
        let edge = pinnedEdge(extent)
        let pinned = extent.height - edge
        return pinned > 0 ? (up - edge) / pinned : 0
    }

    /// The whole strength of the stacked blurs at `above`, for this style's share of Apple's.
    func appleStrength(at above: CGFloat) -> CGFloat {
        HeaderProfile.strength(forBlur: HeaderProfile.blur(at: above, share: Double(maxBlur)))
    }

    /// The stacked blurs drawing a share of Apple's blur at every height above the pinned
    /// edge, none under it. Each layer blurs by the same amount and they add up like the
    /// sides of a right triangle, so where the blur is to be `s` of its most, `s²` of the
    /// layers are on: each comes in over the heights where that share is reached.
    private func appleLayers(_ extent: Extent) -> [Layer] {
        let count = max(1, steps)
        let edge = pinnedEdge(extent)
        guard extent.height > edge, maxBlur > 0 else { return [] }
        let samples = 200
        let ups = (0...samples).map { edge + (extent.height - edge) * CGFloat($0) / CGFloat(
            samples
        ) }
        let strengths = ups.map { appleStrength(at: above(up: $0, extent)) }
        guard let most = strengths.max(), most > 0 else { return [] }
        let each = min(1, most / CGFloat(count).squareRoot())
        // Where the blur first reaches `share` of its most, going up.
        func reached(_ share: CGFloat) -> CGFloat {
            let wanted = most * share.squareRoot()
            return ups[strengths.firstIndex { $0 >= wanted - 0.000_001 } ?? samples]
        }
        // Each layer is fully on where its share is reached and half on where half of it
        // is, its mask running straight through both.
        return (0..<count).map { index in
            let full = reached(CGFloat(index + 1) / CGFloat(count))
            let half = reached((CGFloat(index) + 0.5) / CGFloat(count))
            // The first also runs 8 points under the edge: Apple's blurs a little there.
            let clear = max(0, min(half - 0.5, 2 * half - full, index == 0 ? edge - 8 : .infinity))
            return Layer(clearBelow: clear, fullAbove: max(full, clear + 1), blur: each)
        }
    }

    static let rampStops = 10

    /// Slow at both ends, 0 to 1: a ramp with no edge to see where it begins or ends.
    static func ease(_ x: Double) -> Double {
        let t = min(1, max(0, x))
        return t * t * (3 - 2 * t)
    }

    /// Quick at the start and slow into the end, 0 to 1: half way by about three tenths.
    static func rise(_ x: Double) -> Double {
        let t = min(1, max(0, x))
        return 1 - (1 - t) * (1 - t)
    }
}

extension HeaderFadeStyle {
    /// What every tab and sheet uses: **Apple's soft scroll edge effect, matched** at 0.20,
    /// drawn at the theme's softness, 0.15, 25% less blurry (the owner, 2026-12-14: "ours
    /// is too solid at the very top compared with Apple's … mimic that transition"; the
    /// owner, 2026-12-15: the default 25% less blurry than Apple's everywhere).
    ///
    /// Measured side by side with `scrollEdgeEffectStyle(.soft, for: .top)` on the same
    /// Trains rows, light and dark, by fitting each row under the header to a Gaussian blur
    /// of the same row drawn with no fade, times a contrast, plus a lift: Apple's blurs every
    /// height **the same**, a blur of 1.7 to 2.0 points, and keeps **0.14 to 0.15** of the
    /// text's contrast, from the top of the screen down to the pinned bar; its dimming
    /// comes in quickly from below, about half of its most at the pinned edge. So: the
    /// blur is fully on over all but the ramp, at `blurScale` 0.375 of the softness (0.075
    /// of the system's blur at 0.20); the tint is 0.85 over all of it (`tintAtFull` and
    /// `tint`), coming in over a ramp of 14% of the pinned height and the reach under it
    /// on the quick curve (`Curve.quick`), and the blurs over the same ramp. Measured:
    /// the custom fade blurs by 1.8 points and keeps 0.14 of the contrast at every height
    /// above the bar, where Apple's keeps 0.14 to 0.15 at 1.7 to 2.0.
    ///
    /// Until 2026-12-14 (Apple's look matched on 2026-12-13, as it was read then): the
    /// blurs over the whole height growing to the top (`blurRampShare` 1), 3.5 points of
    /// blur at the top and 2.2 near the bar at 0.20, the dimming 0.5 at the ramp's end to
    /// 0.85 at the top, over 8% of the pinned height. Until 2026-12-13: the blur fully on
    /// over the top two thirds, at 0.35, the dimming 0.2 to 0.5.
    ///
    /// **Apple's dimming tail** (the owner, 2026-12-15, C1: "copy Apple's dimming tail"):
    /// under the pinned edge Apple's soft edge keeps dimming lightly, with no blur, for
    /// about 42 points, half its most at the edge and thinning out fast, so the first row
    /// at rest keeps 87 to 93% of its contrast. Measured on the card's white under the
    /// edge (iPhone 17 Pro simulator, light): the page's colour lies 6.6 levels over it at
    /// the edge, 2.9 at 10 points, 1.4 at 20, 0.55 at 30, nothing past 42. `tailReach` 42
    /// and `tailPower` 1.8 draw the same from the main fade's own dimming at the edge.
    /// Until 2026-12-15 the fade ended 10.5 points under the edge (`reach`) and content at
    /// rest was not dimmed at all; content still starts 18 under the edge.
    static let standard = HeaderFadeStyle(
        padding: Theme.Spacing.underHeader,
        rampShare: 0.14,
        tint: 0.85,
        tintAtFull: 0.85,
        tintCurve: .quick,
        tailReach: 42,
        blurScale: 0.375,
        followsApple: true
    )
}

// TODO: iOS-65 FolledoUI: the custom fade's softness is a theme value the client sets once (`t.header.fadeSoftness`), a share
// of Apple's soft edge height by height; unset, it is `HeaderBlur.packageDefault`, 75% of Apple's. The package also offers the
// slider as an optional built-in settings row (`range`, `step`, the mark at `apple`, Reset to the theme's value): a client may
// show it and is not required to; the theme's value is the default it starts from and resets to.
/// How strongly the custom fade (`HeaderFade`) softens what scrolls under a header: its
/// **softness**, a **share of Apple's soft scroll edge effect, at every height**
/// (`HeaderProfile`): 1 is Apple's blur and dimming as measured, height by height; 0.75 is
/// three quarters of both at each height (the owner, 2026-12-15: "if Apple's bottom-most is
/// 20% blurry, Custom's default should be 15% … at the top Apple's goes up to 80%, so
/// Custom's default should be 60%. If I set the slider to 10% under Apple's, Custom is 18%
/// gradually getting to 72%. Past Apple's (10% over) it's 22% and 88%").
///
/// - **The default is 75% of Apple's** (`packageDefault`; PathGlance's theme takes it,
///   `Theme.Header.softness`).
/// - **A rider can move it in Settings › Header**: from 50% to 150% of Apple's in steps of
///   5%, twenty-one stops, **Apple's look the middle stop**; 75%, 90% and 110% are stops.
///   "Reset to default" returns to the theme's value. Stored under `storedKey`.
/// - **What earlier sliders kept is not read** (`forgottenKeys`, removed at launch): the
///   softness of 2026-12-15 (0.05 to 0.35, Apple's at 0.20) and the scales before it.
///
/// Until 2026-12-15 (this decision) the softness was the strength of a blur the same at
/// every height, on a scale where 0.20 was Apple's look as then measured, with a fixed
/// dimming; Apple's was later measured to blur about 1 point at the pinned edge and about 7
/// from 50 points above it.
enum HeaderBlur {
    /// The slider's range: from half of Apple's to half as much again.
    static let range: ClosedRange<Double> = 0.5...1.5
    /// Twenty-one stops, 5% apart: Apple's look the middle one.
    static let step = 0.05
    /// Apple's look: all of its blur and dimming, at every height.
    static let apple = 1.0
    /// FolledoUI's default, for a client that sets none: 75% of Apple's (the owner,
    /// 2026-12-15). 0.15 on the earlier scale from 2026-12-15, 0.20 from 2026-12-14.
    static let packageDefault = 0.75
    /// The softness the headers draw at when the rider has set none: the theme's.
    static let standard = Theme.Header.softness
    /// Where the slider keeps a rider's softness (from 2026-12-15, the share of Apple's).
    static let storedKey = "headerShareOfApple"
    /// Where earlier sliders kept one: `headerSoftness` (2026-12-15, 0.05 to 0.35),
    /// `headerBlurOnAppleScale` (2026-12-13 to 2026-12-14) and `headerBlur` (until
    /// 2026-12-13). All are removed at launch and never read.
    static let forgottenKeys = ["headerSoftness", "headerBlurOnAppleScale", "headerBlur"]
    /// The words at the slider's two ends.
    static let lowerWord = "Sharper"
    static let upperWord = "Softer"

    /// `value` brought into the range and onto a stop; anything that is not a number
    /// (nothing stored, a stored word) is the standard.
    static func clamped(_ value: Double?) -> Double {
        guard let value, value.isFinite else { return standard }
        let stepped = (value / step).rounded() * step
        return (min(max(stepped, range.lowerBound), range.upperBound) * 1000).rounded() / 1000
    }

    /// "75% of Apple's" (and "100% of Apple's" at Apple's look): the value beside the
    /// card's title and what VoiceOver reads.
    static func text(_ value: Double) -> String {
        "\(Int((clamped(value) * 100).rounded()))% of Apple's"
    }

    /// Whether `value` is Apple's look: the slider's middle stop.
    static func isApple(_ value: Double) -> Bool { clamped(value) == apple }

    /// Whether `value` is the standard: Reset has nothing to do.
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
        while kept < parts.count, kept < wanted.count, abs(
            parts[kept] - wanted[kept]
        ) < 0.0001 { kept += 1 }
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
