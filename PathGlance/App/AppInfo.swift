import Combine
import StoreKit
import SwiftUI
import UIKit

/// The facts about the app that are not settings: its version, where its website is,
/// who to write to. One place, so a new name or address is changed once.
enum AppInfo {
    static let developer = "Samuel Folledo"
    static let developerEmail = "samuelfolledo@gmail.com"

    /// The landing site. `scripts/build_release.sh` uploads `landing/` here.
    static let website = URL(string: "https://samuelfolledo.com/apps/pathglance/")!
    static let privacyPolicy = website.appending(path: "privacy.html")
    static let support = website.appending(path: "support.html")

    static let disclaimer = "An independent app. Not affiliated with, endorsed by, or sponsored by the Port Authority of New York and New Jersey or PATH."

    static var name: String {
        info("CFBundleDisplayName") ?? info("CFBundleName") ?? "PathGlance"
    }

    /// "1.0", as on the App Store.
    static var version: String { info("CFBundleShortVersionString") ?? "?" }

    /// The build number, which rises with every upload.
    static var build: String { info("CFBundleVersion") ?? "?" }

    /// "1.0 (3)".
    static var versionText: String { versionText(version: version, build: build) }

    static func versionText(version: String, build: String) -> String {
        "\(version) (\(build))"
    }

    /// Where this copy of the app came from.
    enum Distribution: Equatable {
        /// Built and run from Xcode, or running in a simulator.
        case development
        /// Installed through TestFlight.
        case testFlight
        /// Installed from the App Store.
        case appStore
    }

    /// What StoreKit says a copy was signed for (`AppTransaction.environment`).
    enum StoreEnvironment: Equatable {
        /// Run from Xcode with StoreKit testing.
        case xcode
        /// The App Store's sandbox: a TestFlight copy.
        case sandbox
        /// The App Store itself.
        case production
    }

    /// Works out where a copy came from. TestFlight builds are signed like App Store ones
    /// and differ only in the store they were issued by: the sandbox. `store` is nil
    /// until StoreKit has answered, and when it cannot say; the copy is then taken for
    /// the App Store's, which is the one that offers least.
    static func distribution(
        isDebug: Bool,
        isSimulator: Bool,
        store: StoreEnvironment?
    ) -> Distribution {
        if isDebug || isSimulator { return .development }
        switch store {
        case .xcode: return .development
        case .sandbox: return .testFlight
        case .production, nil: return .appStore
        }
    }

    static var isDebug: Bool {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }

    static var isSimulator: Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }

    /// Where this copy came from, as far as is known now (`AppOrigin`).
    @MainActor static var distribution: Distribution { AppOrigin.shared.distribution }

    /// Whether Settings offers the tip links. They open outside the app, which the App
    /// Store only allows in some countries, so the App Store copy leaves them to the website.
    static func showsSupport(in distribution: Distribution) -> Bool { distribution != .appStore }

    struct Donation: Identifiable {
        let id: String
        let title: String
        let symbol: String
        let color: Color
        let url: URL
    }

    static let donations = [
        Donation(
            id: "coffee",
            title: "Buy Me a Coffee",
            symbol: "cup.and.saucer.fill",
            color: .yellow,
            url: URL(string: "https://buymeacoffee.com/samuelfolledo")!
        ),
        Donation(
            id: "paypal",
            title: "PayPal",
            symbol: "p.circle.fill",
            color: .blue,
            url: URL(string: "https://paypal.me/samuelfolledo")!
        ),
        Donation(
            id: "venmo",
            title: "Venmo",
            symbol: "v.circle.fill",
            color: .indigo,
            url: URL(string: "https://venmo.com/u/samuelfolledo")!
        ),
        Donation(
            id: "cashapp",
            title: "Cash App",
            symbol: "dollarsign.circle.fill",
            color: .green,
            url: URL(string: "https://cash.app/$SamuelFolledo")!
        ),
    ]

    /// An email to the developer. Every message ends with the app version, the iOS
    /// version and anything in `details`, so a report can be acted on without a reply
    /// asking which build it was.
    static func email(subject: String, body: String = "", details: [String] = []) -> URL? {
        var parts = URLComponents()
        parts.scheme = "mailto"
        parts.path = developerEmail
        let footer = (details + ["App: \(name) \(versionText)", "iOS: \(UIDevice.current.systemVersion)"])
            .joined(separator: "\n")
        parts.queryItems = [
            URLQueryItem(name: "subject", value: subject),
            URLQueryItem(name: "body", value: "\(body)\n\n\n\(footer)"),
        ]
        return parts.url
    }

    private static func info(_ key: String) -> String? {
        Bundle.main.object(forInfoDictionaryKey: key) as? String
    }
}

/// Where this copy of the app came from, asked of StoreKit once at launch and kept.
/// StoreKit answers a moment later, so until it has, a release copy counts as the App
/// Store's and the tip links stay hidden: nothing the App Store disallows can flash.
/// (Until 2026-12-03 this was read from the receipt's file name, which iOS 18 deprecated.)
@MainActor
final class AppOrigin: ObservableObject {
    static let shared = AppOrigin()

    @Published private(set) var distribution = AppInfo.distribution(
        isDebug: AppInfo.isDebug,
        isSimulator: AppInfo.isSimulator,
        store: nil
    )
    private var hasAsked = false

    /// Asks StoreKit which store this copy was issued by. A debug build or a simulator
    /// is development whatever the answer, so those do not ask.
    func load() async {
        await load(
            isDebug: AppInfo.isDebug,
            isSimulator: AppInfo.isSimulator,
            ask: AppOrigin.storeEnvironment
        )
    }

    /// The same, told what kind of build this is and how to ask the store: StoreKit has
    /// no answer in a unit test, so a test hands in its own.
    func load(isDebug: Bool, isSimulator: Bool, ask: () async -> AppInfo.StoreEnvironment?) async {
        guard !hasAsked, !isDebug, !isSimulator else { return }
        hasAsked = true
        let store = await ask()
        distribution = AppInfo.distribution(isDebug: false, isSimulator: false, store: store)
    }

    /// Only an answer StoreKit could verify counts; anything else is "not known".
    private static func storeEnvironment() async -> AppInfo.StoreEnvironment? {
        guard let result = try? await AppTransaction.shared, case .verified(let transaction) = result else { return nil }
        return AppInfo.store(transaction.environment)
    }
}

extension AppInfo {
    static func store(_ environment: AppStore.Environment) -> StoreEnvironment? {
        switch environment {
        case .xcode: return .xcode
        case .sandbox: return .sandbox
        case .production: return .production
        default: return nil
        }
    }
}
