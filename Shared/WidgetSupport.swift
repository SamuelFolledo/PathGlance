import AppIntents
import SwiftUI

/// Lock screen text styles the user can pick in the app. The header is always smaller
/// than the train times.
enum WidgetFontStyle: String, CaseIterable, Identifiable, Codable, Sendable {
    case standard, rounded, monospaced, condensed, serif

    var id: String { rawValue }

    var name: String {
        switch self {
        case .standard: return "Standard"
        case .rounded: return "Rounded"
        case .monospaced: return "Monospaced"
        case .condensed: return "Condensed"
        case .serif: return "Serif"
        }
    }

    private func sizes(_ density: WidgetDensity) -> (header: CGFloat, body: CGFloat) {
        let compact: (header: CGFloat, body: CGFloat)
        switch self {
        case .standard, .rounded: compact = (10, 15)
        case .monospaced: compact = (9, 12)
        case .condensed: compact = (10, 16)
        case .serif: compact = (10, 14)
        }
        switch density {
        case .compact: return compact
        case .regular: return (compact.header + 1, compact.body + 3)
        case .large: return (compact.header + 1, compact.body + 5)
        }
    }

    private var design: Font.Design {
        switch self {
        case .standard, .condensed: return .default
        case .rounded: return .rounded
        case .monospaced: return .monospaced
        case .serif: return .serif
        }
    }

    func font(size: CGFloat, weight: Font.Weight = .medium) -> Font {
        let font = Font.system(size: size, weight: weight, design: design)
        return self == .condensed ? font.width(.condensed) : font.monospacedDigit()
    }

    /// Always smaller than `bodyFont`.
    func headerFont(_ density: WidgetDensity) -> Font { font(size: sizes(density).header, weight: .medium) }
    func bodyFont(_ density: WidgetDensity) -> Font { font(size: sizes(density).body, weight: .medium) }
    /// Station names, heavier than the times beside them: the header's station and each
    /// line's destination label.
    static let nameWeight = Font.Weight.bold
    func headerNameFont(_ density: WidgetDensity) -> Font { font(size: sizes(density).header, weight: Self.nameWeight) }
    func nameFont(_ density: WidgetDensity) -> Font { font(size: sizes(density).body, weight: Self.nameWeight) }

    /// The fonts for a look's Font style: names bold or not, times bold or not.
    func headerNameFont(_ style: WidgetStyle) -> Font { font(size: sizes(style.density).header, weight: style.boldStations ? Self.nameWeight : .medium) }
    func nameFont(_ style: WidgetStyle) -> Font { font(size: sizes(style.density).body, weight: style.boldStations ? Self.nameWeight : .medium) }
    func timesFont(_ style: WidgetStyle) -> Font { font(size: sizes(style.density).body, weight: style.boldTimes ? Self.nameWeight : .medium) }
}

