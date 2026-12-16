import SwiftUI
import UIKit

// A header that lets what scrolls show through it, in one layer from the very top of the
// screen (under the status bar) to a little below whatever is pinned: never a block, no
// seam, and blurred more the higher it goes.
//
// Two effects, one switch (`HeaderEffect`, 2026-12-13): `.system` is Apple's soft scroll
// edge effect, drawn the way UsualSpots draws it (`scrollEdgeEffectStyle(.soft, for: .top)`
// with the header's room and the page's bar in a `safeAreaBar(edge: .top)`), FolledoUI's
// default; `.custom` is our own fade (`HeaderFade`, below), the fallback, which can be
// tuned (the owner, 2026-12-03: the system's cannot, and on a phone it left the Issues tabs
// unblurred and the Widget tab's dots barely so). Set once at the root
// (`.environment(\.headerEffect, …)`) or on one container (`glassHeader(effect:)`).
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
// How the fade is made (`HeaderFadeStyle`, in its own file, holds every number and the
// arithmetic; this file only draws):
// - several backdrop blurs stacked, each a `UIVisualEffectView` taken part-way into its
//   blur by a `UIViewPropertyAnimator` that is then stopped there, and masked by a gradient.
//   They begin one after another along the ramp, so the blur grows from barely there at
//   the fade's lower edge to the most where the ramp ends, and stays there to the top;
// - over them, the page's color, clear at the lower edge and `tint` strong at the top.
//
// `footerContainer` draws the same fade upside down (`BlurView`), for a bar at the bottom of the screen.
//
// Keep the header's height independent of how far a page is scrolled: the pages are
// inset by it, and a height that follows the scrolling feeds the scrolling back.
// With Reduce Transparency on, the page's color stands behind the header, solid.

// TODO: iOS-69 HeaderFade, glassHeader, underGlassHeader and footerContainer move to FolledoUI first (CLAUDE.md names them): nothing here names the app. The numbers are HeaderFadeStyle's (its own file); the call sites (.glassHeader { } on each tab, .underGlassHeader { } on each list) stay as they are.
extension View {
    /// Lays `header` over this view's pages instead of stacking it above them, and lets
    /// the pages run to the top of the screen. `bottomPadding` is the room kept under the
    /// header before a page's content or pinned bar begins. Put `underGlassHeader` on
    /// each page's scroll view.
    ///
    /// `givesBack` is for a header with a part that comes and goes as its page is
    /// scrolled (`HeaderRoom`): the header keeps the height it has at rest, and says
    /// here how much of that, at its lower end, stands empty now. The pages' scroll
    /// views stay inset by the resting height; only what is drawn (a page's pinned
    /// bar, the fade) moves up by what is given back.
    ///
    /// `topPadding` is the room the container keeps over the header's first row, from
    /// the top safe edge (or the screen's top where nothing is kept clear there): the
    /// theme's (`Theme.Spacing.headerTop`, a share of the one top padding), the same in
    /// every orientation. A header's own row brings none. (Until 2026-12-13 the header
    /// brought 8 itself and on a phone's side the container added up to a fifth of the
    /// upright room, `HeaderTop`.)
    ///
    /// `effect` is what softens the pages under this header (`HeaderEffect`); `nil` takes
    /// the one set above it (`\.headerEffect`, set once at the app's root).
    func glassHeader<Header: View>(
        bottomPadding: CGFloat = 8,
        topPadding: CGFloat = Theme.Spacing.headerTop,
        givesBack: CGFloat = 0,
        effect: HeaderEffect? = nil,
        @ViewBuilder _ header: () -> Header
    ) -> some View {
        HeaderContainerView(
            content: self,
            header: header(),
            place: .screen(top: topPadding, givesBack: givesBack),
            bottomPadding: bottomPadding,
            effect: effect
        )
    }

