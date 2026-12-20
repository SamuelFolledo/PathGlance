import SwiftUI

// TODO: iOS-69 FolledoUI's tab container draws its bar and accessories; PathGlance's AppTabBar then hands it its station button
// (inner, leading) and "Now" (outer, trailing) and this view goes.

/// One accessory of the tab bar: what it shows, where it is pinned, and whether its owner
/// wants it shown. Its owner keeps that state (a list knows when it has been scrolled
/// away); the bar only reads it, so it takes a value, not a binding.
struct TabBarAccessory {
    var placement: TabBarAccessoryPlacement
    var isHidden: Bool
    /// Keep it shown while a sheet or popup is up. Off by default: it hides with them.
    var showsOverSheets: Bool
    let content: AnyView

    init<Content: View>(
        _ placement: TabBarAccessoryPlacement,
        isHidden: Bool = false,
        showsOverSheets: Bool = false,
        @ViewBuilder content: () -> Content
    ) {
        self.placement = placement
        self.isHidden = isHidden
        self.showsOverSheets = showsOverSheets
        self.content = AnyView(content())
    }
}

/// The tab bar centred at the bottom of the screen with up to two accessories, the same
/// height as the bar and level with it, each beside the bar or at the page's side, and
/// lifted above the bar and its footer where the row has no room for it
/// (`TabBarRowLayout`, `TabBarStack`). Put it where the bar goes (the root's bottom inset);
/// it reaches the screen's edges itself.
struct TabBarRow<Bar: View>: View {
    let barWidth: CGFloat
    let height: CGFloat
    var leading: TabBarAccessory?
    var trailing: TabBarAccessory?
    /// A sheet or popup is up.
    var isSheetUp = false
    /// The page's footer showing over the row, if any: its height.
    var footerHeight: CGFloat?
    /// Told how far above the row's top the lifted accessories reach (`nil` with none),
    /// for the room under the pages' content (`BottomRoom`). Worked out from the layout,
    /// not read from the screen, and counted shown or not: their resting place.
    var onLifted: (CGFloat?) -> Void = { _ in }
    @ViewBuilder let bar: () -> Bar

