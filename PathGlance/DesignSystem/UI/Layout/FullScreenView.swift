import SwiftUI

// TODO: iOS-69 FullScreenView takes UsualSpots' name (`UI.Screen.full`, `FullScreenView`: a scrolling body over a pinned bottom),
// grown here into the container every tab uses: the header container on top, a scroll view by default, the top padding, the
// bottom room (`BottomRoom`), the page's sides and margins, and the footer container. When PathGlance adopts FolledoUI the tabs'
// `FullScreenView(scrolls: false)` becomes the package's tab screen with its pager.
// TODO: iOS-65 One full screen container in FolledoUI with a scroll view by default (the owner, 2026-12-13: "it should come
// with ScrollView (by default since I think almost every view wants a scrollview) and the client just passes the content to it").

/// A screen over the whole display: its header over what scrolls (`HeaderContainerView`,
/// blurred), **a scroll view by default** with the content kept inside the page's sides
/// and margins, the top padding under the header and the bottom room above whatever is
/// lowest-but-highest at the bottom (`BottomRoom`), and an optional bar at the bottom in a
/// `FooterContainerView` (clear by default). The client passes its content only.
///
/// `scrolls: false` is for a screen that brings its own scroll views, a pager of lists:
/// the content is laid under the header as it is, and each page's scroll view takes
/// `underGlassHeader` and `bottomRoom()` itself.
struct FullScreenView<Header: View, Content: View, Bottom: View>: View {
    var scrolls = true
    /// The page's colour: behind everything, and the tint of the header's blur.
    var color = Color(uiColor: .systemGroupedBackground)
    /// What a header part that comes and goes leaves empty (`HeaderRoom`).
    var givesBack: CGFloat = 0
    /// The header's effect, or `nil` for the one set at the root.
    var effect: HeaderEffect?
    let header: Header
    let content: Content
    let bottom: Bottom

    init(
        scrolls: Bool = true,
        color: Color = Color(uiColor: .systemGroupedBackground),
        givesBack: CGFloat = 0,
        effect: HeaderEffect? = nil,
        @ViewBuilder header: () -> Header,
        @ViewBuilder content: () -> Content,
        @ViewBuilder bottom: () -> Bottom
    ) {
        self.scrolls = scrolls
        self.color = color
        self.givesBack = givesBack
        self.effect = effect
        self.header = header()
        self.content = content()
        self.bottom = bottom()
    }

    var body: some View {
        Group {
            if scrolls {
                ScrollView {
                    content
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, Theme.Spacing.contentSide)
                        // The top padding under the header, clear of its blur, inside the page's sides.
                        .firstUnderGlassHeader()
                }
                .underGlassHeader(color: color)
                .bottomRoom()
            } else {
                content
            }
        }
        .glassHeader(givesBack: givesBack, effect: effect) { header }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if Bottom.self != EmptyView.self { bottom.footerContainer() }
        }
        .background(color)
    }
}

extension FullScreenView where Bottom == EmptyView {
    /// A full screen with no bar of its own at the bottom: a tab, whose tab bar the root holds.
    init(
        scrolls: Bool = true,
        color: Color = Color(uiColor: .systemGroupedBackground),
        givesBack: CGFloat = 0,
        effect: HeaderEffect? = nil,
        @ViewBuilder header: () -> Header,
        @ViewBuilder content: () -> Content
    ) {
        self.init(
            scrolls: scrolls,
            color: color,
            givesBack: givesBack,
            effect: effect,
            header: header,
            content: content
        ) { EmptyView() }
    }
}

extension EnvironmentValues {
    /// The room scrolling content keeps under it, from the screen's bottom edge
    /// (`BottomRoom.inset`), told by the root that holds the tab bar and the footer; `nil`
    /// where nothing said.
    @Entry var bottomRoom: CGFloat?
}

extension View {
    /// For a scroll view of a full screen: its content ends the top padding above whatever
    /// is highest at the bottom (`BottomRoom`), and follows the footer and the bar as they
    /// come and go. A margin at its end only: where the list stands does not move.
    func bottomRoom() -> some View {
        modifier(BottomRoomModifier())
    }
}

private struct BottomRoomModifier: ViewModifier {
    @Environment(\.bottomRoom) private var room
    /// What the system already keeps clear at the scroll view's end (the bar's region laid
    /// in the safe area, a keyboard); 0 for a list that ignores the bottom safe area.
    @State private var safeBottom: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .contentMargins(
                .bottom,
                BottomRoom.margin(
                    room: room,
                    scrollSafeBottom: safeBottom,
                    padding: Theme.Spacing.top.content
                ),
                for: .scrollContent
            )
            .onGeometryChange(
                for: CGFloat.self
            ) { $0.safeAreaInsets.bottom.rounded() } action: { safeBottom = $0 }
    }
}
