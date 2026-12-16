import Foundation
import Testing
@testable import PathGlance

@Suite struct AppInfoTests {
    @Test func versionTextShowsTheBuildInBrackets() {
        #expect(AppInfo.versionText(version: "1.2", build: "34") == "1.2 (34)")
        #expect(AppInfo.versionText == "\(AppInfo.version) (\(AppInfo.build))")
    }

    @Test func emailGoesToTheDeveloperWithTheVersionAttached() throws {
        let url = try #require(
            AppInfo.email(
                subject: "Hello & more",
                body: "What happened:",
                details: ["Station: Hoboken"]
            )
        )
        let parts = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
        #expect(parts.scheme == "mailto")
        #expect(parts.path == AppInfo.developerEmail)
        let items = Dictionary(
            uniqueKeysWithValues: (parts.queryItems ?? []).map { ($0.name, $0.value ?? "") }
        )
        #expect(items["subject"] == "Hello & more")
        let body = try #require(items["body"])
        #expect(body.hasPrefix("What happened:"))
        #expect(body.contains("Station: Hoboken"))
        #expect(body.contains("App: \(AppInfo.name) \(AppInfo.versionText)"))
        #expect(body.contains("iOS: "))
    }

    @Test func linksPointAtTheSiteAndEveryDonationIsSecure() {
        #expect(
            AppInfo.privacyPolicy.absoluteString == AppInfo.website.absoluteString + "privacy.html"
        )
        #expect(AppInfo.support.absoluteString == AppInfo.website.absoluteString + "support.html")
        #expect(AppInfo.donations.count == 4)
        #expect(AppInfo.donations.allSatisfy { $0.url.scheme == "https" })
        #expect(Set(AppInfo.donations.map(\.id)).count == AppInfo.donations.count)
    }

    @MainActor @Test func theStoreIsAskedOnceAndOnlyByAReleaseCopyOnAPhone() async {
        var asked = 0
        let ask: () async -> AppInfo.StoreEnvironment? = { asked += 1; return .sandbox }

        let debug = AppOrigin()
        let before = debug.distribution
        await debug.load(isDebug: true, isSimulator: false, ask: ask)
        await debug.load(isDebug: false, isSimulator: true, ask: ask)
        #expect(
            asked == 0 && debug.distribution == before,
            "A debug build or a simulator is development whatever the store says"
        )

        let release = AppOrigin()
        await release.load(isDebug: false, isSimulator: false, ask: ask)
        #expect(asked == 1 && release.distribution == .testFlight, "The sandbox is TestFlight")
        await release.load(isDebug: false, isSimulator: false) { asked += 1; return .production }
        #expect(asked == 1 && release.distribution == .testFlight, "Asked once and kept")

        let unknown = AppOrigin()
        await unknown.load(isDebug: false, isSimulator: false) { nil }
        #expect(
            unknown.distribution == .appStore,
            "No answer counts as the App Store's: the one that offers least"
        )
    }
}
