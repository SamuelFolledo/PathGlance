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

    init<Content: View>(_ placement: TabBarAccessoryPlacement, isHidden: Bool = false, showsOverSheets: Bool = false,
                        @ViewBuilder content: () -> Content) {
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
    /// Told where the row and its lifted accessories stand on screen, for the room under
    /// the pages' content (`BottomRoom`). A lifted accessory counts by its resting place,
    /// shown or not.
    var onFrames: (TabBarRowFrames) -> Void = { _ in }
    @ViewBuilder let bar: () -> Bar

    @Environment(\.screenTurn) private var turn
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var room = RowRoom()
    /// The row's frame on screen.
    @State private var rowFrame: CGRect = .zero
    @State private var widths: [TabBarAccessorySide: CGFloat] = [:]

    private var layout: TabBarRowLayout {
        let housing = SensorHousing(turn: turn, left: room.left, right: room.right)
        return TabBarRowLayout(width: room.width, safeLeft: room.left, safeRight: room.right,
                               sides: PageSides(left: room.left, right: room.right, housing: housing),
                               margin: Theme.Spacing.contentSide, barWidth: barWidth, spacing: Theme.Spacing.sm,
                               edgeRoom: Theme.Spacing.xs,
                               leading: leading.map { .init(placement: $0.placement, width: widths[.leading] ?? height) },
                               trailing: trailing.map { .init(placement: $0.placement, width: widths[.trailing] ?? height) })
    }

    /// How far above the row's top a lifted accessory's lower edge stands.
    private var lift: CGFloat {
        TabBarStack.liftedBottom(footerHeight: footerHeight, footerGap: Theme.Spacing.md, gap: Theme.Spacing.md)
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
                        accessoryView(accessory, side: side, spot: spot, layout: layout)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        // The row is the whole screen's width: an outer accessory is placed from the
        // screen's edges and the page's sides.
        .onGeometryChange(for: RowRoom.self) { proxy in
            RowRoom(width: proxy.size.width.rounded(), left: proxy.safeAreaInsets.leading.rounded(),
                    right: proxy.safeAreaInsets.trailing.rounded())
        } action: { room = $0 }
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global).integral } action: { rowFrame = $0 }
        .onChange(of: frames(layout), initial: true) { _, frames in onFrames(frames) }
        .ignoresSafeArea(.container, edges: .horizontal)
        .background {
            // Never seen: each accessory at its own size, for the row's rule.
            ZStack {
                ForEach(TabBarAccessorySide.allCases, id: \.self) { side in
                    if let accessory = side == .leading ? leading : trailing {
                        accessory.content
                            .fixedSize()
                            .frame(minWidth: height)
                            .frame(height: height)
                            .fixedSize()
                            .onGeometryChange(for: CGFloat.self) { $0.size.width.rounded(.up) } action: { widths[side] = $0 }
                    }
                }
            }
            .hidden()
            .accessibilityHidden(true)
            .allowsHitTesting(false)
        }
    }

    /// The row and the lifted accessories' resting places, on screen.
    private func frames(_ layout: TabBarRowLayout) -> TabBarRowFrames {
        let lifted = TabBarAccessorySide.allCases.compactMap { layout.spot($0) }.filter { !$0.isInRow }.map { spot in
            CGRect(x: rowFrame.minX + spot.minX, y: rowFrame.minY - lift - height, width: spot.width, height: height)
        }
        return TabBarRowFrames(row: rowFrame, lifted: rowFrame == .zero ? [] : lifted)
    }

    @ViewBuilder
    private func accessoryView(_ accessory: TabBarAccessory, side: TabBarAccessorySide, spot: TabBarRowLayout.Spot,
                               layout: TabBarRowLayout) -> some View {
        let shows = TabBarStack.showsAccessory(isHidden: accessory.isHidden, isSheetUp: isSheetUp, showsOverSheets: accessory.showsOverSheets)
        let rise = spot.isInRow ? 0 : lift + height
        let hidden = layout.hiddenOffset(side, rise: rise, reduceMotion: reduceMotion)
        accessory.content
            .fixedSize()
            .frame(minWidth: height)
            .frame(width: spot.width, height: height)
            .position(x: spot.minX + spot.width / 2, y: spot.isInRow ? height / 2 : -lift - height / 2)
            .offset(shows ? .zero : hidden)
            .opacity(shows ? 1 : 0)
            .allowsHitTesting(shows)
            .accessibilityHidden(!shows)
            // An inner one slides out from behind the bar: the bar is over it.
            .zIndex(accessory.placement == .inner ? -1 : 1)
            .animation(reduceMotion ? Theme.Motion.mark : Theme.Motion.row, value: shows)
            // Rising over a footer and coming down again, and moving between the row
            // and above it as the screen turns.
            .animation(reduceMotion ? nil : Theme.Motion.sheet, value: lift)
            .animation(reduceMotion ? nil : Theme.Motion.sheet, value: spot.isInRow)
    }
}

/// Where a tab bar's row and its lifted accessories stand on screen.
struct TabBarRowFrames: Equatable {
    var row: CGRect
    var lifted: [CGRect]
}

/// The row's width and the screen's own insets at its two sides.
private struct RowRoom: Equatable {
    var width: CGFloat = 0
    var left: CGFloat = 0
    var right: CGFloat = 0
}
