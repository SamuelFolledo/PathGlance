import SwiftUI
import CoreLocation

// TODO: iOS-65 StationMenu and StationChoice sit in DesignSystem/ but name Station, AppModel and LocationService: under FolledoUI's boundary rule they are app code. Before iOS-69 they move to Features/ (or the menu becomes a generic "pick one of these, star some" popover that takes its rows as parameters).
/// The popover for choosing the "from" station, the same wherever it opens: the Trains
/// title, the station button beside the tab bar, and Settings. With location access it
/// offers the nearest station; without, the choice made here is remembered. The star on
/// each station makes it a favorite stop without closing the menu.
struct StationMenu: View {
    @Binding var isShowing: Bool

    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var location: LocationService
    @Environment(\.openURL) private var openURL

    private var hasLocation: Bool {
        StationChoice.hasLocation(location.authorization)
    }

    private var followsNearest: Bool {
        StationChoice.followsNearest(
            manual: model.shownManualStation,
            visiting: model.visitingStation
        )
    }

    private var current: Station {
        model.station(nearest: location.station)
    }

    /// With location on, a pick shows at once and waits for Save in the Trains tab's
    /// footer, which is where the widgets change. Without, it is stored at once, so the
    /// first time it is explained.
    private func choose(_ station: Station?) {
        isShowing = false
        if hasLocation {
            // Not inside an animation: the footer slides by itself, and the lists of
            // another station are simply there (they slid in over the old ones until
            // 2026-12-11).
            model.chooseStation(station, hasLocation: true)
        } else {
            model.ask(StationChoice.guide(station) { model.chooseStation(station) })
        }
    }

    var body: some View {
        PopoverMenu {
            // Following your location and picking a station are two different things,
            // so each has its own section.
            switch StationChoice.nearest(location.authorization) {
            case .follow:
                PopoverSectionTitle(title: "Nearest to you")
                PopoverRadioRow(
                    title: location.station?.name ?? "Nearest station",
                    detail: "Follows you",
                    isOn: followsNearest
                ) {
                    choose(nil)
                }
                .accessibilityIdentifier("station-nearest")
                Divider().padding(.vertical, Theme.Spacing.xs)
            case .ask:
                PopoverSectionTitle(title: "Nearest to you")
                PopoverActionRow(title: "Use my location", symbol: "location") {
                    isShowing = false
                    location.requestPermission()
                }
                Divider().padding(.vertical, Theme.Spacing.xs)
            case .openSettings:
                // iOS asks once. After a no, the only way back is the Settings app.
                PopoverSectionTitle(title: "Nearest to you")
                PopoverActionRow(title: "Turn on location in Settings", symbol: "arrow.up.right") {
                    isShowing = false
                    if let settings = URL(
                        string: UIApplication.openSettingsURLString
                    ) { openURL(settings) }
                }
                .accessibilityIdentifier("station-openSettings")
                Divider().padding(.vertical, Theme.Spacing.xs)
            case .none:
                EmptyView()
            }
            PopoverSectionTitle(title: StationChoice.listTitle(location.authorization))
            ForEach(Station.allCases) { station in
                // The station in use is marked, whether it was picked or is the nearest.
                // The star makes it a favorite stop, with its own column of arrival times.
                // It is its own button: the menu stays open and the station is not changed.
                let isFavorite = model.favoriteStops.contains(station)
                let star = StationChoice.star(station, isFavorite: isFavorite)
                PopoverRadioRow(
                    title: station.name,
                    isOn: station == current,
                    accessory: PopoverAccessory(
                        symbol: star.symbol,
                        isOn: isFavorite,
                        label: star.label,
                        identifier: "star-\(station.rawValue)"
                    ) {
        model.toggleFavorite(station)
    },
                    identifier: "station-\(station.rawValue)"
                ) {
                    choose(station)
                }
            }
            if !model.favoriteStops.isEmpty {
                Divider().padding(.vertical, Theme.Spacing.xs)
                PopoverActionRow(
                    title: "Clear favorite stops",
                    symbol: "star.slash",
                    isDestructive: true
                ) {
                    isShowing = false
                    model.clearFavorites()
                }
                .accessibilityIdentifier("menuClearFavorites")
            }
        }
    }
}
