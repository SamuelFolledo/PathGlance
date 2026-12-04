import SwiftUI

extension View {
    /// Draws a preview so that a change of `key` (a look's `styleKey`) fades the old
    /// drawing into the new one. Any other change is made in place and animated there.
    /// Both run with whatever animation the change was made in (`PreviewMotion.swap`),
    /// so it is the same on every shape.
    func swapsOnChange<Look: Hashable>(of look: Look) -> some View {
        ZStack {
            self
                .id(look)
                .transition(.opacity)
        }
    }
}

/// What every mark in a widget means, all at once in one grey banner. Its X puts the
/// whole legend away for good. Pressing and holding one entry's text explains that mark
/// at more length.
struct LegendBanner: View {
    let items: [IssueBannerItem]
    /// The longer explanation of one entry, shown when its text is pressed and held.
    var tips: (IssueBannerItem) -> [String] = { _ in [] }
    let dismiss: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(items) { item in
                    // The symbol sits midway between the entry's two lines, in the text's
                    // own color: it is the mark itself, as the widget draws it.
                    HStack(alignment: .center, spacing: Theme.Spacing.md) {
                        Image(systemName: item.symbol)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.primary)
                            .frame(width: 24)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title)
                                .font(.subheadline.weight(.bold))
                            Text(item.subtitle)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        // Each mark explains itself; the banner around it explains the legend.
                        .infoPopover(item.title, tips: tips(item), effect: nil)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier(item.id)
                }
            }
            .padding(.leading, Theme.Spacing.md)
            .padding(.vertical, 10)

            Button(action: dismiss) {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .frame(width: 40, height: 40)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close the legend")
            .accessibilityIdentifier("widgetLegendDismiss")
        }
        .background(Color.gray.opacity(0.14), in: .rect(cornerRadius: Theme.Radius.banner))
        .overlay {
            RoundedRectangle(cornerRadius: Theme.Radius.banner)
                .strokeBorder(Color.gray.opacity(0.45), lineWidth: 1)
                .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("widgetLegend")
    }
}