    /// The same header for something that is not the whole screen: a sheet's card, a
    /// popup. `header` is laid over this view's scroll view, which keeps its own frame;
    /// put `underGlassHeader` on it, with the card's colour, and what scrolls passes up
    /// under the header and shows through the same fade as on a tab. The header's
    /// height is its own, measured in the card. (Every pinned header is glass: the
    /// owner, 2026-12-12: "anything that scrolls that has views pinned to the top
    /// should use this as well".)
    ///
    /// `bottomPadding` is the room the header keeps under its last line, inside its own
    /// frame: the fade and the first content are measured from above it, as on a tab.
    ///
    /// `effect`: as `glassHeader`'s.
    func glassHeaderInContainer<Header: View>(
        bottomPadding: CGFloat = 0,
        effect: HeaderEffect? = nil,
        @ViewBuilder _ header: () -> Header
    ) -> some View {
        HeaderContainerView(
            content: self,
            header: header(),
            place: .card,
            bottomPadding: bottomPadding,
            effect: effect
        )
    }

    /// For a page's scroll view inside a `glassHeader` screen: starts its content clear
    /// of the header and of `bar`, which is pinned right under the header, while what
    /// scrolls passes up under both and shows through the fade. `color` is the page's
    /// own: it tints the fade, and stands behind the header, solid, with Reduce
    /// Transparency on.
    ///
    /// The page is as wide as the screen and the fade runs its full width. `bar` is
    /// kept inside the page's sides; what scrolls keeps inside them itself,
    /// with `firstUnderGlassHeader` on its content or `insidePageSides` on its rows.
    /// (Not as margins of the scroll view: turned on its side, a scroll view kept its
    /// old sideways offset and the page stood 62 points to the left, 2026-12-12.)
    func underGlassHeader<Bar: View>(
        color: Color = Color(uiColor: .systemGroupedBackground),
        style: HeaderFadeStyle = .standard,
        @ViewBuilder bar: () -> Bar
    ) -> some View {
        modifier(UnderGlassHeaderModifier(bar: bar(), color: color, style: style))
    }

    func underGlassHeader(
        color: Color = Color(uiColor: .systemGroupedBackground),
        style: HeaderFadeStyle = .standard
    ) -> some View {
        modifier(UnderGlassHeaderModifier(bar: EmptyView(), color: color, style: style))
    }

    /// Keeps this view inside the page's sides (`PageSides`): its words, its controls
    /// and its card. Only a page's background and the header's fade run across them.
    func insidePageSides() -> some View {
        modifier(InsidePageSidesModifier())
    }

    /// For something inside a page's sides that is drawn to the screen's edges all the
    /// same: a strip that scrolls sideways with cards peeking in (`StripRest`).
    func outsidePageSides() -> some View {
        modifier(InsidePageSidesModifier(isReversed: true))
    }

    /// For a part of a `glassHeader`'s header that follows the page's sides and not
    /// the screen's insets (a banner, which is as wide as the cards under it): it
    /// reaches out on the side the sensor housing is not at. The header's own row (its
    /// title, buttons and tabs) does not use this.
    func reachingPageSides() -> some View {
        modifier(ReachingPageSidesModifier())
    }

    /// For the first content of a page under a `glassHeader` (or a card's
    /// `glassHeaderInContainer`): starts it `style.contentStart` under the last pinned
    /// thing, half a padding clear of where the fade ends, which is the header, or
    /// the page's own bar when it has one (`hasBar`). It also keeps the content, cards
    /// and all, inside the page's sides (`PageSides`).
    func firstUnderGlassHeader(
        style: HeaderFadeStyle = .standard,
        hasBar: Bool = false
    ) -> some View {
        modifier(FirstUnderHeaderModifier(style: style, hasBar: hasBar))
    }

