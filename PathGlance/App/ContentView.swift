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
        .onPinnedFooterChange { footer = $0 }
        .pinnedFooterArea(footer, isKeyboardUp: counts.isEditing)
        // The sheets more than one tab opens, over whichever tab or sheet asked.
        .appSheet(item: $model.popup, isCovered: model.guide != nil, title: \.title) { popup in
            AppPopupContentView(popup: popup)
        }
        // Over whichever tab or sheet asked the question.
        .appSheet(item: $model.guide, style: .popup, title: \.title) { guide in
            GuideView(guide: guide) { model.guide = nil }
        }
        .onSheetUpChange { isSheetUp = $0 }
        // The tab bar is the top layer, over every sheet and popup, unless the theme
        // puts it under them (`ScreenLayers`, the owner, 2026-12-13).
        .safeAreaInset(edge: .bottom, spacing: 0) {
            let showsBar = Theme.Layers.screen.showsBar(isSheetUp: isSheetUp)
            BottomBar(counts: counts, footer: footer)
                .opacity(showsBar ? 1 : 0)
                .allowsHitTesting(showsBar)
                .accessibilityHidden(!showsBar)
        }
        // Under the loading screen nothing is there for VoiceOver or a UI test to find.
        .accessibilityHidden(coveredByLoadingScreen)
        .overlay {
            if coveredByLoadingScreen {
                FirstLoadScreen { loadingScreenDone = true }.transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : Theme.Motion.content, value: coveredByLoadingScreen)
        .environmentObject(counts)
        // The header blur chosen in Settings, for every header.
        .environment(\.headerBlur, model.headerBlur)
        // Debug builds compare ways of showing a strip's peeks (`StripPeek`).
        .environment(\.stripPeek, model.stripPeek)
        // Which way up the interface stands, for every page's sides.
        .readsScreenTurn()
        // Another tab came forward: like a touch anywhere else, the keypad goes and the
        // number stays in its field, unsaved.
        .onChange(of: model.tab) { counts.finish() }
        .dynamicTypeSize(AppModel.textSize(system: systemTextSize, offset: model.textSizeOffset))
    }

    private var coveredByLoadingScreen: Bool {
        model.startsWithLoadingScreen && !loadingScreenDone
    }

    private func page<Content: View>(_ tab: AppTab, @ViewBuilder content: () -> Content) -> some View {
        let isShowing = model.tab == tab
        return content()
            .opacity(isShowing ? 1 : 0)
            .allowsHitTesting(isShowing)
            .accessibilityHidden(!isShowing)
            // The page showing is always on top, so nothing hidden ever lies over it.
            .zIndex(isShowing ? 1 : 0)
    }
}

/// The screen's bottom edge, which the keyboard pushes up: the tab bar, and in its place
/// while a count is typed the tab's pinned footer (Cancel and Save once the number has
/// changed). The tab bar stays where it is, unseen, so the edge keeps one height and the
/// pages are not laid out again when the keypad comes or goes for the bar's sake.
private struct BottomBar: View {
    @ObservedObject var counts: CountEditSession
    let footer: PinnedFooterItem?

    var body: some View {
        AppTabBar()
            .pinnedFooterBar(footer, isKeyboardUp: counts.isEditing) { counts.barFrame = $0 }
            // Clear behind the tab bar: it floats over the rows. (The same container can
            // be asked for the header's fade, `fades: true`; nothing asks today.)
            .underBarFade()
    }
}

/// The tabs in a pill centered on the screen, and the station button at its left: the
/// same height, the same look as a tab at rest, and the look of the picked tab while its
/// list is open. Tapping the tab already showing resets it.
struct AppTabBar: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var location: LocationService
    @State private var showsStations = false

    struct Item {
        let tab: AppTab
        let title: String
        let symbol: String
        let id: String
    }

    /// The tabs, in order. The loading screen draws the same names and symbols.
    static let items = [
        Item(tab: .trains, title: "Trains", symbol: "tram.fill", id: "tab-trains"),
        Item(tab: .issues, title: "Issues", symbol: "exclamationmark.triangle.fill", id: "tab-issues"),
        Item(tab: .widget, title: "Widget", symbol: "rectangle.on.rectangle", id: "tab-widget"),
    ]

    var body: some View {
        // The station button sits right at the pill's left edge, portrait or landscape.
        // An empty space of its size on the other side keeps the pill in the middle;
        // on a screen too narrow for that, the pair is centered instead.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Theme.Spacing.sm) {
                stationButton
                pill
                Color.clear.frame(width: Theme.Size.tabBar, height: Theme.Size.tabBar)
            }
            HStack(spacing: Theme.Spacing.sm) {
                stationButton
                pill
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, Theme.Spacing.xs)
        .padding(.top, 6)
        .padding(.bottom, 2)
    }

    private var pill: some View {
        HStack(spacing: 0) {
            ForEach(Self.items, id: \.id) { item in
                button(item)
            }
        }
        .padding(Theme.Spacing.xs)
        .frame(width: 250, height: Theme.Size.tabBar)
        // The system's own glass and nothing under it, as UsualSpots' tab bar has: rows
        // passing beneath show through, bent and blurred (`barGlass`).
        .barGlass(in: .capsule)
    }

    private var stationButton: some View {
        let station = model.station(nearest: location.station)
        return Button {
            // Choosing a station is about the trains, so the list it changes comes forward
            // first and the menu opens over it.
            if StationChoice.bringsTrainsForward(tab: model.tab, isShowing: showsStations) { model.select(.trains) }
            showsStations.toggle()
        } label: {
            Text(station.badge)
                .font(.system(size: StationChoice.badgeFontSize(station.badge), weight: .bold, design: .rounded))
                .foregroundStyle(showsStations ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                .frame(width: Theme.Size.tabBar, height: Theme.Size.tabBar)
                .background(showsStations ? AnyShapeStyle(.tint.opacity(0.15)) : AnyShapeStyle(.clear), in: .circle)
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
            if isSelected { ListAimLog.note("tab \(item.title) tapped again: back to now on Trains") }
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
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1)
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
            .background(isSelected ? AnyShapeStyle(.tint.opacity(0.15)) : AnyShapeStyle(.clear), in: .capsule)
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