/// The whole lock screen widget: the header row, then the train lines. The widget and the
/// app's preview both draw this, so the preview is the widget.
///
/// The lines are one block of text at a fixed size. It shows as many times per line as
/// fit, trying the most first, so the text is never shrunk and both lines are always the
/// same size. `tapArea` lays a tap target over each line; `decorate` lets the preview color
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
            Text("\(Text("From "))\(Text(board.station.shortName).font(fontStyle.headerNameFont(style)))")
            Spacer(minLength: 4)
            Text("\(BoardHeader.updated(fetchedAt)) \(Image(systemName: BoardHeader.refreshSymbol))")
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        // The gap between the two texts refreshes too: the whole row is the button.
        .contentShape(.rect)
    }

    private var lines: some View {
        let counts = board.counts(cap: style.maxTimes)
        return Group {
            if let slides {
                SlidingFit(animation: slides) {
                    ViewThatFits(in: .horizontal) {
                        ForEach(counts, id: \.self) { count in
                            block(count)
                                .fixedSize(horizontal: true, vertical: false)
                                // Says which count fits; nothing is drawn for it.
                                .preference(key: FittedChoiceKey.self, value: count)
                        }
                        block(1)
                            .minimumScaleFactor(0.5)
                    }
                } parts: { count in
                    partsBlock(count)
                }
            } else {
                // The widget: exactly what it has always drawn.
                ViewThatFits(in: .horizontal) {
                    ForEach(counts, id: \.self) { count in
                        block(count)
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
    private func partsBlock(_ count: Int) -> some View {
        let lines = board.lines(perLine: count)
        let signs = board.signs(for: lines, showsStation: style.showsHeader)
        let ids = LineParts.rowIDs(lines.map { (name: $0.target.map { "\($0.rawValue)" } ?? $0.label, continues: $0.label.isEmpty) })
        let rows = lines.indices.map { PartsRow(id: ids[$0], index: $0, line: lines[$0], sign: signs[$0]) }
        return VStack(alignment: .leading, spacing: lineSpacing(lines.count)) {
            ForEach(rows) { row in
                let colors = decorate.map { LineParts.colors(of: $0(row.index, count, row.line.text)) } ?? []
                PartsRowLayout {
                    // The row as the widget draws it, unseen: it sets the room and the baseline.
                    rowText(row.line, index: row.index, count: count, sign: row.sign)
                        .hidden()
                    if let symbol = row.sign.symbolName {
                        Text("\(Image(systemName: symbol)) ")
                            .font(fontStyle.timesFont(style))
                            .transition(.opacity)
                    }
                    ForEach(LineParts.parts(row.line.text, nameLength: row.line.nameLength)) { part in
                        Text(verbatim: part.text)
                            // The destination is heavier than its times.
                            .font(part.offset < row.line.nameLength ? fontStyle.nameFont(style) : fontStyle.timesFont(style))
                            .foregroundStyle((part.offset < colors.count ? colors[part.offset] : nil).map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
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
    private func rowText(_ line: BoardLine, index: Int, count: Int, sign: DelayLevel) -> Text {
        var styled = decorate?(index, count, line.text) ?? AttributedString(line.text)
        // The destination is heavier than its times, so the eye finds the line first.
        let name = line.nameLength
        if name > 0, name <= styled.characters.count {
            let end = styled.index(styled.startIndex, offsetByCharacters: name)
            styled[styled.startIndex..<end].font = fontStyle.nameFont(style)
        }
        // The line's warning sign stands at the left of its name.
        return sign.symbolName.map { Text("\(Image(systemName: $0)) \(Text(styled))") } ?? Text(styled)
    }

    private func block(_ count: Int) -> some View {
        let lines = board.lines(perLine: count)
        let signs = board.signs(for: lines, showsStation: style.showsHeader)
        var text = Text(verbatim: "")
        for (index, line) in lines.enumerated() {
            let row = rowText(line, index: index, count: count, sign: signs[index])
            text = index == 0 ? row : Text("\(text)\n\(row)")
        }
        return text
            .lineLimit(max(lines.count, 1))
            .multilineTextAlignment(.leading)
            .tracking(style.compress ? -0.5 : 0)
            // Without the "From" row, two lines have room to stand apart.
            .lineSpacing(lineSpacing(lines.count))
            // Where the view is animated (the app's preview), a change of text fades through.
            .contentTransition(.opacity)
    }
}

extension BoardLine {
    /// For VoiceOver, where the warning sign is said in words: "To 33rd Street, small
    /// issue or short delay: 7:16 PM, 7:30 PM", or "To 33rd Street: suspended".
    var spokenText: String {
        let name = target?.name ?? label
        if status == .suspended { return "To \(name): suspended" }
        let status = delay == .none ? "" : ", \(delay.spoken)"
        return "To \(name)\(status): " + times.map(CompactTimes.clockWithPeriod).joined(separator: ", ")
    }
}

/// Everything about how the widget looks: what a preset holds, and what "Save" writes.
struct WidgetLook: Hashable, Codable, Sendable {
    var font: WidgetFontStyle = .standard
    var style = WidgetStyle()
}

/// A named look the user can start from.
struct WidgetPreset: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let detail: String
    let look: WidgetLook

    static let builtIn: [WidgetPreset] = [
        WidgetPreset(id: "default", name: "Default", detail: "Full times, compact",
                     look: WidgetLook()),
        WidgetPreset(id: "packed", name: "Packed", detail: "Shortened times, as many trains as fit",
                     look: WidgetLook(font: .condensed, style: WidgetStyle(density: .compact, timeFormat: .short))),
        WidgetPreset(id: "large", name: "Large", detail: "Regular size, three trains a line",
                     look: WidgetLook(font: .rounded, style: WidgetStyle(density: .regular, timeFormat: .short, maxTimes: 3))),
        WidgetPreset(id: "arrivals", name: "Next train", detail: "The next train and when it arrives",
                     look: WidgetLook(font: .standard, style: WidgetStyle(density: .regular, timeFormat: .full, showArrival: true, maxTimes: 2))),
        WidgetPreset(id: "board", name: "Departure board", detail: "Monospaced, columns line up",
                     look: WidgetLook(font: .monospaced, style: WidgetStyle(density: .compact, timeFormat: .short))),
        WidgetPreset(id: "timetable", name: "Schedule", detail: "Serif, like a printed schedule",
                     look: WidgetLook(font: .serif, style: WidgetStyle(density: .compact, timeFormat: .full))),
        WidgetPreset(id: "soft", name: "Soft", detail: "Rounded text, full times",
                     look: WidgetLook(font: .rounded, style: WidgetStyle(density: .compact, timeFormat: .full))),
        WidgetPreset(id: "commuter", name: "Commuter", detail: "When the next train arrives, then as many as fit",
                     look: WidgetLook(font: .condensed, style: WidgetStyle(density: .compact, timeFormat: .full, showArrival: true))),
        WidgetPreset(id: "nexttwo", name: "Next two", detail: "Big and rounded, only the next two trains",
                     look: WidgetLook(font: .rounded, style: WidgetStyle(density: .regular, timeFormat: .full, maxTimes: 2))),
        WidgetPreset(id: "terminal", name: "Terminal", detail: "Big monospaced text, up to four trains",
                     look: WidgetLook(font: .monospaced, style: WidgetStyle(density: .regular, timeFormat: .short, maxTimes: 4))),
        WidgetPreset(id: "headline", name: "Headline", detail: "Big serif text, up to three trains",
                     look: WidgetLook(font: .serif, style: WidgetStyle(density: .regular, timeFormat: .short, maxTimes: 3))),
        WidgetPreset(id: "threelines", name: "Three lines", detail: "No station row, a third line of trains",
                     look: WidgetLook(font: .standard, style: WidgetStyle(density: .compact, timeFormat: .short, showsHeader: false, lines: 3))),
        WidgetPreset(id: "countdown", name: "Countdown", detail: "Minutes until each train on both lines",
                     look: WidgetLook(font: .standard, style: WidgetStyle(density: .compact, showsMinutes: true, unitStyle: .short))),
        WidgetPreset(id: "ridetime", name: "Ride time", detail: "The wait, then how long the ride is",
                     look: WidgetLook(font: .standard, style: WidgetStyle(density: .compact, showsMinutes: true, unitStyle: .short, showsRide: true))),
        WidgetPreset(id: "myline", name: "My line", detail: "Only your first line, large",
                     look: WidgetLook(font: .rounded, style: WidgetStyle(density: .large, timeFormat: .short, maxTimes: 3, lines: 1, fillsRoom: false))),
        WidgetPreset(id: "nightowl", name: "Night owl", detail: "AM or PM after every time",
                     look: WidgetLook(font: .standard, style: WidgetStyle(density: .compact, timeFormat: .full, showsPeriod: true, periodOnEvery: true))),
    ]

    static func matching(_ look: WidgetLook) -> WidgetPreset? {
        builtIn.first { $0.look == look }
    }
}

/// The refresh button in the widget header. WidgetKit reloads the widget's timeline after
/// any button intent runs, which is all a refresh needs. iOS ignores widget buttons while
/// the phone is locked.
struct RefreshBoardIntent: AppIntent {
    static var title: LocalizedStringResource = "Refresh PATH trains"
    static var isDiscoverable = false

    func perform() async throws -> some IntentResult {
        .result()
    }
}

/// Links from the widget into the app.
enum AppLink {
    static let scheme = "pathglance"

    /// Opens the list of trains from `origin` towards `target`.
    static func line(from origin: Station, to target: Station) -> URL {
        URL(string: "\(scheme)://line?from=\(origin.rawValue)&to=\(target.rawValue)")!
    }

    static func parseLine(_ url: URL) -> (origin: Station, target: Station)? {
        guard url.scheme == scheme, url.host == "line",
              let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems,
              let origin = items.first(where: { $0.name == "from" })?.value.flatMap(Station.init(rawValue:)),
              let target = items.first(where: { $0.name == "to" })?.value.flatMap(Station.init(rawValue:)) else { return nil }
        return (origin, target)
    }
}

enum BoardHeader {
    /// Where the header's time goes when live times could not be read.
    static let scheduleOnly = "Schedule"
    static let refreshSymbol = "arrow.clockwise"

    /// The left of the Rectangle's top row: "From J Sq", with no colon after the station.
    static func from(_ station: Station) -> String { "From \(station.shortName)" }

    /// The right of the row, before the refresh symbol: when PATH's live times were last
    /// read ("9:16 AM"), or "Schedule" when the times are the schedule's alone.
    static func updated(_ fetchedAt: Date?) -> String {
        fetchedAt.map(CompactTimes.clockWithPeriod) ?? scheduleOnly
    }
}