    /// The footer container (`FooterContainerView`) for a bar or a footer at the bottom of
    /// the screen. **Clear by default**: the bar floats over the content with nothing behind
    /// it (the owner, 2026-12-11: "by default, especially for TabViews, the background
    /// should be clear"). Asked to (`blurs: true`), it draws the header's blur upside down
    /// (`BlurView` at the bottom edge), from the bottom edge of the screen to one padding
    /// above the bar, so what scrolls passes softly behind it.
    ///
    /// The blur is as strong as the headers' (the Settings slider), so top and bottom
    /// match; `followsHeaderBlur: false` keeps `style`'s own. `effect` `nil` takes the one
    /// set above it; Apple's effect is a scroll view's own, and a footer over a whole
    /// screen lies in no scroll view's bar, so there the custom fade stands in for it.
    // TODO: iOS-65 FolledoUI's FooterContainerView: clear by default; its blur is BlurView at the bottom edge, Apple's effect by
    // default with `.custom` as the parameter (the owner, 2026-12-13), taking the header's strength unless it keeps its own.
    func footerContainer(
        blurs: Bool = BlurSetting.footerIsOnByDefault,
        effect: HeaderEffect? = nil,
        color: Color = Color(uiColor: .systemGroupedBackground),
        style: HeaderFadeStyle = .standard,
        followsHeaderBlur: Bool = true
    ) -> some View {
        FooterContainerView(
            content: self,
            blurs: blurs,
            effect: effect,
            color: color,
            style: style,
            followsHeaderBlur: followsHeaderBlur
        )
    }
}

extension EnvironmentValues {
    /// How far down from the top of the screen a `glassHeader` ends, status bar and the
    /// room under the header included, for the pages under it.
    @Entry var glassHeaderInset: CGFloat = 0
    /// The room a `glassHeader` keeps under its last thing, which is part of the inset.
    @Entry var glassHeaderPadding: CGFloat = 0
    /// How much of `glassHeaderInset`, at its lower end, the header is not using now
    /// (`HeaderRoom`): what is pinned under it is drawn that much higher.
    @Entry var glassHeaderGivesBack: CGFloat = 0
    /// The room at the two sides of a page under a `glassHeader` that its content
    /// keeps clear of; the page's background and the fade run across it.
    @Entry var pageSides = PageSides.none
    /// Inside a `glassHeader`'s header: how far the page's sides lie outside the
    /// screen's own insets, which the header keeps.
    @Entry var pageSideSlack = PageSides.none
    /// What the screen keeps clear at its left and right, read at the app's root: for what
    /// stands in a bottom inset, where the system reports no side insets (the tab bar's
    /// row read 0 and 0 on a phone's side, 2026-12-13).
    @Entry var screenSideInsets = PageSides.none
    /// Which way up the interface stands, read once at the app's root (`readsScreenTurn`).
    @Entry var screenTurn = ScreenTurn.upright
    /// How strongly every header's fade blurs (`HeaderBlur`), set once at the app's root.
    /// Only the custom fade takes it (`HeaderEffect.takesBlur`).
    @Entry var headerBlur: Double = HeaderBlur.standard
    /// A card's header, when it is drawn in its scroll view's bar (Apple's effect in a
    /// `glassHeaderInContainer`) instead of over it.
    @Entry var glassHeaderInBar: AnyView?
    /// What softens the content under every glass header, set once at the app's root:
    /// the package's default is Apple's scroll edge effect (`HeaderEffect`); PathGlance
    /// sets the rider's choice from Settings › Header, Custom unless changed.
    @Entry var headerEffect = HeaderEffect.packageDefault
}

