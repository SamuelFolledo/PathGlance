import CoreLocation
import Foundation

/// What the station menu and the bar around it decide, away from their views: which
/// "Nearest to you" section the menu has, what choosing a station asks first, and what
/// the tab bar says and brings forward.
enum StationChoice {
    /// The app may read the phone's location.
    static func hasLocation(_ status: CLAuthorizationStatus) -> Bool {
        status == .authorizedAlways || status == .authorizedWhenInUse
    }

    /// The station follows the phone: none was picked, and none is being visited from
    /// a widget's line.
    static func followsNearest(manual: Station?, visiting: Station?) -> Bool {
        manual == nil && visiting == nil
    }

    /// What the menu offers under "Nearest to you".
    enum Nearest: Equatable {
        /// The nearest station, as a choice.
        case follow
        /// iOS has not been asked yet: a row that asks.
        case ask
        /// iOS asks once. After a no, the only way back is the Settings app.
        case openSettings
        /// Restricted on this phone: no section at all.
        case none
    }

    static func nearest(_ status: CLAuthorizationStatus) -> Nearest {
        if hasLocation(status) { return .follow }
        switch status {
        case .notDetermined: return .ask
        case .denied: return .openSettings
        default: return .none
        }
    }

    /// The heading over the stations: with location, picking one is "always from" it.
    static func listTitle(_ status: CLAuthorizationStatus) -> String {
        hasLocation(status) ? "Always from" : "From"
    }

    /// The guide shown before the station changes, since the widgets change with it.
    /// `station` is `nil` for "the nearest".
    static func guide(_ station: Station?, hasLocation: Bool, change: @escaping () -> Void) -> Guide {
        let name = station?.name ?? "the nearest station"
        let stays: String
        if station == nil {
            stays = "The station follows your location from now on."
        } else if hasLocation {
            stays = "It stays on this station until you choose another, or pick the one under \"Nearest to you\"."
        } else {
            stays = "It stays on this station until you choose another."
        }
        return Guide(id: "change-station", title: "Start from \(name)?",
                     points: ["The Trains tab and the lock screen widgets will show trains from \(name).", stays],
                     confirm: "Change", action: change)
    }

    /// The star beside a station: its symbol and what a tap on it does, for VoiceOver.
    static func star(_ station: Station, isFavorite: Bool) -> (symbol: String, label: String) {
        isFavorite ? ("star.fill", "Remove \(station.name) from favorite stops") : ("star", "Add \(station.name) to favorite stops")
    }

    /// "From Journal Square. Change station": the title on Trains and the button by the tabs.
    static func buttonLabel(_ station: Station) -> String {
        "From \(station.name). Change station"
    }

    /// A tap on the station button brings Trains forward first, when its menu is about
    /// to open over another tab: choosing a station is about the trains.
    static func bringsTrainsForward(tab: AppTab, isShowing: Bool) -> Bool {
        tab != .trains && !isShowing
    }

    /// The badge's text keeps to the circle: a code of three letters is set smaller.
    static func badgeFontSize(_ badge: String) -> CGFloat {
        badge.count > 2 ? 14 : 17
    }
}

/// The red count on a tab of the bar.
enum TabBadge {
    /// Only the Issues tab counts anything: the open issues that are not muted.
    static func count(tab: AppTab, issues: Int) -> Int {
        tab == .issues ? issues : 0
    }

    /// "Issues, 3 open", or just the tab's name with nothing to count.
    static func label(title: String, count: Int) -> String {
        count > 0 ? "\(title), \(count) open" : title
    }
}
