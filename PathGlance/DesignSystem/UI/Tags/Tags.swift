import SwiftUI

/// A small rounded label: why something is shown, which line, whether it is still open.
struct Tag: View {
    let text: String
    var color: Color = .secondary
    /// Tinted background and text in `color`; otherwise a quiet grey chip.
    var isStrong = false
    var symbol: String?
    /// A colored dot before the text, such as a line's color.
    var dot: Color?

    var body: some View {
        HStack(spacing: 5) {
            if let dot {
                Circle().fill(dot).frame(width: 8, height: 8)
            }
            if let symbol {
                Image(systemName: symbol)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(color)
            }
            Text(text)
                .font(.caption.weight(.semibold))
                .foregroundStyle(isStrong ? AnyShapeStyle(color) : AnyShapeStyle(.primary))
        }
        .lineLimit(1)
        .padding(.horizontal, Theme.Spacing.tagSide)
        .padding(.vertical, Theme.Spacing.xs)
        .background(
            isStrong ? AnyShapeStyle(color.opacity(0.16)) : AnyShapeStyle(
                Color(.tertiarySystemFill)
            ),
            in: .capsule
        )
        .accessibilityElement(children: .combine)
    }
}

/// Lays tags out in rows, starting a new row when the next one does not fit.
struct TagFlow: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = TagFlowMath.rows(
            sizes: sizes(subviews),
            width: proposal.width ?? .infinity,
            spacing: spacing
        )
        return TagFlowMath.size(rows: rows, proposedWidth: proposal.width, spacing: spacing)
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        let sizes = sizes(subviews)
        let rows = TagFlowMath.rows(sizes: sizes, width: bounds.width, spacing: spacing)
        for place in TagFlowMath.origins(
            rows: rows,
            sizes: sizes,
            in: bounds,
            spacing: spacing
        ) {
            subviews[place.index].place(
                at: place.origin,
                proposal: ProposedViewSize(sizes[place.index])
            )
        }
    }

    private func sizes(_ subviews: Subviews) -> [CGSize] {
        subviews.map { $0.sizeThatFits(.unspecified) }
    }
}
