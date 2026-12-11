import SwiftUI
import UIKit

// A header that lets what scrolls show through it, in one layer from the very top of the
// screen (under the status bar) to a little below whatever is pinned: never a block, no
// seam, and blurred more the higher it goes. It is our own, not the system's scroll edge
// effect (the owner, 2026-12-03: that one cannot be tuned, and on a phone it left the
// Issues tabs unblurred and the Widget tab's dots barely so).
//
// This file stands alone: SwiftUI and UIKit only, nothing of the app's, public API only.
//
//     Pager {
//         ScrollView { content }
//             .underGlassHeader { PinnedStrip() }   // or .underGlassHeader()
//     }
//     .glassHeader { VStack { Title(); Tabs() } }
//
// `glassHeader` lays the header over the pages and measures where it ends; the pages run
// to the top of the screen. `underGlassHeader` insets a page's scroll view by that height,
// pins the page's own `bar` right under the header, and draws the fade behind both.
// The fade belongs to each page because it has to lie over the page's rows and under the
// page's pinned bar; side by side in a pager the pages' fades meet edge to edge.
//
// How the fade is made (`HeaderFadeStyle` holds every number):
// - several backdrop blurs stacked, each a `UIVisualEffectView` taken part-way into its
//   blur by a `UIViewPropertyAnimator` that is then stopped there, and masked by a gradient. The lowest comes
//   in over `rise` points from the fade's lower edge; each of the others starts higher,
//   so the blur adds up toward the top;
// - over them, the page's color, clear at the lower edge and `tint` strong at the top.
//
// Keep the header's height independent of how far a page is scrolled: the pages are
// inset by it, and a height that follows the scrolling feeds the scrolling back.
// With Reduce Transparency on, the page's color stands behind the header, solid.

// TODO: iOS-69 HeaderFade, glassHeader and underGlassHeader move to FolledoUI first (CLAUDE.md names them): nothing here names the app. HeaderFadeStyle.standard's numbers are the owner-approved look and go up unchanged; the call sites (.glassHeader { } on each tab, .underGlassHeader { } on each list) stay as they are.
/// Every number of the header fade, in one place. `standard` is what all tabs use.
struct HeaderFadeStyle: Equatable {
    /// How far the fade runs below the last pinned thing, in points.
    var reach: CGFloat = 14
    /// Where the fade starts being fully on: this many points up from its lower edge the
    /// first step of blur is complete. Smaller is a harder edge.
    var rise: CGFloat = 24
    /// The blur at the top of the screen, from 0 (none) to 1 (the system's full blur).
    var maxBlur: CGFloat = 0.5
    /// How many blurs are stacked. More is smoother and costs more to draw.
    var steps: Int = 4
    /// How much of the page's color lies over the blur at the top of the screen, 0 to 1.
    var tint: Double = 0.5
    /// How much of it lies over the blur behind the lowest pinned thing, 0 to 1.
    var tintAtRise: Double = 0.2

    static let standard = HeaderFadeStyle()

    /// One stacked blur. Distances are in points up from the fade's lower edge.
    struct Layer: Equatable {
        /// At and below this the layer is not there at all.
        var clearBelow: CGFloat
        /// At and above this it is there in full.
        var fullAbove: CGFloat
        /// How far into the system's blur it is held, 0 to 1.
        var blur: CGFloat
    }

    /// The stacked blurs for a fade `height` points high (pinned part plus `reach`).
    /// Every layer blurs by the same amount. Blurs laid over each other add up like the
    /// sides of a right triangle, so that amount is `maxBlur` over the root of the count:
    /// the lowest step is already a clear blur (it lies behind the lowest pinned thing),
    /// and each step up adds less than the one before.
    func layers(height: CGFloat) -> [Layer] {
        let count = max(1, steps)
        guard height > 0, maxBlur > 0 else { return [] }
        let first = min(max(rise, 1), height)
        let segment = count > 1 ? max(0, height - first) / CGFloat(count - 1) : 0
        return (0..<count).map { index in
            let blur = min(1, maxBlur / CGFloat(count).squareRoot())
            if index == 0 { return Layer(clearBelow: 0, fullAbove: first, blur: blur) }
            // Each starts before the one under it has finished, so no step stands out.
            let start = first * 0.5 + CGFloat(index - 1) * segment
            // On a short fade it is never complete before the one under it is.
            return Layer(clearBelow: start, fullAbove: min(height, max(first, start + segment * 1.5)), blur: blur)
        }
    }

    /// How strong the page's color is over the blur, `up` points from the lower edge of
    /// a fade `height` points high: nothing at the edge, `tintAtRise` where the fade is
    /// fully on, `tint` at the top.
    func tintOpacity(up: CGFloat, height: CGFloat) -> Double {
        guard height > 0 else { return 0 }
        let first = min(max(rise, 1), height)
        if up <= 0 { return 0 }
        if up < first { return tintAtRise * HeaderFadeStyle.ease(Double(up / first)) }
        guard height > first else { return tintAtRise }
        let part = min(1, Double((up - first) / (height - first)))
        return tintAtRise + (tint - tintAtRise) * part
    }

