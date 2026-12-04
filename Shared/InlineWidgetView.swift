import SwiftUI

/// The whole one-line lock screen widget. The widget and the app's preview both draw this.
struct InlineWidgetView: View {
    let face: InlineFace?
    /// Lets the app's preview color the words a change added or is about to take away.
    var decorate: ((String) -> AttributedString)?
    /// What to say when there is nothing to show.
    var emptyText = InlineFace.noTrains

    /// Only the app's preview: draws the line as separate parts, so a word that comes or
    /// goes makes the others slide (`SlidingFit`). `nil` in the widget.
    var slides: Animation?

    var body: some View {
        if let face {
            Group {
                if let slides {
                    SlidingFit(animation: slides, alignment: .center) {
                        ViewThatFits(in: .horizontal) {
                            ForEach(Array(face.candidates.enumerated()), id: \.element) { index, text in
                                line(text, symbol: face.symbol)
                                    // Says which candidate fits; nothing is drawn for it.
                                    .preference(key: FittedChoiceKey.self, value: index)
                            }
                        }
                    } parts: { index in
                        parts(face.candidates[min(index, face.candidates.count - 1)], symbol: face.symbol)
                    }
                } else {
                    // The widget: exactly what it has always handed iOS.
                    ViewThatFits(in: .horizontal) {
                        ForEach(face.candidates, id: \.self) { text in
                            line(text, symbol: face.symbol)
                        }
                    }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(face.spokenText)
        } else {
            Text(emptyText)
        }
    }

    @ViewBuilder
    private func line(_ text: String, symbol: String?) -> some View {
        let styled = decorate?(text) ?? AttributedString(text)
        if let symbol {
            Label { Text(styled) } icon: { Image(systemName: symbol) }
                .lineLimit(1)
        } else {
            Text(styled)
                .lineLimit(1)
        }
    }

    /// The same line as `line(_:symbol:)`, drawn as its parts side by side, each a view
    /// of its own that keeps its identity from one look to the next. Only the app's
    /// preview draws it.
    private func parts(_ text: String, symbol: String?) -> some View {
        let colors = decorate.map { LineParts.colors(of: $0(text)) } ?? []
        return PartsRowLayout {
            // The line as the widget draws it, unseen: it sets the room and the baseline.
            line(text, symbol: symbol)
                .hidden()
            if let symbol {
                // A label with nothing to say: the sign and the gap a label leaves after it.
                Label { Text(verbatim: "") } icon: { Image(systemName: symbol) }
                    .transition(.opacity)
            }
            ForEach(LineParts.parts(text)) { part in
                Text(verbatim: part.text)
                    .foregroundStyle((part.offset < colors.count ? colors[part.offset] : nil).map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
                    .fixedSize()
                    .transition(.opacity)
            }
        }
        .lineLimit(1)
    }
}
