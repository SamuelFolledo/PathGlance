import SwiftUI

/// A short explanation shown before an action that matters: what it will do, one point
/// per line, with Cancel and a confirming button. Most can be ticked "Don't show this
/// again"; a destructive one always asks. One with no `cancel` only informs, and has
/// the single confirming button.
struct Guide: Identifiable {
    /// Also the key the "don't show again" choice is kept under.
    let id: String
    let title: String
    let points: [String]
    let confirm: String
    /// The title of the button that backs out. `nil` leaves only the confirming button.
    var cancel: String? = "Cancel"
    var isDestructive = false
    var canBeSilenced = true
    /// Shows the points as a numbered list (1., 2., ...) instead of plain paragraphs.
    var isNumbered = false
    /// Boxes to tick before confirming, all unticked each time the guide opens.
    var options: [Option] = []
    /// Runs in place of `action` when the guide has options, with the ids ticked.
    var onConfirm: ((Set<String>) -> Void)?
    /// Runs when the guide is backed out of with its cancel button.
    var onCancel: (() -> Void)?
    let action: () -> Void

    struct Option: Identifiable, Hashable {
        let id: String
        let title: String
    }

    private static let key = "silencedGuides"

    static func isSilenced(_ id: String) -> Bool {
        (UserDefaults.standard.stringArray(forKey: key) ?? []).contains(id)
    }

    static func silence(_ id: String) {
        var all = UserDefaults.standard.stringArray(forKey: key) ?? []
        if !all.contains(id) { all.append(id) }
        UserDefaults.standard.set(all, forKey: key)
    }

    static func showAllAgain() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}

extension Guide {
    static let welcomeID = "welcome"

    /// What a new user should know before trusting a time: shown when the app opens,
    /// every time, until "Don't show this again" is ticked. Also under Settings, About.
    static var welcome: Guide { welcome {} }

    /// The welcome note, with what happens once it is read.
    static func welcome(then next: @escaping () -> Void) -> Guide {
        Guide(
            id: welcomeID,
            title: "Welcome to \(AppInfo.name)",
            points: [
                "This is an independent app. It is not made, endorsed or supported by PATH or the Port Authority.",
                "The next train or two on each line are live from PATH's own feed. They have a green dot, or a yellow one when running late.",
                "Every other time is PATH's published schedule. PATH can change it, and trains can run early or late.",
                "Your location is only used to pick the nearest station, and it stays on your phone.",
                "Add a lock screen widget from the Widget tab, and press and hold almost anything for more.",
            ],
            confirm: "Got it",
            cancel: nil,
            isNumbered: true,
            action: next
        )
    }

    static let locationID = "welcome-location"
    private static let locationDeclinedKey = "locationOfferDeclined"

    /// The step after the welcome note: what location is for, then the question. "Not now"
    /// is remembered, so the app never asks by itself again; Settings still can.
    static func location(allow: @escaping () -> Void) -> Guide {
        Guide(
            id: locationID,
            title: "Start from your nearest station?",
            points: [
                "Allow location and \(AppInfo.name) starts from the PATH station nearest you.",
                "The lock screen widgets can then follow you from station to station.",
                "Your location is only used to pick the station, and it stays on your phone.",
                "Without it the app starts from Journal Square. You can pick any station yourself, and allow location later in Settings.",
            ],
            confirm: "Allow location",
            cancel: "Not now",
            canBeSilenced: false,
            onCancel: { UserDefaults.standard.set(true, forKey: locationDeclinedKey) },
            action: allow
        )
    }

    /// Whether the app asks about location by itself: only while iOS has never been
    /// asked, and the user has not already said "Not now".
    static func offersLocation(undetermined: Bool, declined: Bool = UserDefaults.standard.bool(forKey: locationDeclinedKey)) -> Bool {
        undetermined && !declined
    }

    /// Whether the welcome note opens with the app. `skip` is the "-skipWelcome YES"
    /// launch argument, for UI tests and screenshots.
    static func showsWelcomeAtLaunch(skip: Bool = UserDefaults.standard.bool(forKey: "skipWelcome")) -> Bool {
        !skip && !isSilenced(welcomeID)
    }
}

/// A button as wide as the space it is given, for the bottom of a popup: one spans the
/// popup, two side by side in an `HStack` split it evenly.
struct WideButton: View {
    let title: String
    var symbol: String?
    var role: ButtonRole?
    var isProminent = false
    var identifier = ""
    let action: () -> Void

    var body: some View {
        if isProminent {
            // A destructive confirm is red, not the app's blue: it says what it will do.
            button.buttonStyle(.glassProminent).tint(role == .destructive ? .red : nil)
        } else {
            button.buttonStyle(.glass)
        }
    }

    private var button: some View {
        Button(role: role, action: action) {
            Group {
                if let symbol { Label(title, systemImage: symbol) } else { Text(title) }
            }
            .fontWeight(.semibold)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(maxWidth: .infinity, minHeight: 30)
        }
        .accessibilityIdentifier(identifier)
    }
}

/// The body of the popup a `Guide` is shown in.
struct GuideView: View {
    let guide: Guide
    let close: () -> Void

    @State private var dontShowAgain = false
    @State private var chosen: Set<String> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(guide.points.enumerated()), id: \.offset) { index, point in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    if guide.isNumbered {
                        Text("\(index + 1).")
                            .fontWeight(.semibold)
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                    }
                    Text(point)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .font(.callout)
                .accessibilityElement(children: .combine)
                .accessibilityLabel(guide.isNumbered ? "\(index + 1). \(point)" : point)
            }
            ForEach(guide.options) { option in
                CheckRow(isOn: chosen.contains(option.id), shape: .square) {
                    if chosen.contains(option.id) { chosen.remove(option.id) } else { chosen.insert(option.id) }
                } label: {
                    Text(option.title)
                }
                .accessibilityIdentifier("guideOption-\(option.id)")
            }
            if guide.canBeSilenced {
                CheckRow(isOn: dontShowAgain, shape: .square) {
                    dontShowAgain.toggle()
                } label: {
                    Text("Don't show this again")
                }
                .accessibilityIdentifier("guideDontShowAgain")
            }
            HStack(spacing: 12) {
                if let cancel = guide.cancel {
                    WideButton(title: cancel, identifier: "guideCancel") {
                        close()
                        guide.onCancel?()
                    }
                }
                WideButton(title: guide.confirm, role: guide.isDestructive ? .destructive : nil, isProminent: true, identifier: "guideConfirm") {
                    if dontShowAgain { Guide.silence(guide.id) }
                    close()
                    if let onConfirm = guide.onConfirm { onConfirm(chosen) } else { guide.action() }
                }
            }
            .padding(.top, 4)
        }
    }
}