    /// Where the fade's lower edge lies below the top of the screen: the header, then the
    /// page's pinned bar, then `reach`. A page with no bar of its own does not count the
    /// room kept under the header, so the reach is measured from the header's last thing.
    func height(header: CGFloat, headerPadding: CGFloat, bar: CGFloat) -> CGFloat {
        max(0, header + bar + reach - (bar > 0 ? 0 : headerPadding))
    }

    /// Slow at both ends, 0 to 1: a ramp with no edge to see where it begins or ends.
    static func ease(_ x: Double) -> Double {
        let t = min(1, max(0, x))
        return t * t * (3 - 2 * t)
    }
}

extension View {
    /// Lays `header` over this view's pages instead of stacking it above them, and lets
    /// the pages run to the top of the screen. `bottomPadding` is the room kept under the
    /// header before a page's content or pinned bar begins. Put `underGlassHeader` on
    /// each page's scroll view.
    func glassHeader<Header: View>(bottomPadding: CGFloat = 8, @ViewBuilder _ header: () -> Header) -> some View {
        modifier(GlassHeaderModifier(header: header(), bottomPadding: bottomPadding))
    }

    /// For a page's scroll view inside a `glassHeader` screen: starts its content clear
    /// of the header and of `bar`, which is pinned right under the header, while what
    /// scrolls passes up under both and shows through the fade. `color` is the page's
    /// own: it tints the fade, and stands behind the header, solid, with Reduce
    /// Transparency on.
    func underGlassHeader<Bar: View>(color: Color = Color(uiColor: .systemGroupedBackground), style: HeaderFadeStyle = .standard,
                                     @ViewBuilder bar: () -> Bar) -> some View {
        modifier(UnderGlassHeaderModifier(bar: bar(), color: color, style: style))
    }

    func underGlassHeader(color: Color = Color(uiColor: .systemGroupedBackground), style: HeaderFadeStyle = .standard) -> some View {
        modifier(UnderGlassHeaderModifier(bar: EmptyView(), color: color, style: style))
    }
}

extension EnvironmentValues {
    /// How far down from the top of the screen a `glassHeader` ends, status bar and the
    /// room under the header included, for the pages under it.
    @Entry var glassHeaderInset: CGFloat = 0
    /// The room a `glassHeader` keeps under its last thing, which is part of the inset.
    @Entry var glassHeaderPadding: CGFloat = 0
}

private struct GlassHeaderModifier<Header: View>: ViewModifier {
    let header: Header
    let bottomPadding: CGFloat
    @State private var inset: CGFloat = 0

    func body(content: Content) -> some View {
        ZStack(alignment: .top) {
            content
                // The pages reach the top of the screen, so rows pass under the status bar too.
                .ignoresSafeArea(.container, edges: .top)
                .environment(\.glassHeaderInset, inset)
                .environment(\.glassHeaderPadding, bottomPadding)
            header
                .padding(.bottom, bottomPadding)
                .frame(maxWidth: .infinity)
                // Where the header ends, measured from the top of the screen.
                .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY.rounded() } action: { inset = $0 }
        }
    }
}

private struct UnderGlassHeaderModifier<Bar: View>: ViewModifier {
    let bar: Bar
    let color: Color
    let style: HeaderFadeStyle
    @Environment(\.glassHeaderInset) private var inset
    @Environment(\.glassHeaderPadding) private var headerPadding
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @State private var barHeight: CGFloat = 0

    func body(content: Content) -> some View {
        content
            // Ours is the only softening: the system's is not drawn under it as well.
            .scrollEdgeEffectHidden(true, for: .top)
            .safeAreaInset(edge: .top, spacing: 0) {
                VStack(spacing: 0) {
                    // The header itself lies over this, in the screen's overlay.
                    Color.clear.frame(height: inset)
                    bar
                        .onGeometryChange(for: CGFloat.self) { $0.size.height.rounded() } action: { barHeight = $0 }
                }
                .frame(maxWidth: .infinity)
                .background(alignment: .top) {
                    if reduceTransparency {
                        // Nothing shows through: a plain color instead.
                        color
                    } else {
                        HeaderFade(style: style, color: color)
                            // From the top of the screen to past the bar's own lower edge, by the reach.
                            .frame(height: style.height(header: inset, headerPadding: headerPadding, bar: barHeight))
                    }
                }
            }
    }
}

/// The fade itself: stacked blurs under a gradient of the page's color. It fills the
/// frame it is given, top to bottom, and takes no touches.
struct HeaderFade: View {
    var style: HeaderFadeStyle = .standard
    let color: Color

