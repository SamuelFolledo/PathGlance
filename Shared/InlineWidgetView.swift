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
                            ForEach(Array(face.candidates.indices), id: \.self) { index in
                                line(face, index)
                                    // Says which candidate fits; nothing is drawn for it.
                                    .preference(key: FittedChoiceKey.self, value: index)
                            }
                        }
                    } parts: { index in
                        parts(face, min(index, face.candidates.count - 1))
                    }
                } else {
                    // The widget: the lines handed iOS, fullest first.
                    ViewThatFits(in: .horizontal) {
                        ForEach(Array(face.candidates.indices), id: \.self) { index in
                            line(face, index)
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

    /// Candidate `index` as one text: its leading sign, if any, as a label's icon, and
    /// the second line's own sign, if any, inside the text just before that line's name.
    @ViewBuilder
    private func line(_ face: InlineFace, _ index: Int) -> some View {
        let text = text(face, index)
        if let symbol = face.leadSymbol(at: index) {
            Label { text } icon: { Image(systemName: symbol) }
                .lineLimit(1)
        } else {
            text
                .lineLimit(1)
        }
    }

    /// The words of candidate `index`, with the middle sign where it belongs.
    private func text(_ face: InlineFace, _ index: Int) -> Text {
        let candidate = face.candidates[index]
        let styled = decorate?(candidate) ?? AttributedString(candidate)
        guard let middle = face.middleSymbol(at: index), let split = face.split(at: index),
              split.before.count <= styled.characters.count else { return Text(styled) }
        let cut = styled.index(styled.startIndex, offsetByCharacters: split.before.count)
        let before = AttributedString(
            styled[styled.startIndex..<cut]
        ), after = AttributedString(styled[cut...])
        return Text("\(Text(before))\(Image(systemName: middle)) \(Text(after))")
    }

    /// The same line as `line(_:_:)`, drawn as its parts side by side, each a view of
    /// its own that keeps its identity from one look to the next. Only the app's preview
    /// draws it.
    private func parts(_ face: InlineFace, _ index: Int) -> some View {
        let text = face.candidates[index]
        let colors = decorate.map { LineParts.colors(of: $0(text)) } ?? []
        let middle = face.middleSymbol(at: index)
        let before = face.split(at: index)?.before.count
        return PartsRowLayout {
            // The line as the widget draws it, unseen: it sets the room and the baseline.
            line(face, index)
                .hidden()
            if let symbol = face.leadSymbol(at: index) {
                // A label with nothing to say: the sign and the gap a label leaves after it.
                Label { Text(verbatim: "") } icon: { Image(systemName: symbol) }
                    .transition(.opacity)
            }
            ForEach(LineParts.parts(text)) { part in
                // The second line's sign goes in front of its first part, with the space
                // the one text has before it (the part after brings its own).
                if let middle, let before, part.offset == before {
                    Text(" \(Image(systemName: middle))")
                        .fixedSize()
                        .transition(.opacity)
                }
                Text(verbatim: part.text)
                    .foregroundStyle(
                        (part.offset < colors.count ? colors[part.offset] : nil).map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary)
                    )
                    .fixedSize()
                    .transition(.opacity)
            }
        }
        .lineLimit(1)
    }
}
