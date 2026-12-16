import CoreLocation
import Foundation

/// What the Settings sheet says and asks, away from its view: the line under each row,
/// the guides it opens, and the next step in asking for location.
enum SettingsText {
    // MARK: Header

    /// The card's title: "Header" (the owner, 2026-12-13), the choice of effect and, under
    /// it, Custom's softness. "Header blur" until then.
    static let headerCardTitle = "Header"

    /// The two effects in the "Header" card, Apple's first.
    static let headerEffects: [HeaderEffect] = [.system, .custom]

    /// A header effect's name in the card.
    static func headerEffectName(_ effect: HeaderEffect) -> String {
        effect == .system ? "Apple's" : "Custom"
    }

    /// The line under its name. Under "Apple's" it says the slider below is not used.
    static func headerEffectDetail(_ effect: HeaderEffect) -> String {
        effect == .system ? "Apple's soft edge. The slider is for Custom." : "The app's own fade, set by the slider."
    }

    /// What a press and hold on it explains.
    static func headerEffectTips(_ effect: HeaderEffect) -> String {
        effect == .system
            ? "The top of each tab and sheet softens what scrolls under it the way Apple's own apps do. It has no strength to set."
            : "The top of each tab and sheet softens what scrolls under it with the app's own fade, which the slider makes sharper or softer."
    }

    /// The card's value beside its title: the softness with Custom ("75% of Apple's"),
    /// the effect's name with Apple's.
    static func headerCardValue(effect: HeaderEffect, softness: Double) -> String {
        effect.takesBlur ? HeaderBlur.text(softness) : headerEffectName(effect)
    }

    /// The slider's name, and what a press and hold on it explains.
    static let headerSliderTitle = "Header blur"
    static let headerSliderTips = [
        "How strongly the top of each tab and sheet blurs what scrolls under it, with Custom chosen. The headers change when you let go of the slider.",
        "The middle stop is Apple's soft edge: as blurred and as dimmed as Apple's at every height, lightly at the bottom of the header and most at the top. Each stop is 5% of Apple's more or less, at every height. Sharper lets more show through; softer hides it more. Reset to default brings it back to \(HeaderBlur.text(HeaderBlur.standard)).",
    ]
    /// The line under the slider that marks Apple's look.
    static let headerSliderMark = "Middle stop: Apple's look"

    /// Where the station comes from, and what the phone last found nearest. `shown` is
    /// the station the app is showing.
    static func stationDetail(
        nearest: String?,
        isFarFromPath: Bool,
        isManual: Bool,
        shown: String
    ) -> String {
        // Too far from PATH for "nearest" to mean anything.
        if isFarFromPath {
            return isManual ? "Chosen by you. You are far from PATH." : "You are far from PATH. Showing \(shown)."
        }
        if !isManual {
            return nearest.map { "Follows your location. Nearest now: \($0)" } ?? "The default station. Allow location to follow the nearest."
        }
        return nearest.map { "Chosen by you. Nearest: \($0)" } ?? "Chosen by you."
    }

    /// The debug row for a lock screen widget's room: the shape, and under it what the
    /// widget last measured, the screen width that measurement is tagged with, and
    /// whether it was believed or the room measured for the screen size is used. `nil` for a shape with no
    /// slot of its own (Inline).
    /// The debug card's rows as one text to copy and send: the screen, then each row.
    static func roomCopy(
        screenWidth: CGFloat,
        screenHeight: CGFloat,
        rows: [(title: String, detail: String)]
    ) -> String {
        (["PathGlance widget room, \(Int(screenWidth)) × \(Int(screenHeight)) pt screen"] + rows.map { "\($0.title): \($0.detail)" })
            .joined(separator: "\n")
    }

    static func roomRow(
        _ shape: WidgetShape,
        report: LockScreenRoom.Report?
    ) -> (title: String, detail: String)? {
        guard let report else { return nil }
        func size(_ size: CGSize) -> String { "\(Int(size.width)) × \(Int(size.height))" }
        let slot = "slot \(size(report.slot))"
        let detail: String
        switch (report.source, report.measured) {
        case (.measured, let measured?):
            detail = "Measured \(Int(measured.width)) × \(Int(measured.height)) on a \(Int(measured.screenWidth))-point screen. Believed: the previews use it (\(slot))."
        case (.notBelieved, let measured?):
            detail = "Measured \(Int(measured.width)) × \(Int(measured.height)) on a \(Int(measured.screenWidth))-point screen. Not believed for this screen's \(slot): the previews use the room measured for this screen size, \(size(report.used))."
        default:
            detail = "Nothing measured yet: the widget has not been drawn on this phone. The previews use the room measured for this screen size, \(size(report.used)) (\(slot))."
        }
        return ("\(shape.name) room", detail)
    }

    /// The row that asks for location can still do something.
    static func canAskForLocation(_ status: CLAuthorizationStatus) -> Bool {
        switch status {
        case .authorizedAlways, .restricted: return false
        default: return true
        }
    }