/// The header container (named 2026-12-13, the owner: "HeaderContainerView"): lays a
/// header over its content, a whole screen's pages (`.screen`, `glassHeader`) or a card's
/// scroll view (`.card`, `glassHeaderInContainer`), measures where the header ends for
/// the pages' inset, and hands its pages the blur they draw under it (`BlurView`, on by
/// default). Apple's effect, FolledoUI's default, puts a card's header into its scroll
/// view's bar, the only place the system draws it.
// TODO: iOS-65 FolledoUI's HeaderContainerView: Apple's scroll edge effect by default, `effect: .custom` for BlurView's own fade
// (the owner, 2026-12-13); a header with no controls over a pager (PathGlance's Issues) fails under Apple's and passes `.custom`.
struct HeaderContainerView<Content: View, Header: View>: View {
    /// Where the container stands.
    enum Place: Equatable {
        /// Over a whole screen's pages: `top` is the room over the header's first row,
        /// `givesBack` what a part that comes and goes leaves empty (`HeaderRoom`).
        case screen(top: CGFloat, givesBack: CGFloat)
        /// Over a sheet's or a popup's scroll view.
        case card
    }

    let content: Content
    let header: Header
    let place: Place
    /// The room the header keeps under its last line.
    let bottomPadding: CGFloat
    /// This container's own effect, or `nil` for the one set above it.
    let effect: HeaderEffect?

    var body: some View {
        switch place {
        case .screen(let top, let givesBack):
            ScreenHeaderBody(
                content: content,
                header: header,
                bottomPadding: bottomPadding,
                givesBack: givesBack,
                top: top,
                effect: effect
            )
        case .card:
            CardHeaderBody(
                content: content,
                header: header,
                bottomPadding: bottomPadding,
                effect: effect
            )
        }
    }
}

private struct ScreenHeaderBody<Content: View, Header: View>: View {
    let content: Content
    let header: Header
    let bottomPadding: CGFloat
    let givesBack: CGFloat
    /// The room over the header's first row.
    let top: CGFloat
    let effect: HeaderEffect?
    @Environment(\.headerEffect) private var inherited
    @State private var inset: CGFloat = 0
    /// What the screen keeps clear at its two sides and on top.
    @State private var screen = ScreenRoom()
    @Environment(\.screenTurn) private var turn
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // The page's sides: the housing's inset on its side, nothing on the other.
        let housing = SensorHousing(
            turn: turn,
            left: screen.sides.leading,
            right: screen.sides.trailing
        )
        let sides = PageSides(
            left: screen.sides.leading,
            right: screen.sides.trailing,
            housing: housing
        )
        ZStack(alignment: .top) {
            content
                // The pages reach the top of the screen, so rows pass under the status bar
                // too, and both sides of it: with the phone on its side a page's
                // background and its fade run from edge to edge, as upright.
                .ignoresSafeArea(.container, edges: [.top, .horizontal])
                .environment(\.glassHeaderInset, inset)
                .environment(\.glassHeaderPadding, bottomPadding)
                .environment(\.glassHeaderGivesBack, givesBack)
                .environment(\.pageSides, sides)
                .environment(\.headerEffect, effect ?? inherited)
            header
                // The theme's room over the first row, in every orientation.
                .padding(.top, top)
                .padding(.bottom, bottomPadding)
                .frame(maxWidth: .infinity)
                // The header's own row keeps both of the screen's insets; what of it
                // follows the page's sides reaches out by this (`reachingPageSides`).
                .environment(\.pageSideSlack, sides.slack(inside: screen.sides))
                // Where the header ends, measured from the top of the screen.
                .onGeometryChange(
                    for: CGFloat.self
                ) { $0.frame(in: .global).maxY.rounded() } action: { inset = $0 }
        }
        // What the screen keeps clear, for the pages' content to stay inside.
        .onGeometryChange(for: ScreenRoom.self) {
            ScreenRoom(
                sides: PageSides(
                    leading: $0.safeAreaInsets.leading,
                    trailing: $0.safeAreaInsets.trailing
                ),
                top: $0.safeAreaInsets.top.rounded()
            )
        } action: { screen = $0 }
        // Turned from one side to the other, the sides change places in step.
        .animation(reduceMotion ? nil : Theme.Motion.page, value: housing)
    }
}

private struct CardHeaderBody<Content: View, Header: View>: View {
    let content: Content
    let header: Header
    let bottomPadding: CGFloat
    let effect: HeaderEffect?
    @Environment(\.headerEffect) private var inherited
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @State private var inset: CGFloat = 0

