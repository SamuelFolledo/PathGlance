import SwiftUI
import UIKit

// A header that lets what scrolls show through it, in one sweep from the top of the
// screen to the lower edge of whatever is pinned: no block behind a title or tabs, and
// no seam between them and a bar pinned under them. The softening is the system's own
// (iOS 26's soft scroll edge effect over a `safeAreaBar`).
//
// This file stands alone: SwiftUI and UIKit only, nothing of the app's. Three pieces:
//
// 1. `pinnedBarTop { bar }` on a scroll view that sits directly under the status bar:
//
//        List { rows }
//            .pinnedBarTop { SegmentedTabs() }
//
// 2. `glassHeader { header }` on a container whose pages scroll by themselves (a sideways
//    pager, a ZStack of tabs), with `underGlassHeader` on each page's scroll view:
//
//        Pager {
//            ScrollView { content }
//                .underGlassHeader { PinnedStrip() }   // or .underGlassHeader()
//        }
//        .glassHeader { VStack { Title(); Tabs() } }
//
//    The header is laid over the pages and measured; the pages run to the top of the
//    screen; each page's scroll view takes the header's height and then its own bar as
//    one `safeAreaBar`, so one effect covers both. A pager let up under a `safeAreaBar`
//    of its own gives its pages neither the inset nor the effect, which is why the bar
//    belongs to each page.
//
// Keep the header's height independent of how far a page is scrolled: the pages are
// inset by it, and a height that follows the scrolling feeds the scrolling back.
// With Reduce Transparency on the bar is drawn on `solid`, with nothing showing through.

extension View {
    /// Pins `bar` above this scrolling screen with nothing behind it: the content scrolls
    /// up under the bar and is softened there. Put it on the scroll view or list.
    func pinnedBarTop<Bar: View>(@ViewBuilder _ bar: () -> Bar) -> some View {
        scrollEdgeEffectStyle(.soft, for: .top)
            .safeAreaBar(edge: .top, spacing: 0) { bar() }
    }

    /// Lays `header` over this view's pages instead of stacking it above them, and lets
    /// the pages run to the top of the screen. `bottomPadding` is the room kept under the
    /// header before a page's content or pinned bar begins. Put `underGlassHeader` on
    /// each page's scroll view.
    func glassHeader<Header: View>(bottomPadding: CGFloat = 8, @ViewBuilder _ header: () -> Header) -> some View {
        modifier(GlassHeaderModifier(header: header(), bottomPadding: bottomPadding))
    }

    /// For a page's scroll view inside a `glassHeader` screen: starts its content clear
    /// of the header and of `bar`, which is pinned right under the header, while what
    /// scrolls passes up under both and shows through, softened. `solid` is what stands
    /// behind them with Reduce Transparency on.
    func underGlassHeader<Bar: View>(solid: Color = Color(uiColor: .systemGroupedBackground), @ViewBuilder bar: () -> Bar) -> some View {
        modifier(UnderGlassHeaderModifier(bar: bar(), solid: solid))
    }

    func underGlassHeader(solid: Color = Color(uiColor: .systemGroupedBackground)) -> some View {
        modifier(UnderGlassHeaderModifier(bar: EmptyView(), solid: solid))
    }
}

extension EnvironmentValues {
    /// How far down from the top of the screen a `glassHeader` ends, status bar
    /// included, for the pages under it.
    @Entry var glassHeaderInset: CGFloat = 0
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
    let solid: Color
    @Environment(\.glassHeaderInset) private var inset
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        content
            .scrollEdgeEffectStyle(.soft, for: .top)
            // One bar for the header's room and the pinned bar: one effect over both.
            .safeAreaBar(edge: .top, spacing: 0) {
                VStack(spacing: 0) {
                    // The header itself lies over this, in the screen's overlay.
                    //
                    // The system only draws the scroll edge effect over a bar that holds
                    // a control it can see. A page with no pinned bar of its own has
                    // none, and its rows then pass under the header sharp (seen on the
                    // Issues tab, 2026-12-03; an empty button a point wide was not
                    // enough). So there is one here: it does nothing, cannot be reached,
                    // and is drawn too faintly to make out.
                    Color.gray.opacity(0.01)
                        .frame(height: inset)
                        // The label is a bare shape, never words: words showed through as a ghost
                        // behind the title (seen 2026-12-03).
                        .overlay {
                            Button { } label: { Capsule().fill(.gray).frame(width: 44, height: 12) }
                                .buttonStyle(.plain).opacity(0.02).accessibilityHidden(true)
                        }
                        .allowsHitTesting(false)
                    bar
                }
                .frame(maxWidth: .infinity)
                .background {
                    // Reduce Transparency: nothing shows through, a plain color instead.
                    if reduceTransparency {
                        solid.allowsHitTesting(false)
                    }
                }
            }
    }
}