    var body: some View {
        GeometryReader { proxy in
            let height = proxy.size.height
            ZStack {
                ProgressiveBlur(style: style)
                LinearGradient(stops: tintStops(height: height), startPoint: .bottom, endPoint: .top)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func tintStops(height: CGFloat) -> [Gradient.Stop] {
        guard height > 0 else { return [] }
        let first = min(max(style.rise, 1), height)
        // Close stops through the rise, where the curve bends; a straight run above it.
        let ups: [CGFloat] = [0, first * 0.25, first * 0.5, first * 0.75, first, height]
        return ups.map { up in
            Gradient.Stop(color: color.opacity(style.tintOpacity(up: up, height: height)), location: up / height)
        }
    }
}

/// The stacked blurs, as one UIKit view.
private struct ProgressiveBlur: UIViewRepresentable {
    let style: HeaderFadeStyle

    func makeUIView(context: Context) -> ProgressiveBlurView {
        let view = ProgressiveBlurView()
        view.style = style
        return view
    }

    func updateUIView(_ view: ProgressiveBlurView, context: Context) {
        view.style = style
    }
}

private final class ProgressiveBlurView: UIView {
    var style = HeaderFadeStyle.standard {
        didSet { if style != oldValue { setNeedsLayout() } }
    }
    private var blurs: [PartBlurView] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        backgroundColor = .clear
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let height = bounds.height
        let layers = style.layers(height: height)
        while blurs.count > layers.count { blurs.removeLast().removeFromSuperview() }
        while blurs.count < layers.count {
            let blur = PartBlurView()
            blurs.append(blur)
            addSubview(blur)
        }
        for (blur, layer) in zip(blurs, layers) {
            blur.frame = bounds
            blur.part = layer.blur
            blur.setMask(clearBelow: layer.clearBelow, fullAbove: layer.fullAbove)
        }
    }
}

/// A backdrop blur held part-way: the animation from no effect to the system's blur,
/// stopped at `part`. Masked top to bottom by a gradient.
private final class PartBlurView: UIVisualEffectView {
    var part: CGFloat = 0 {
        didSet { if part != oldValue { hold() } }
    }
    private var animator: UIViewPropertyAnimator?
    private let fade = GradientMaskView()
    private var maskEdges: (CGFloat, CGFloat) = (0, 0)

    init() {
        super.init(effect: nil)
        isUserInteractionEnabled = false
        mask = fade
        // Coming back from the background and a change between light and dark both set
        // the blur up again, in case the system put the view back to no effect or all of it.
        NotificationCenter.default.addObserver(self, selector: #selector(hold), name: UIApplication.willEnterForegroundNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(hold), name: UIApplication.didBecomeActiveNotification, object: nil)
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: PartBlurView, _: UITraitCollection) in view.hold() }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    deinit {
        animator?.stopAnimation(true)
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { hold() }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        fade.frame = bounds
        fade.set(clearBelow: maskEdges.0, fullAbove: maskEdges.1, height: bounds.height)
    }

    func setMask(clearBelow: CGFloat, fullAbove: CGFloat) {
        maskEdges = (clearBelow, fullAbove)
        setNeedsLayout()
    }

    /// Runs the system's own animation from no effect to its blur as far as `part`, then
    /// stops it there for good: stopped, the view keeps the values it had reached. Nothing
    /// is left running or paused, which matters to UI tests too: they wait for every
    /// animation in the app to end before each step, and a paused one never does.
    @objc private func hold() {
        animator?.stopAnimation(true)
        animator = nil
        effect = nil
        guard part > 0 else { return }
        let animator = UIViewPropertyAnimator(duration: 1, curve: .linear) { [weak self] in
            self?.effect = UIBlurEffect(style: .systemUltraThinMaterial)
        }
        animator.fractionComplete = min(1, part)
        self.animator = animator
        // On the next turn of the run loop, once the animation has been laid on the layers.
        DispatchQueue.main.async { [weak self] in
            guard let self, self.animator === animator else { return }
            animator.stopAnimation(true)
            self.animator = nil
        }
    }
}

/// A mask that is solid above, clear below, with an eased ramp between.
private final class GradientMaskView: UIView {
    override class var layerClass: AnyClass { CAGradientLayer.self }

    func set(clearBelow: CGFloat, fullAbove: CGFloat, height: CGFloat) {
        guard let gradient = layer as? CAGradientLayer, height > 0 else { return }
        // From the top down: solid until `fullAbove`, clear from `clearBelow`.
        let top = Double(max(0, min(1, (height - fullAbove) / height)))
        let bottom = Double(max(top, min(1, (height - clearBelow) / height)))
        let steps = 8
        var colors: [CGColor] = []
        var locations: [NSNumber] = []
        for step in 0...steps {
            let x = Double(step) / Double(steps)
            colors.append(UIColor.black.withAlphaComponent(1 - HeaderFadeStyle.ease(x)).cgColor)
            locations.append(NSNumber(value: top + (bottom - top) * x))
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        gradient.startPoint = CGPoint(x: 0.5, y: 0)
        gradient.endPoint = CGPoint(x: 0.5, y: 1)
        gradient.colors = colors
        gradient.locations = locations
        CATransaction.commit()
    }
}