    var body: some View {
        let chosen = effect ?? inherited
        // Apple's effect is drawn only under a bar that holds controls the system can
        // see (seen 2026-12-03 and again 2026-12-13: under an empty bar it draws
        // nothing). A card has one scroll view, so with Apple's effect the header goes
        // into that scroll view's bar, as UsualSpots' sheet has it; with ours it lies
        // over it. The scroll view stays the same view either way.
        let inBar = chosen.drawing(reduceTransparency: reduceTransparency).systemEdge
        let measured = header
            .frame(maxWidth: .infinity)
            // How high the header is, in the container it lies over.
            .onGeometryChange(for: CGFloat.self) { $0.size.height.rounded() } action: { inset = $0 }
        ZStack(alignment: .top) {
            content
                .environment(\.glassHeaderInset, inset)
                .environment(\.glassHeaderPadding, bottomPadding)
                .environment(\.glassHeaderGivesBack, 0)
                .environment(\.pageSides, .none)
                .environment(\.headerEffect, chosen)
                .environment(\.glassHeaderInBar, inBar ? AnyView(measured) : nil)
            if !inBar { measured }
        }
    }
}

/// What the screen keeps clear around a `glassHeader` screen.
private struct ScreenRoom: Equatable {
    var sides = PageSides.none
    var top: CGFloat = 0
}

private struct InsidePageSidesModifier: ViewModifier {
    @Environment(\.pageSides) private var sides
    /// Out across the sides instead of in.
    var isReversed = false

    func body(content: Content) -> some View {
        content
            .padding(.leading, isReversed ? -sides.leading : sides.leading)
            .padding(.trailing, isReversed ? -sides.trailing : sides.trailing)
    }
}

private struct ReachingPageSidesModifier: ViewModifier {
    @Environment(\.pageSideSlack) private var slack

    func body(content: Content) -> some View {
        content
            .padding(.leading, -slack.leading)
            .padding(.trailing, -slack.trailing)
    }
}

private struct UnderGlassHeaderModifier<Bar: View>: ViewModifier {
    let bar: Bar
    let color: Color
    let style: HeaderFadeStyle
    @Environment(\.glassHeaderInset) private var inset
    @Environment(\.glassHeaderPadding) private var headerPadding
    @Environment(\.glassHeaderGivesBack) private var givesBack
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.headerBlur) private var blur
    @Environment(\.headerEffect) private var effect
    @Environment(\.glassHeaderInBar) private var headerInBar
    @State private var barHeight: CGFloat = 0

    func body(content: Content) -> some View {
        // Where the header ends as it is drawn now. The scroll view's inset below is
        // the header's resting height whatever is drawn: an inset that followed a part
        // of the header that follows the scrolling would feed the scrolling back.
        let drawn = HeaderRoom.drawn(inset: inset, givesBack: givesBack)
        // The header's blur (`BlurView`): on, at the top edge.
        let setting = BlurSetting.header(effect: effect, strength: blur)
        content
            // One softening only: the system's soft edge (as UsualSpots draws it) or ours,
            // never both. The same modifiers either way, so a change of effect keeps the
            // scroll view and where it stands (a sheet's, the Settings sheet's own).
            .blurEdgeEffect(setting)
            // The header's room and the page's bar, as one bar: the system's effect lies
            // under all of it, from the top of the screen to the bar's lower edge.
            .safeAreaBar(edge: .top, spacing: 0) {
                VStack(spacing: 0) {
                    if let headerInBar {
                        // A card's header with Apple's effect: in the bar itself.
                        headerInBar
                    } else {
                        // The header itself lies over this, in the screen's overlay.
                        Color.clear.frame(height: inset)
                    }
                    bar
                        .insidePageSides()
                        .onGeometryChange(
                            for: CGFloat.self
                        ) { $0.size.height.rounded() } action: { barHeight = $0 }
                        // Drawn right under the header as it stands now; its room in
                        // the inset stays where it is.
                        .offset(y: drawn - inset)
                }
                .frame(maxWidth: .infinity)
                .background(alignment: .top) {
                    // From the top of the screen to a little past the last pinned thing;
                    // with Reduce Transparency, the page's colour behind the header and bar.
                    BlurView(
                        setting: setting,
                        extent: style.extent(
                            header: drawn,
                            headerPadding: headerPadding,
                            bar: barHeight
                        ),
                        solidHeight: drawn + barHeight,
                        style: style,
                        color: color
                    )
                }
            }
    }
}

