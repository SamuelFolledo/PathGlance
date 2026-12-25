import SwiftUI

/// The three tabs under one tab bar of our own. The bar is ours, not the system's, for
/// two things the system's cannot do: a station button beside it, and sheets that run on
/// underneath it while it stays in view.
struct ContentView: View {
    @EnvironmentObject private var model: AppModel
    /// The phone's own text size, which the app follows.
    @Environment(\.dynamicTypeSize) private var systemTextSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Set when the loading screen's train has left after its wait.
    @State private var loadingScreenDone = false
    /// The count being typed into a `CountRow`, if any, on whichever tab.
    @StateObject private var counts = CountEditSession()
    /// The footer the tab showing has pinned over its bottom, if any (`pinnedFooter`).
    @State private var footer: PinnedFooterItem?
    /// A sheet or popup is up on some tab, or over all of them.
    @State private var isSheetUp = false
    /// Where the tab's footer stands while it is above the tab bar.
    @State private var footerFrame: CGRect?
    /// How far above the tab bar's row its lifted accessories reach, if any.
    @State private var liftedReach: CGFloat?
    /// The screen's bottom edge and its bottom safe edge (the home indicator).
    @State private var screenBottom = ScreenBottom()

    /// The room the pages' scrolling content keeps under it, from the screen's bottom edge:
    /// the top padding above whatever is highest at the bottom (`BottomRoom`).
    private var bottomRoom: CGFloat? {
        guard screenBottom.isMeasured else { return nil }
        // Heights above the bottom safe edge, from the bar's own sizes (`AppTabBar`): the
        // row's top; the footer's, which the page stands the padding over the bar's
        // region; the lifted accessories', over the row.
        let row = Theme.Spacing.xxs + Theme.Size.tabBar
        let region = row + Theme.Spacing.tight
        var tops = [row]
        if let footerFrame { tops.append(region + Theme.Spacing.md + footerFrame.height) }
        if let liftedReach { tops.append(row + liftedReach) }
        return BottomRoom(
            safeBottom: screenBottom.safe,
            tops: tops
        ).inset(padding: Theme.Spacing.top.content)
    }