    static func locationDetail(_ status: CLAuthorizationStatus) -> String {
        switch status {
        case .notDetermined: return "Not asked yet. Tap to allow."
        case .restricted: return "Restricted on this phone."
        case .denied: return "Off. Tap to turn it on in Settings."
        case .authorizedWhenInUse: return "While using the app. Tap to allow Always, so the widgets follow you."
        case .authorizedAlways: return "Always allowed."
        @unknown default: return "Unknown."
        }
    }

    /// Location access in a word or two, for a problem report.
    static func accessName(_ status: CLAuthorizationStatus) -> String {
        switch status {
        case .notDetermined: return "Not asked"
        case .restricted: return "Restricted"
        case .denied: return "Denied"
        case .authorizedWhenInUse: return "While using"
        case .authorizedAlways: return "Always"
        @unknown default: return "Unknown"
        }
    }

    /// What a tap on the location row does.
    enum LocationStep: Equatable {
        /// iOS asks.
        case request
        /// iOS asks for Always, and the app remembers that it has.
        case requestAlways
        /// iOS will not ask again: the Settings app is the only way.
        case openSettings
        case nothing
    }

    /// Asks for the next step up. iOS shows each question once, so after that the only
    /// way is the Settings app.
    static func locationStep(
        _ status: CLAuthorizationStatus,
        askedForAlways: Bool
    ) -> LocationStep {
        switch status {
        case .notDetermined: return .request
        case .authorizedWhenInUse: return askedForAlways ? .openSettings : .requestAlways
        case .denied: return .openSettings
        default: return .nothing
        }
    }

    /// The kinds muted, in the app's own order.
    static func mutedDetail(_ muted: Set<IssueKind>) -> String {
        let kinds = IssueKind.allCases.filter(muted.contains)
        return kinds.isEmpty ? "None. Every kind counts." : kinds.map(\.pluralTitle).joined(
            separator: ", "
        )
    }

    /// The lines shown, in order: "WTC, 33rd, HOB".
    static func linesDetail(order: [Station], hidden: Set<Station>) -> String {
        let shown = order.filter { !hidden.contains($0) }
        return shown.isEmpty ? "None" : shown.map(\.shortName).joined(separator: ", ")
    }

    /// What a problem report says about the phone it comes from.
    static func reportDetails(
        station: String,
        isNearest: Bool,
        status: CLAuthorizationStatus,
        feedVersion: String?
    ) -> [String] {
        [
            "Station: \(station)\(isNearest ? " (nearest)" : "")",
            "Location access: \(accessName(status))",
            "Schedule: \(feedVersion ?? "none")",
        ]
    }

    /// The question "Restore defaults" asks, with a box for each thing worth keeping.
    /// Every box starts unticked each time.
    static func restoreGuide(_ restore: @escaping (Set<SharedStore.Kept>) -> Void) -> Guide {
        Guide(
            id: "restore-defaults",
            title: "Restore defaults?",
            points: [
                "Every setting goes back to how a fresh install has it: station, all three widgets' looks, favorite stops, the lines you prefer and their order, muted issues and text size.",
                "Tick a box to keep that part as it is now.",
                "Explanations you ticked \"Don't show this again\" on will show again.",
                "The schedule, the issue history and what the app has learned about holidays are always kept.",
            ],
            confirm: "Restore",
            isDestructive: true,
            canBeSilenced: false,
            options: [
                Guide.Option(
                    id: SharedStore.Kept.favoriteStops.rawValue,
                    title: "Keep favorite stops, line order and hidden lines"
                ),
                Guide.Option(id: SharedStore.Kept.mutedIssues.rawValue, title: "Keep muted issues"),
                Guide.Option(
                    id: SharedStore.Kept.presets.rawValue,
                    title: "Keep lock screen presets"
                ),
            ]
        ) {
            restore(Set($0.compactMap(SharedStore.Kept.init(rawValue:))))
        } action: {}
    }

    /// Hiding a line changes the widgets and the tabs, so it is explained first.
    static func hideLineGuide(_ station: Station, hide: @escaping () -> Void) -> Guide {
        Guide(
            id: "hide-line",
            title: "Hide trains to \(station.name)?",
            points: [
                "They leave the lock screen widgets and the tabs on Trains.",
                "A station left with one line gives it the whole rectangle widget, with more times.",
                "A station whose only line this is still shows it.",
            ],
            confirm: "Hide",
            action: hide
        )
    }

    /// What holding a kind's row under "Muted issues" explains.
    static func muteTips(_ kind: IssueKind) -> (title: String, tips: [String]) {
        ("Mute \(kind.pluralTitle.lowercased())", [
            "Checked: these stay in the Issues tab but leave its badge, the banners on Trains and the lock screen widgets.",
            kind == .delay ? "Muting delays also hides the warning signs for late trains." : "Elevator notices start out muted.",
        ])
    }
}