private struct FirstUnderHeaderModifier: ViewModifier {
    let style: HeaderFadeStyle
    let hasBar: Bool
    @Environment(\.glassHeaderPadding) private var headerPadding

    func body(content: Content) -> some View {
        content
            .padding(.top, style.firstContentGap(headerPadding: headerPadding, hasBar: hasBar))
            .insidePageSides()
    }
}

/// The footer container (named 2026-12-13, the owner: "FooterContainerView"): holds what
/// stands at the bottom of a screen (the tab bar, a pinned footer) and draws the blur
/// behind it, off by default (`BlurSetting.footer`): the header's `BlurView` upside down,
/// with the header's effect and softness unless it is given its own. Use it once, at the
/// root, around the bottom bar; a screen never draws a blur behind its own buttons.
struct FooterContainerView<Content: View>: View {
    let content: Content
    let blurs: Bool
    let effect: HeaderEffect?
    let color: Color
    let style: HeaderFadeStyle
    let followsHeaderBlur: Bool
    @Environment(\.headerBlur) private var headerBlur
    @Environment(\.headerEffect) private var inherited
    /// The bar's own height, and the room under it to the very bottom of the screen.
    @State private var room = BarRoom()

    var body: some View {
        let setting = BlurSetting.footer(
            effect: effect ?? inherited,
            headerStrength: headerBlur,
            isOn: blurs,
            ownStrength: followsHeaderBlur ? nil : Double(style.maxBlur)
        )
        content
            .onGeometryChange(for: BarRoom.self) { proxy in
                BarRoom(
                    bar: proxy.size.height.rounded(),
                    below: proxy.safeAreaInsets.bottom.rounded()
                )
            } action: { room = $0 }
            .background(alignment: .bottom) {
                if setting.isOn, room.bar > 0 {
                    // The header's blur, upside down: fully on at the bottom edge.
                    BlurView(
                        setting: setting,
                        extent: style.bottomExtent(bar: room.bar + room.below),
                        solidHeight: room.bar + room.below,
                        style: style,
                        color: color,
                        inScrollBar: false
                    )
                        // Down to the very bottom of the screen, under the home indicator.
                        .offset(y: room.below)
                }
            }
    }
}

private struct BarRoom: Equatable {
    var bar: CGFloat = 0
    var below: CGFloat = 0
}

/// The custom fade, "Custom" in Settings › Header: stacked system blurs, each held part of
/// the way into its effect and masked to come in over the fade's height, under a gradient
/// of the page's colour that dims what passes. It fills the frame it is given, top to
/// bottom (upside down when a footer draws it), and takes no touches.
///
/// - **When:** PathGlance's headers by default (`Theme.Header.effect`, the owner,
///   2026-12-14: our fade over Apple's built-in for PathGlance), and wherever Apple's
///   effect fails (a header with no controls over a pager; docs/shared/folledoui-handoff.md,
///   "Why HeaderFade exists"). FolledoUI's default is Apple's effect.
/// - **How soft:** `style.maxBlur`, the theme's softness (`Theme.Header.softness`, 75% of
///   Apple's unless a client sets its own): the standard style draws that share of Apple's
///   soft edge, as measured, at every height (`HeaderProfile`, 2026-12-15).
/// - **Not:** drawn directly by a screen. A container draws it through `BlurView`.
struct HeaderFade: View {
    var style: HeaderFadeStyle = .standard
    /// Its height and how much of it, from the lower edge, is the ramp.
    let extent: HeaderFadeStyle.Extent
    let color: Color

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            ProgressiveBlur(style: style, extent: extent)
            LinearGradient(stops: stops, startPoint: .bottom, endPoint: .top)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var stops: [Gradient.Stop] {
        var style = style
        style.isDark = colorScheme == .dark
        return style.tintStops(extent).map { up in
            Gradient.Stop(
                color: color.opacity(style.tintOpacity(up: up, extent)),
                location: up / extent.height
            )
        }
    }
}