    @Environment(\.screenTurn) private var turn
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.screenSideInsets) private var screenSides
    @Environment(\.horizontalSizeClass) private var widthClass
    @Environment(\.verticalSizeClass) private var heightClass
    @State private var room = RowRoom()
    @State private var widths: [TabBarAccessorySide: CGFloat] = [:]

    private var layout: TabBarRowLayout {
        // The screen's own side insets: the row's, or the root's where the row is told none.
        let left = max(room.left, screenSides.leading), right = max(
            room.right,
            screenSides.trailing
        )
        let housing = SensorHousing(turn: turn, left: left, right: right)
        return TabBarRowLayout(
            width: room.width,
            safeLeft: left,
            safeRight: right,
            sides: PageSides(left: left, right: right, housing: housing),
            margin: Theme.Spacing.contentSide,
            barWidth: barWidth,
            spacing: Theme.Spacing.sm,
            edgeRoom: Theme.Spacing.xs,
            leading: leading.map { .init(
                placement: $0.placement,
                width: widths[.leading] ?? height
            ) },
            trailing: trailing.map { .init(
                placement: $0.placement,
                width: widths[.trailing] ?? height
            ) },
            outerFollowsBar: TabBarRowLayout.outerFollowsBar(
                horizontalCompact: widthClass == .compact,
                verticalCompact: heightClass == .compact
            )
        )
    }

    /// How far above the row's top a lifted accessory's lower edge stands.
    private var lift: CGFloat {
        TabBarStack.liftedBottom(
            footerHeight: footerHeight,
            footerGap: Theme.Spacing.md,
            gap: Theme.Spacing.md
        )
    }

    var body: some View {
        let layout = layout
        ZStack(alignment: .topLeading) {
            Color.clear
            bar()
                .frame(width: barWidth, height: height)
                .position(x: layout.barMinX + barWidth / 2, y: height / 2)
            if room.width > 0 {
                ForEach(TabBarAccessorySide.allCases, id: \.self) { side in
                    if let accessory = side == .leading ? leading : trailing, let spot = layout.spot(side) {
                        accessoryView(
                            accessory,
                            side: side,
                            spot: spot,
                            layout: layout
                        )
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        // The row is the whole screen's width: an outer accessory is placed from the
        // screen's edges and the page's sides.
        .onGeometryChange(for: RowRoom.self) { proxy in
            RowRoom(
                width: proxy.size.width.rounded(),
                left: proxy.safeAreaInsets.leading.rounded(),
                right: proxy.safeAreaInsets.trailing.rounded()
            )
        } action: { room = $0 }
        .onChange(
            of: layout.hasLifted ? lift + height : nil,
            initial: true
        ) { _, reach in onLifted(reach) }
        .ignoresSafeArea(.container, edges: .horizontal)
    }

    @ViewBuilder
    private func accessoryView(
        _ accessory: TabBarAccessory,
        side: TabBarAccessorySide,
        spot: TabBarRowLayout.Spot,
        layout: TabBarRowLayout
    ) -> some View {
        let shows = TabBarStack.showsAccessory(
            isHidden: accessory.isHidden,
            isSheetUp: isSheetUp,
            showsOverSheets: accessory.showsOverSheets
        )
        let hidden = layout.hiddenOffset(side, reduceMotion: reduceMotion)
        // Hidden, it is not there at all once it has slid out: `accessibilityHidden` on a
        // transparent accessory behind the bar left it in the accessibility tree, where
        // XCTest found it and VoiceOver could have read it (seen 2026-12-18). So it comes
        // and goes as a transition, the same slide and fade as before, and is taken out of
        // the hierarchy when its slide out ends (2026-12-20). It is drawn hidden only
        // until its width has been read once, so its first slide in starts from the
        // right place.
        ZStack {
            if TabBarStack.isPresent(shows: shows, isMeasured: widths[side] != nil) {
                accessory.content
                    .fixedSize()
                    .frame(minWidth: height)
                    // Its own width, for the row's rule, read from the one copy on screen.
                    // Until 2026-12-14 a second, hidden copy was laid out for it, and a
                    // popover the accessory carries (the station list) was asked of both
                    // copies and never appeared: the button turned blue and nothing opened.
                    .onGeometryChange(
                        for: CGFloat.self
                    ) { $0.size.width.rounded(.up) } action: { widths[side] = $0 }
                    .frame(width: spot.width, height: height)
                    .position(
                        x: spot.minX + spot.width / 2,
                        y: spot.isInRow ? height / 2 : -lift - height / 2
                    )
                    .offset(shows ? .zero : hidden)
                    .opacity(shows ? 1 : 0)
                    .allowsHitTesting(shows)
                    .accessibilityHidden(!shows)
                    .transition(.offset(hidden).combined(with: .opacity))
            }
        }
        // One that slides out from behind the bar: the bar is over it.
        .zIndex(layout.placement(side) == .inner && spot.isInRow ? -1 : 1)
        .animation(reduceMotion ? Theme.Motion.mark : Theme.Motion.row, value: shows)
        // Rising over a footer and coming down again, and moving between the row
        // and above it as the screen turns.
        .animation(reduceMotion ? nil : Theme.Motion.sheet, value: lift)
        .animation(reduceMotion ? nil : Theme.Motion.sheet, value: spot.isInRow)
        // From beside the bar to the screen's edge as the phone turns on its side.
        .animation(reduceMotion ? nil : Theme.Motion.sheet, value: spot.minX)
    }
}

/// The row's width and the screen's own insets at its two sides.
private struct RowRoom: Equatable {
    var width: CGFloat = 0
    var left: CGFloat = 0
    var right: CGFloat = 0
}
