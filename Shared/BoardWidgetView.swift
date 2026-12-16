import SwiftUI
import WidgetKit
import AppIntents

/// The whole lock screen widget: the header row, then the train lines. The widget and the
/// app's preview both draw this, so the preview is the widget.
///
/// The lines are one block of text, every line the same size. It shows as many times per
/// line as fit, trying the most first, and each number of trains a little smaller
/// (`BoardFit`) before one is dropped (the owner, 2026-12-10: until then the text was
/// never shrunk). `tapArea` lays a tap target over each line; `decorate` lets the preview color
/// the words an option just changed.
struct BoardWidgetView<Header: View, TapArea: View>: View {
    let board: Board
    /// When live times were last read. `nil` says the times are the schedule's.
    let fetchedAt: Date?
    let fontStyle: WidgetFontStyle
    let style: WidgetStyle
    var decorate: ((_ line: Int, _ perLine: Int, _ text: String) -> AttributedString)?
    /// Colors the header row while the preview shows it arriving or leaving.
    var headerTint: Color?
    /// Only the app's preview: draws each line as separate parts, so a word that comes
    /// or goes makes the others slide (`SlidingFit`), animated this way when another
    /// number of trains fits. `nil` in the widget, which draws each block as one text.
    var slides: Animation?
    /// Wraps the header row: a refresh button in the widget, nothing in the preview.
    @ViewBuilder var header: (AnyView) -> Header
    @ViewBuilder var tapArea: (BoardLine) -> TapArea

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if style.showsHeader {
                header(AnyView(headerRow))
                    .font(fontStyle.headerFont(style.density))
                    .foregroundStyle(headerTint.map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
                    // Where the view is animated (the app's preview), the row slides in
                    // from the top and the lines under it move down to make room.
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            if board.rows.isEmpty {
                Text("No upcoming trains")
            } else {
                lines
            }
        }
        .font(fontStyle.timesFont(style))
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// "From J Sq" at the left, "9:16 AM ⟳" at the right: two texts with the row's spare
    /// room between them. The station's warning sign, when it has one, leads the row.
    private var headerRow: some View {
        HStack(spacing: 4) {
            if let sign = board.stationSign.symbolName {
                Image(systemName: sign)
            }
            Text(
                "\(Text("From "))\(Text(board.station.shortName).font(fontStyle.headerNameFont(style)))"
            )
            Spacer(minLength: 4)
            Text(
                "\(BoardHeader.updated(fetchedAt)) \(Image(systemName: BoardHeader.refreshSymbol))"
            )
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        // The gap between the two texts refreshes too: the whole row is the button.
        .contentShape(.rect)
    }

    private var lines: some View {
        let fits = BoardFit.tries(counts: board.counts(cap: style.maxTimes))
        return Group {
            if let slides {
                SlidingFit(animation: slides) {
                    ViewThatFits(in: .horizontal) {
                        ForEach(fits, id: \.self) { fit in
                            block(fit.count, scale: fit.scale)
                                .fixedSize(horizontal: true, vertical: false)
                                // Says which try fits; nothing is drawn for it.
                                .preference(key: FittedChoiceKey.self, value: fit.key)
                        }
                        block(1)
                            .minimumScaleFactor(0.5)
                    }
                } parts: { key in
                    let fit = BoardFit(key: key)
                    partsBlock(fit.count, scale: fit.scale)
                }
            } else {
                // The widget: the most trains that fit, a little smaller before one is dropped.
                ViewThatFits(in: .horizontal) {
                    ForEach(fits, id: \.self) { fit in
                        block(fit.count, scale: fit.scale)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    // Even one time does not fit (a long label at the larger size): let it shrink.
                    block(1)
                        .minimumScaleFactor(0.5)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityHidden(true)
        .overlay {
            VStack(spacing: 0) {
                ForEach(board.lines, id: \.self) { line in
                    tapArea(line)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .accessibilityLabel(line.spokenText)
                }
            }
        }
    }

    /// What stands between two lines of the block: without the "From" row, two lines
    /// have room to stand apart.
    private func lineSpacing(_ count: Int) -> CGFloat {
        !style.showsHeader && count <= 2 ? (style.density == .large ? 6 : 4) : 0
    }

    /// One row of `partsBlock`.
    private struct PartsRow: Identifiable {
        let id: String
        let index: Int
        let line: BoardLine
        let sign: DelayLevel
    }

    /// The same lines as `block(count)`, each drawn as its parts side by side: the same
    /// words in the same fonts at the same places, but every part a view of its own
    /// that keeps its identity from one look to the next. Only the app's preview draws it.
    private func partsBlock(_ count: Int, scale: CGFloat = 1) -> some View {
        let lines = board.lines(perLine: count)
        let nameFont = fontStyle.nameFont(
            style,
            scale: scale
        ), timesFont = fontStyle.timesFont(style, scale: scale)
        let signs = board.signs(for: lines, showsStation: style.showsHeader)
        let ids = LineParts.rowIDs(
            lines.map { (name: $0.target.map { "\($0.rawValue)" } ?? $0.label, continues: $0.label.isEmpty) }
        )
        let rows = lines.indices.map { PartsRow(
            id: ids[$0],
            index: $0,
            line: lines[$0],
            sign: signs[$0]
        ) }
        return VStack(alignment: .leading, spacing: lineSpacing(lines.count)) {
            ForEach(rows) { row in
                let colors = decorate.map { LineParts.colors(
                    of: $0(row.index, count, row.line.text)
                ) } ?? []
                PartsRowLayout {
                    // The row as the widget draws it, unseen: it sets the room and the baseline.
                    rowText(
                        row.line,
                        index: row.index,
                        count: count,
                        sign: row.sign,
                        scale: scale
                    )
                    .font(timesFont)
                    .hidden()
                    if let symbol = row.sign.symbolName {
                        Text("\(Image(systemName: symbol)) ")
                            .font(timesFont)
                            .transition(.opacity)
                    }
                    ForEach(
                        LineParts.parts(row.line.text, nameLength: row.line.nameLength)
                    ) { part in
                        Text(verbatim: part.text)
                            // The destination is heavier than its times.
                            .font(part.offset < row.line.nameLength ? nameFont : timesFont)
                            .foregroundStyle(
                                (part.offset < colors.count ? colors[part.offset] : nil).map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary)
                            )
                            .fixedSize()
                            .transition(.opacity)
                    }
                }
                .tracking(style.compress ? -0.5 : 0)
                .lineLimit(1)
                .transition(.opacity)
            }
        }
    }

    /// One line of a block as one text: its warning sign, its name heavier, its times.
    private func rowText(
        _ line: BoardLine,
        index: Int,
        count: Int,
        sign: DelayLevel,
        scale: CGFloat = 1
    ) -> Text {
        var styled = decorate?(index, count, line.text) ?? AttributedString(line.text)
        // The destination is heavier than its times, so the eye finds the line first.
        let name = line.nameLength
        if name > 0, name <= styled.characters.count {
            let end = styled.index(styled.startIndex, offsetByCharacters: name)
            styled[styled.startIndex..<end].font = fontStyle.nameFont(style, scale: scale)
        }
        // The line's warning sign stands at the left of its name.
        return sign.symbolName.map { Text(
            "\(Image(systemName: $0)) \(Text(styled))"
        ) } ?? Text(styled)
    }

    private func block(_ count: Int, scale: CGFloat = 1) -> some View {
        let lines = board.lines(perLine: count)
        let signs = board.signs(for: lines, showsStation: style.showsHeader)
        var text = Text(verbatim: "")
        for (index, line) in lines.enumerated() {
            let row = rowText(
                line,
                index: index,
                count: count,
                sign: signs[index],
                scale: scale
            )
            text = index == 0 ? row : Text("\(text)\n\(row)")
        }
        return text
            .font(fontStyle.timesFont(style, scale: scale))
            .lineLimit(max(lines.count, 1))
            .multilineTextAlignment(.leading)
            .tracking(style.compress ? -0.5 : 0)
            // Without the "From" row, two lines have room to stand apart.
            .lineSpacing(lineSpacing(lines.count))
            // Where the view is animated (the app's preview), a change of text fades through.
            .contentTransition(.opacity)
    }
}

/// One try at fitting the Rectangle's lines: so many trains a line, at full size or a
/// little smaller. Before a train is dropped, the same trains are tried a size down
/// (`shrunk`): more trains a little smaller beat fewer at full size (the owner,
/// 2026-12-10). One train a line is never shrunk this way; if even that does not fit,
/// the widget lets it shrink as far as it must.
struct BoardFit: Hashable, Sendable {
    let count: Int
    let isShrunk: Bool

    /// How much smaller a shrunk try is.
    static let shrunk: CGFloat = 0.88

    var scale: CGFloat { isShrunk ? BoardFit.shrunk : 1 }

    /// The tries in order, the most trains first, each full size and then shrunk.
    static func tries(counts: [Int]) -> [BoardFit] {
        counts.flatMap { count in count > 1 ? [BoardFit(
            count: count,
            isShrunk: false
        ), BoardFit(count: count, isShrunk: true)]
                                            : [BoardFit(count: count, isShrunk: false)] }
    }

    /// The number a try is reported as when it is the one that fits.
    var key: Int { count * 2 + (isShrunk ? 1 : 0) }

    init(count: Int, isShrunk: Bool) {
        self.count = count
        self.isShrunk = isShrunk
    }

    init(key: Int) {
        self.init(count: max(key / 2, 1), isShrunk: key % 2 == 1)
    }
}