/// The stacked blurs, as one UIKit view.
private struct ProgressiveBlur: UIViewRepresentable {
    let style: HeaderFadeStyle
    let extent: HeaderFadeStyle.Extent

    func makeUIView(context: Context) -> ProgressiveBlurView {
        let view = ProgressiveBlurView()
        view.style = style
        view.ramp = extent.ramp
        view.tail = extent.tail
        return view
    }

    func updateUIView(_ view: ProgressiveBlurView, context: Context) {
        view.style = style
        view.ramp = extent.ramp
        view.tail = extent.tail
    }
}

private final class ProgressiveBlurView: UIView {
    var style = HeaderFadeStyle.standard {
        didSet { if style != oldValue { setNeedsLayout() } }
    }
    /// How much of the height, from the lower edge, the blurs come in over.
    var ramp: CGFloat = 0 {
        didSet { if ramp != oldValue { setNeedsLayout() } }
    }
    /// How much of the height, from the lower edge, is the dimming-only tail.
    var tail: CGFloat = 0 {
        didSet { if tail != oldValue { setNeedsLayout() } }
    }
    private var blurs: [PartBlurView] = []
    private var gate = BlurRebuild()

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        backgroundColor = .clear
        // A blur held part-way does not survive the system working its effect out again:
        // the view then shows the effect it was last given, which is the whole of the
        // system's blur, eight layers deep (measured 2026-12-12: every layer at radius
        // 22.5 instead of 2.78 after a change between light and dark, some of the
        // time; the header "more solid"). The system does that on a change of
        // appearance, and it changes appearance by itself for the app switcher's two
        // pictures each time the app leaves the screen. So the blurs are never set up
        // again in place: they are thrown away and made new, once the change is over.
        registerForTraitChanges(
            UITraitCollection.systemTraitsAffectingColorAppearance
        ) { (view: ProgressiveBlurView, _: UITraitCollection) in
            view.rebuildSoon()
        }
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(rebuildSoon),
            name: UIApplication.willEnterForegroundNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(rebuildSoon),
            name: UIApplication.didBecomeActiveNotification,
            object: nil
        )
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let height = bounds.height
        let layers = style.layers(HeaderFadeStyle.Extent(height: height, ramp: ramp, tail: tail))
        // A layer whose strength is another one now is made new too, never held again.
        let kept = BlurRebuild.kept(parts: blurs.map(\.part), wanted: layers.map(\.blur))
        while blurs.count > kept { blurs.removeLast().removeFromSuperview() }
        while blurs.count < layers.count {
            let blur = PartBlurView(
                part: layers[blurs.count].blur
            ) { [weak self] in self?.rebuildSoon() }
            blurs.append(blur)
            addSubview(blur)
        }
        for (blur, layer) in zip(blurs, layers) {
            blur.frame = bounds
            blur.setMask(clearBelow: layer.clearBelow, fullAbove: layer.fullAbove)
        }
    }

    /// Makes every blur new on the next turn of the run loop, once for however many
    /// times it is asked in this one: by then the change that asked is over.
    @objc private func rebuildSoon() {
        guard gate.ask() else { return }
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.gate.done()
            self.blurs.forEach { $0.removeFromSuperview() }
            self.blurs = []
            self.setNeedsLayout()
            self.layoutIfNeeded()
        }
    }
}

