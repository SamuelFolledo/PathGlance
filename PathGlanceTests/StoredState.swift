import Foundation
import Testing
@testable import PathGlance

/// Every test that changes what the app keeps between launches (its defaults, the App
/// Group's defaults and files) lives under this suite, so they run one at a time and
/// cannot trip over each other. Each puts back what it found.
@Suite(.serialized) struct StoredState {
    /// The app's own keys a test may write.
    static let standardKeys = [
        "customWidgetPreset", "customRoundPreset", "widgetPresetID", "widgetPresetEdits", "roundPresetID", "roundPresetEdits",
        "inlinePresetID", "inlinePresetEdits", "textSizeStep", "textSizeOffset", "headerBlur", "headerBlurOnAppleScale", "headerSoftness", "headerShareOfApple", "headerEffect", "showsPeriod", "foldedSections",
        "foldedNewSectionsOnce", "dismissedBanners", "bannerDismissals", "issuesAsList", "askedForAlways", "widgetLegendHidden",
        "hiddenColumns", "silencedGuides", "sampleBanners", "startTab", "skipWelcome", "locationOfferDeclined",
        "widgetPreviewLive", "sampleWidgetData", "trainsLook", "rememberedChoices", "forgetChoices", "stagedScene",
        "linesDownloadAsked",
        "demo", "fixedNow", "clockRuns", "offlineFeed", "demoStation", "demoTarget", "demoOpen", "demoShape", "demoFavorites", "forceLandscape",
    ]
    static let sharedKeys = SharedStore.preferenceKeys + ["autoStation", "autoStationDate"]

    /// Runs `body` on a fresh install's preferences, then restores the ones found.
    @MainActor static func fresh<Result>(_ body: () throws -> Result) rethrows -> Result {
        let standard = UserDefaults.standard, shared = SharedStore.defaults
        let savedStandard = standardKeys.map { standard.object(forKey: $0) }
        let savedShared = sharedKeys.map { shared.object(forKey: $0) }
        defer {
            for (key, value) in zip(
                standardKeys,
                savedStandard
            ) { standard.set(value, forKey: key) }
            for (key, value) in zip(sharedKeys, savedShared) { shared.set(value, forKey: key) }
        }
        standardKeys.forEach { standard.removeObject(forKey: $0) }
        sharedKeys.forEach { shared.removeObject(forKey: $0) }
        // No welcome note in the way: a test that wants it asks for it.
        standard.set(true, forKey: "skipWelcome")
        // No look at PATH's feeds left over from another test.
        SharedFeed.reset()
        return try body()
    }

    /// The same for a test that waits on something.
    @MainActor static func freshAsync<Result>(
        _ body: () async throws -> Result
    ) async rethrows -> Result {
        let standard = UserDefaults.standard, shared = SharedStore.defaults
        let savedStandard = standardKeys.map { standard.object(forKey: $0) }
        let savedShared = sharedKeys.map { shared.object(forKey: $0) }
        defer {
            for (key, value) in zip(
                standardKeys,
                savedStandard
            ) { standard.set(value, forKey: key) }
            for (key, value) in zip(sharedKeys, savedShared) { shared.set(value, forKey: key) }
        }
        standardKeys.forEach { standard.removeObject(forKey: $0) }
        sharedKeys.forEach { shared.removeObject(forKey: $0) }
        standard.set(true, forKey: "skipWelcome")
        SharedFeed.reset()
        return try await body()
    }
}
