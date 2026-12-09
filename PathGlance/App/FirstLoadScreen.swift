import SwiftUI

/// The design system's `LoadingScreen` with PathGlance's name, words, blue and tabs.
struct FirstLoadScreen: View {
    @EnvironmentObject private var model: AppModel
    /// Called when the train has left after the wait ended.
    var onDone: () -> Void = {}

    var body: some View {
        LoadingScreen(title: AppInfo.name,
                      headline: FirstLoad.headline,
                      detail: FirstLoad.detail,
                      tabs: AppTabBar.items.map { LoadingTab(title: $0.title, symbol: $0.symbol) },
                      credit: FirstLoad.credit,
                      background: Theme.Colors.brand,
                      finishedAt: model.firstLoadEndedAt,
                      onDone: onDone)
    }
}

#Preview {
    FirstLoadScreen()
        .environmentObject(AppModel())
}