/// A backdrop blur held part-way: the animation from no effect to the system's blur,
/// stopped at `part`. Masked top to bottom by a gradient. It is held once, when it comes
/// on screen, and never again: a blur that has to change is another view.
private final class PartBlurView: UIVisualEffectView {
    let part: CGFloat
    private var animator: UIViewPropertyAnimator?
    /// The blur has been set up at its part.
    private var isHeld = false
    private let fade = GradientMaskView()
    private var maskEdges: (CGFloat, CGFloat) = (0, 0)

    init(part: CGFloat, onChange: @escaping () -> Void) {
        self.part = part
        super.init(effect: nil)
        isUserInteractionEnabled = false
        mask = fade
        // The system hands a change of appearance down to each view in its own time,
        // and works this view's effect out again when it gets here, which undoes the
        // hold: whoever owns the blurs makes them new, after this one too.
        registerForTraitChanges(
            UITraitCollection.systemTraitsAffectingColorAppearance
        ) { (view: PartBlurView, _: UITraitCollection) in
            // Held already or about to be: either way the system's turn may come after
            // the hold. Until it is made new it shows nothing, rather than the whole blur.
            view.isHidden = true
            onChange()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    deinit {
        animator?.stopAnimation(true)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        fade.frame = bounds
        fade.set(clearBelow: maskEdges.0, fullAbove: maskEdges.1, height: bounds.height)
        // Held once, when it first has a size on screen. (A page of a sideways pager
        // leaves and re-enters the window at every swipe; holding the blur again each
        // time re-ran the system's animation in the middle of the swipe.)
        if BlurRebuild.holdsNow(
            isHeld: isHeld,
            inWindow: window != nil,
            size: bounds.size
        ) { hold() }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil, !isHeld { setNeedsLayout() }
    }

    func setMask(clearBelow: CGFloat, fullAbove: CGFloat) {
        maskEdges = (clearBelow, fullAbove)
        setNeedsLayout()
    }

    /// Runs the system's own animation from no effect to its blur as far as `part`, then
    /// stops it there for good: stopped, the view keeps the values it had reached. Nothing
    /// is left running or paused, which matters to UI tests too: they wait for every
    /// animation in the app to end before each step, and a paused one never does.
    private func hold() {
        isHeld = true
        guard part > 0 else { return }
        let animator = UIViewPropertyAnimator(duration: 1, curve: .linear) { [weak self] in
            self?.effect = UIBlurEffect(style: .systemUltraThinMaterial)
        }
        animator.fractionComplete = min(1, part)
        self.animator = animator
        // Stopped once the transaction that lays the animation on the layers has been
        // committed, never before: only then is there something to keep. The system
        // commits as the run loop is about to wait, in an observer of its own, and this
        // one stands right behind it. A hold made while that commit is laying views
        // out goes with the next one, so it is the second time round that counts.
        var passes = 0
        let began = CACurrentMediaTime()
        let observer = CFRunLoopObserverCreateWithHandler(
            nil,
            CFRunLoopActivity.beforeWaiting.rawValue,
            true,
            BlurRebuild.afterCommit
        ) { [weak self] observer, _ in
            passes += 1
            guard let self, self.animator === animator else {
                CFRunLoopObserverInvalidate(observer)
                return
            }
            guard BlurRebuild.stops(
                afterCommits: passes,
                elapsed: CACurrentMediaTime() - began
            ) else {
                // Round again soon, rather than when something else wakes the loop.
                DispatchQueue.main.asyncAfter(deadline: .now() + BlurRebuild.wait) {}
                return
            }
            CFRunLoopObserverInvalidate(observer)
            animator.stopAnimation(true)
            self.animator = nil
        }
        CFRunLoopAddObserver(CFRunLoopGetMain(), observer, .commonModes)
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
        let steps = HeaderFadeStyle.rampStops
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