    var body: some View {
        ZStack {
            // All three stay alive so each keeps its place; only the picked one shows.
            page(.trains) { TrainsView().ignoresSafeArea(.keyboard, edges: .bottom) }
            page(.issues) { IssuesView().ignoresSafeArea(.keyboard, edges: .bottom) }
            page(.widget) { WidgetView() }
        }
        // A tab's Cancel and Save, or whatever else it pins there: the tab draws them
        // above the tab bar, under its own sheets (`ScreenLayers`); the root draws them
        // in the bar's place over the keypad while a count is typed.
        // Every page's scrolling content ends the top padding above the highest of the
        // home indicator, the tab bar, the footer and the lifted accessories.
        .environment(\.bottomRoom, bottomRoom)
        .onPinnedFooterChange { footer = $0 }
        .pinnedFooterArea(footer, isKeyboardUp: counts.isEditing) { footerFrame = $0 }
        // The sheets more than one tab opens, over whichever tab or sheet asked.
        .appSheet(
            item: $model.popup,
            isCovered: model.guide != nil,
            title: \.title
        ) { popup in
            AppPopupContentView(popup: popup)
        }
        // Over whichever tab or sheet asked the question.
        .appSheet(
            item: $model.guide,
            style: .popup,
            title: \.title
        ) { guide in
            GuideView(guide: guide) { model.guide = nil }
        }
        .onSheetUpChange { isSheetUp = $0 }
        // The tab bar is the top layer, over every sheet and popup, unless the theme
        // puts it under them (`ScreenLayers`, the owner, 2026-12-13).
        .safeAreaInset(edge: .bottom, spacing: 0) {
            let showsBar = Theme.Layers.screen.showsBar(isSheetUp: isSheetUp)
            BottomBar(
                counts: counts,
                footer: footer,
                footerHeight: footerFrame?.height,
                isSheetUp: isSheetUp
            ) { liftedReach = $0 }
                // The screen's side insets, which the bottom inset is not told.
                .environment(\.screenSideInsets, screenBottom.sides)
                .opacity(showsBar ? 1 : 0)
                .allowsHitTesting(showsBar)
                .accessibilityHidden(!showsBar)
        }
        .onGeometryChange(for: ScreenBottom.self) { proxy in
            ScreenBottom(
                isMeasured: true,
                safe: proxy.safeAreaInsets.bottom.rounded(),
                sides: PageSides(
                    leading: proxy.safeAreaInsets.leading,
                    trailing: proxy.safeAreaInsets.trailing
                )
            )
        } action: { screenBottom = $0 }
        // Under the loading screen nothing is there for VoiceOver or a UI test to find.
        .accessibilityHidden(coveredByLoadingScreen)
        .overlay {
            if coveredByLoadingScreen {
                FirstLoadScreen { loadingScreenDone = true }.transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : Theme.Motion.content, value: coveredByLoadingScreen)
        .environmentObject(counts)
        // The custom fade's softness, the rider's from Settings or the theme's, for every header.
        .environment(\.headerBlur, model.headerSoftness)
        // Apple's scroll edge effect or the custom fade, chosen in Settings, for every header.
        .environment(\.headerEffect, model.headerEffect)
        // Which way up the interface stands, for every page's sides.
        .readsScreenTurn()
        // Another tab came forward: like a touch anywhere else, the keypad goes and the
        // number stays in its field, unsaved.
        .onChange(of: model.tab) { counts.finish() }
        .dynamicTypeSize(AppModel.textSize(system: systemTextSize, offset: model.textSizeOffset))
        #if DEBUG
        .modifier(DemoHooks(model: model))
        #endif
    }

    private var coveredByLoadingScreen: Bool {
        model.startsWithLoadingScreen && !loadingScreenDone
    }

    private func page<Content: View>(
        _ tab: AppTab,
        @ViewBuilder content: () -> Content
    ) -> some View {
        let isShowing = model.tab == tab
        return content()
            .opacity(isShowing ? 1 : 0)
            .allowsHitTesting(isShowing)
            // Each page is an accessibility container of its own, so the one showing (on
            // top) answers a touch first: flat, the three tabs' headers lay side by side in
            // the tree and a touch on the Widget shape tabs found the Issues line tabs
            // (2026-12-24). The hidden pages' contents stay in the tree all the same:
            // neither the fold nor `accessibilityHidden` took them out in the iOS 27
            // simulator (`docs/decisions/shared.md`, 2026-12-24).
            .accessibilityElement(children: isShowing ? .contain : .ignore)
            .accessibilityHidden(!isShowing)
            // The page showing is always on top, so nothing hidden ever lies over it.
            .zIndex(isShowing ? 1 : 0)
    }
}

/// What the screen keeps clear at its bottom and its sides.
private struct ScreenBottom: Equatable {
    var isMeasured = false
    var safe: CGFloat = 0
    /// What the screen keeps clear at its left and right.
    var sides = PageSides.none
}

/// The screen's bottom edge, which the keyboard pushes up: the tab bar, and in its place
/// while a count is typed the tab's pinned footer (Cancel and Save once the number has
/// changed). The tab bar stays where it is, unseen, so the edge keeps one height and the
/// pages are not laid out again when the keypad comes or goes for the bar's sake.
private struct BottomBar: View {
    @ObservedObject var counts: CountEditSession
    let footer: PinnedFooterItem?
    let footerHeight: CGFloat?
    let isSheetUp: Bool
    let onLifted: (CGFloat?) -> Void

    var body: some View {
        AppTabBar(
            footerHeight: footerHeight,
            isSheetUp: isSheetUp,
            onLifted: onLifted
        )
            .pinnedFooterBar(footer, isKeyboardUp: counts.isEditing) { counts.barFrame = $0 }
            // Clear behind the tab bar: it floats over the rows. (The same container can
            // be asked for the header's blur, `blurs: true`; nothing asks today.)
            .footerContainer()
    }
}

/// The tabs in a pill centered on the screen, with two accessories of the same height
/// (`TabBarRow`): the station button pinned at the pill's left (inner, leading), with the
/// look of a tab at rest and of the picked tab while its list is open; and "Now" pinned at
/// the page's right side (outer, trailing), offered while the Trains list stands away from
/// the next train. Where the row has no room for one, it stands above the bar and above
/// Cancel and Save. Both hide while a sheet is up. Tapping the tab already showing resets it.
struct AppTabBar: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var location: LocationService
    @State private var showsStations = false
    /// The height of the tab's footer while it stands above the bar.
    var footerHeight: CGFloat?
    var isSheetUp = false
    /// Told how far above the bar's row its lifted accessories reach.
    var onLifted: (CGFloat?) -> Void = { _ in }

    /// The pill's width: three tabs.
    static let pillWidth = Theme.Size.tabBarPill

    struct Item {
        let tab: AppTab
        let title: String
        let symbol: String
        let id: String
    }

    /// The tabs, in order. The loading screen draws the same names and symbols.
    static let items = [
        Item(
            tab: .trains,
            title: "Trains",
            symbol: "tram.fill",
            id: "tab-trains"
        ),
        Item(
            tab: .issues,
            title: "Issues",
            symbol: "exclamationmark.triangle.fill",
            id: "tab-issues"
        ),
        Item(
            tab: .widget,
            title: "Widget",
            symbol: "rectangle.on.rectangle",
            id: "tab-widget"
        ),
    ]

