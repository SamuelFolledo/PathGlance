import SwiftUI

/// Lays a line's parts side by side in exactly the room the line takes as one text.
///
/// The first subview is the line as the widget draws it, one text, unseen: it gives the
/// row its size and its baseline. The others are the parts. Each part measured alone
/// is a hair wider than it is inside the one text (every text is rounded up to a whole
/// pixel, and a comma no longer tucks under the digit before it), a point or two over
/// a line; that surplus is taken back from each part in proportion, so the last part
/// ends where the one text ends and none is more than a fraction of a point from where
/// the widget draws it.
struct PartsRowLayout: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        subviews.first?.sizeThatFits(.unspecified) ?? .zero
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        guard let whole = subviews.first else { return }
        whole.place(at: bounds.origin, proposal: .unspecified)
        let baseline = whole.dimensions(in: .unspecified)[.firstTextBaseline]
        let parts = subviews.dropFirst()
        let widths = parts.map { $0.sizeThatFits(.unspecified).width }
        let scale = LineParts.scale(widths: widths, room: whole.sizeThatFits(.unspecified).width)
        var x = bounds.minX
        for (part, width) in zip(parts, widths) {
            let rise = part.dimensions(in: .unspecified)[.firstTextBaseline]
            part.place(at: CGPoint(x: x, y: bounds.minY + baseline - rise), proposal: .unspecified)
            x += width * scale
        }
    }
}

/// Says which of the candidates a `ViewThatFits` chose, so the preview can draw that
/// one as parts over it.
struct FittedChoiceKey: PreferenceKey {
    static let defaultValue: Int? = nil
    static func reduce(value: inout Int?, nextValue: () -> Int?) {
        value = nextValue() ?? value
    }
}

/// Draws what `chooser` chose as separate parts laid over it, for the app's previews.
///
/// `chooser` is the widget's own drawing: a `ViewThatFits` whose candidates each say
/// which one they are (`FittedChoiceKey`). It keeps deciding what fits, exactly as on
/// the lock screen, and keeps its size, but is not seen; `parts` draws the candidate it
/// chose over it. Because the parts are the same views before and after a change, they
/// slide, where two candidates of a `ViewThatFits` can only be swapped (drawn over each
/// other half way, which is what the first attempt at this did on 2026-12-03).
///
/// The widgets never use it, and neither does a preview under Reduce Motion: they draw
/// the `ViewThatFits` alone. A chooser that reports nothing is shown as it is: text
/// shrunk because not even one train fits.
struct SlidingFit<Chooser: View, Parts: View>: View {
    /// How a change of what fits is animated.
    let animation: Animation
    var alignment: Alignment = .topLeading
    @ViewBuilder let chooser: Chooser
    @ViewBuilder let parts: (Int) -> Parts
    @State private var choice: Int?

    var body: some View {
        chooser
            .opacity(choice == nil ? 1 : 0)
            .overlay(alignment: alignment) {
                if let choice {
                    parts(choice)
                        .fixedSize()
                }
            }
            .onPreferenceChange(
                FittedChoiceKey.self
            ) { [choice = $choice] in choice.wrappedValue = $0 }
            // A change that makes another candidate fit: the trains that stay slide,
            // the ones that leave fade out.
            .animation(animation, value: choice)
    }
}
