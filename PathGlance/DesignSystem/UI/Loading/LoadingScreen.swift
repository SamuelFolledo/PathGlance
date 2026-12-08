import SwiftUI

/// One of the app's sections as the loading screen shows it: a name under a symbol.
struct LoadingTab: Hashable {
    let title: String
    let symbol: String
}

/// The screen an app shows while it waits for its first data: its name about a fifth of
/// the way down, a bold one-line `headline` with a `detail` under it halfway between the
/// name and the bottom, and at the bottom the app's sections and a train driving across
/// the whole width (`TrainLoader`). Everything it says and its colours are passed in;
/// nothing here knows which app it is.
struct LoadingScreen: View {
    let title: String
    let headline: String
    let detail: String
    var tabs: [LoadingTab] = []
    let background: Color
    var foreground: Color = .white
    /// When loading ended; `nil` while it goes on. The train then leaves the screen.
    var finishedAt: Date?
    /// Called once the train has left after loading ended: the time to take the screen away.
    var onDone: () -> Void = {}

    var body: some View {
        GeometryReader { proxy in
            let full = proxy.size.height + proxy.safeAreaInsets.top + proxy.safeAreaInsets.bottom
            VStack(spacing: 0) {
                Text(title)
                    .font(.largeTitle.bold())
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.top, max(0, LoadingLayout.titleTop(height: full, topInset: proxy.safeAreaInsets.top) - proxy.safeAreaInsets.top))
                Spacer(minLength: Theme.Spacing.xl)
                VStack(spacing: Theme.Spacing.xs) {
                    Text(headline)
                        .font(.headline.bold())
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text(detail)
                        .font(.subheadline)
                        .opacity(0.88)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .multilineTextAlignment(.center)
                .padding(.horizontal, Theme.Spacing.xl)
                Spacer(minLength: Theme.Spacing.xl)
                if !tabs.isEmpty {
                    HStack(spacing: Theme.Spacing.xl + Theme.Spacing.sm) {
                        ForEach(tabs, id: \.self) { tab in
                            VStack(spacing: Theme.Spacing.xs) {
                                // One height for every symbol, so the names sit on one line.
                                Image(systemName: tab.symbol)
                                    .font(.system(size: 22))
                                    .frame(height: 28)
                                Text(tab.title)
                                    .font(.caption.weight(.semibold))
                            }
                            .opacity(0.9)
                        }
                    }
                    .dynamicTypeSize(.large)
                    .accessibilityHidden(true)
                    .padding(.bottom, Theme.Spacing.lg)
                }
                // The track runs from edge to edge (the owner's pick E, 2026-12-08).
                TrainLoader(color: foreground, finishedAt: finishedAt, onGone: onDone)
                    .padding(.bottom, Theme.Spacing.lg)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .foregroundStyle(foreground)
        .background(background.ignoresSafeArea())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.updatesFrequently)
        .accessibilityIdentifier("loadingScreen")
    }
}

#Preview {
    LoadingScreen(title: "App name", headline: "Waiting to hear from the server.",
                  detail: "A second line that may wrap onto as many lines as it needs.",
                  tabs: [LoadingTab(title: "One", symbol: "tram.fill"), LoadingTab(title: "Two", symbol: "exclamationmark.triangle.fill")],
                  background: .blue)
}