    var body: some View {
        TabBarRow(
            barWidth: Self.pillWidth,
            height: Theme.Size.tabBar,
            leading: TabBarAccessory(.inner) { stationButton },
            trailing: TabBarAccessory(.outer, isHidden: !showsNow) { nowButton },
            isSheetUp: isSheetUp,
            footerHeight: footerHeight,
            onLifted: onLifted
        ) {
            pill
        }
        .padding(.top, Theme.Spacing.tight)
        .padding(.bottom, Theme.Spacing.xxs)
    }

    /// "Now" is offered on the Trains tab while its list stands away from the next train.
    private var showsNow: Bool {
        model.tab == .trains && model.schedule != nil && model.nowIsOffered
    }

    /// "Now": takes the Trains list back to the next train. As high as the bar, in the
    /// bar's glass, its word at the bar's fixed size.
    private var nowButton: some View {
        HoldSafeButton {
            model.requestNow()
        } label: {
            Text(AppTabBar.nowTitle)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .padding(.horizontal, Theme.Spacing.md)
                .frame(minWidth: Theme.Size.tabBar, minHeight: Theme.Size.tabBar)
                .barGlass(in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .dynamicTypeSize(.large)
        .accessibilityLabel(AppTabBar.nowTitle)
        .accessibilityHint(AppTabBar.nowHint)
        .accessibilityIdentifier("backToNow")
        .infoPopover(
            AppTabBar.nowTitle,
            AppTabBar.nowHint,
            "It shows once the list has moved some way from the next train."
        )
    }

    /// The word on the button that takes the list back to the next train.
    static let nowTitle = "Now"
    static let nowHint = "Takes the list back to the next train."

    private var pill: some View {
        HStack(spacing: 0) {
            ForEach(Self.items, id: \.id) { item in
                button(item)
            }
        }
        .padding(Theme.Spacing.xs)
        .frame(width: Self.pillWidth, height: Theme.Size.tabBar)
        // The system's own glass and nothing under it, as UsualSpots' tab bar has: rows
        // passing beneath show through, bent and blurred (`barGlass`).
        .barGlass(in: .capsule)
    }

    private var stationButton: some View {
        let station = model.station(nearest: location.station)
        return Button {
            // Choosing a station is about the trains, so the list it changes comes forward
            // first and the menu opens over it.
            if StationChoice.bringsTrainsForward(
                tab: model.tab,
                isShowing: showsStations
            ) { model.select(.trains) }
            showsStations.toggle()
        } label: {
            Text(station.badge)
                .font(
                    .system(
                        size: StationChoice.badgeFontSize(station.badge),
                        weight: .bold,
                        design: .rounded
                    )
                )
                .foregroundStyle(showsStations ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                .frame(width: Theme.Size.tabBar, height: Theme.Size.tabBar)
                .background(
                    showsStations ? AnyShapeStyle(.tint.opacity(0.15)) : AnyShapeStyle(.clear),
                    in: .circle
                )
                .barGlass(in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .popover(isPresented: $showsStations) {
            StationMenu(isShowing: $showsStations)
        }
        .accessibilityLabel(StationChoice.buttonLabel(station))
        .accessibilityAddTraits(showsStations ? .isSelected : [])
        .accessibilityIdentifier("stationButton")
        // "Favorite stops" in a train's menu: the stars are in this list.
        .onChange(of: model.favoritesRequests) { showsStations = true }
    }

    private func button(_ item: Item) -> some View {
        let isSelected = model.tab == item.tab
        let badge = TabBadge.count(tab: item.tab, issues: model.badgeIssues.count)
        return Button {
            if isSelected { ListAimLog.note(
                "tab \(item.title) tapped again: back to now on Trains"
            ) }
            model.select(item.tab)
        } label: {
            VStack(spacing: 2) {
                Image(systemName: item.symbol)
                    .font(.system(size: 18))
                    .overlay(alignment: .topTrailing) {
                        if badge > 0 {
                            Text("\(badge)")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, Theme.Spacing.badgeSide)
                                .padding(.vertical, Theme.Spacing.hairline)
                                .background(.red, in: .capsule)
                                .offset(x: 12, y: -6)
                        }
                    }
                Text(item.title)
                    .font(.caption2.weight(.medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                isSelected ? AnyShapeStyle(.tint.opacity(0.15)) : AnyShapeStyle(.clear),
                in: .capsule
            )
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        // The bar keeps its size whatever the app's text size is set to.
        .dynamicTypeSize(.large)
        .accessibilityLabel(TabBadge.label(title: item.title, count: badge))
        .accessibilityAddTraits(isSelected ? [.isSelected, .isButton] : .isButton)
        .accessibilityIdentifier(item.id)
    }
}

#Preview {
    ContentView()
        .environmentObject(AppModel())
        .environmentObject(LocationService.shared)
}
