import SwiftUI

/// One of the app's sections as the loading screen shows it: a name under a symbol.
struct LoadingTab: Hashable {
    let title: String
    let symbol: String
}

/// The screen an app shows while it waits for its first data: its name about a fifth of
/// the way down with an optional `byline` under its trailing end, a bold one-line `headline` with a `detail` under it halfway between the
/// name and the bottom, and at the bottom the app's sections and a train driving across
/// the whole width (`TrainLoader`). Everything it says and its colours are passed in;
/// nothing here knows which app it is.
struct LoadingScreen: View {
    let title: String
    /// A short line under the name, flush with its trailing end ("Developed by …").
    var byline: String? = nil
    let headline: String
    let detail: String
    var tabs: [LoadingTab] = []
    let background: Color
    var foreground: Color = .white
    /// When loading ended; `nil` while it goes on. The train then leaves the screen.
    var finishedAt: Date?
    /// Called once the train has left after loading ended: the time to take the screen away.
    var onDone: () -> Void = {}

    // The words, 75% larger than their text styles (`LoadingLayout`), following the
    // phone's text size from there.
    @ScaledMetric(relativeTo: .largeTitle) private var titleSize = LoadingLayout.titleSize
    @ScaledMetric(relativeTo: .caption) private var bylineSize = LoadingLayout.bylineSize
    @ScaledMetric(relativeTo: .headline) private var headlineSize = LoadingLayout.headlineSize
    @ScaledMetric(relativeTo: .subheadline) private var detailSize = LoadingLayout.detailSize

    var body: some View {
        GeometryReader { proxy in
            let full = proxy.size.height + proxy.safeAreaInsets.top + proxy.safeAreaInsets.bottom
            VStack(spacing: 0) {
                VStack(alignment: .trailing, spacing: 0) {
                    Text(title)
                        .font(.system(size: titleSize, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    if let byline {
                        Text(byline)
                            .font(.system(size: bylineSize, weight: .medium))
                            .opacity(0.88)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                }
                .padding(.horizontal, Theme.Spacing.lg)
                .padding(.top, max(0, LoadingLayout.titleTop(height: full, topInset: proxy.safeAreaInsets.top) - proxy.safeAreaInsets.top))
                Spacer(minLength: Theme.Spacing.xl)
                VStack(spacing: Theme.Spacing.xs) {
                    Text(headline)
                        .font(.system(size: headlineSize, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text(detail)
                        .font(.system(size: detailSize))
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
                                    .font(.system(size: LoadingLayout.tabSymbolSize))
                                    .frame(height: LoadingLayout.tabSymbolHeight)
                                Text(tab.title)
                                    .font(.system(size: LoadingLayout.tabTitleSize, weight: .semibold))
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
    LoadingScreen(title: "App name", byline: "Developed by Someone", headline: "Waiting to hear from the server.",
                  detail: "A second line that may wrap onto as many lines as it needs.",
                  tabs: [LoadingTab(title: "One", symbol: "tram.fill"), LoadingTab(title: "Two", symbol: "exclamationmark.triangle.fill")],
                  background: .blue)
}
