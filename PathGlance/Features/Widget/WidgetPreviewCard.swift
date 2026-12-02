import SwiftUI
import Combine

/// The live times every preview on the Widget tab draws from, fetched once for all of them.
@MainActor
final class PreviewFeed: ObservableObject {
    @Published private(set) var arrivals: [RealtimeArrival] = []
    @Published private(set) var now = Date()
    @Published private(set) var isRefreshing = false
    /// What has been learned about which schedule the days around now run.
    private var overrides: [Int: Int] = [:]

    func refresh() async {
        isRefreshing = true
        now = Date()
        let moment = now
        let look = await SharedFeed.look(now: moment, maxAge: SharedFeed.appAge, usesRealtime: SharedStore.useRealtime)
        arrivals = look.arrivals
        overrides = await Task.detached { DayTypeLog.load().overrides(around: moment) }.value
        isRefreshing = false
    }

    /// The board the widgets would draw right now from `station`.
    func board(model: AppModel, station: Station, style: WidgetStyle) -> Board? {
        guard var schedule = model.schedule else { return nil }
        if !overrides.isEmpty { schedule.dayOverrides = overrides }
        let targets = BoardRules.widgetTargets(from: station, hidden: model.hiddenTargets, order: model.lineOrder,
                                               schedule: schedule, count: style.lineCount)
        var plan = BoardPlan(station: station, targets: targets, schedule: schedule, now: now)
        plan.style = style
        plan.apply(realtime: arrivals, now: now)
        plan.apply(issues: model.issues.active, muted: model.mutedKinds)
        return plan.board(at: now)
    }
}

extension PreviewFeed {
    /// What each preview says for a look, as lines of plain text. The long-press
    /// explanations compare two of these to show what an option does.
    func lines(model: AppModel, station: Station, look: WidgetLook) -> [String] {
        guard let board = board(model: model, station: station, style: look.style) else { return [] }
        let header = look.style.showsHeader ? ["From \(board.station.shortName): \(CompactTimes.clockWithPeriod(now))"] : []
        return header + board.lines(perLine: min(board.perLine, max(look.style.maxTimes, 1))).map(\.text)
    }

    func lines(model: AppModel, station: Station, look: RoundLook) -> [String] {
        let face = board(model: model, station: station, style: look.boardStyle)
            .flatMap { RoundFace.make(board: $0, look: look, line: model.roundLine, now: now) }
        return face.map { [$0.parts.joined(separator: " · ")] } ?? []
    }

    func lines(model: AppModel, station: Station, look: InlineLook) -> [String] {
        let face = board(model: model, station: station, style: look.boardStyle)
            .flatMap { InlineFace.make(board: $0, look: look, line: model.inlineLine, now: now) }
        return face?.candidates.first.map { [$0] } ?? []
    }
}

/// The rectangular lock screen widget, drawn in the app by the same view the widget uses
/// and at the widget's real size, then enlarged. That makes it accurate: the same number
/// of times fit here as on the lock screen. (The widget uses fixed type sizes, so neither
/// the phone's text size setting nor the app's text size slider changes it.)
///
/// It behaves like the widget too: the top row refreshes it, a line opens that
/// destination's trains. A change of look is shown as it happens: what goes turns red,
/// what comes arrives green, then both settle.
struct WidgetPreviewCard: View {
    /// The look to draw: the one being edited, or a preset's own.
    let look: WidgetLook
    /// Only the chosen card is a control; its neighbours are pictures.
    var isInteractive = true
    var maxScale: CGFloat = 2.1

    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var location: LocationService
    @EnvironmentObject private var feed: PreviewFeed
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var change: LookChange<WidgetLook>

    init(look: WidgetLook, isInteractive: Bool = true, maxScale: CGFloat = 2.1) {
        self.look = look
        self.isInteractive = isInteractive
        self.maxScale = maxScale
        _change = StateObject(wrappedValue: LookChange(look))
    }

    /// The rectangular lock screen widget's size in points: a little larger on the widest phones.
    static var widgetSize: CGSize {
        UIScreen.main.bounds.width >= 430 ? CGSize(width: 172, height: 76) : CGSize(width: 160, height: 72)
    }

    private var station: Station { model.station(nearest: location.station) }

    private func board(_ look: WidgetLook) -> Board? {
        feed.board(model: model, station: station, style: look.style)
    }

    /// The look on the other side of the change being shown, and the color for what differs.
    private var compared: (look: WidgetLook, color: Color)? {
        switch change.phase {
        case .idle: return nil
        case .removing(let next): return (next, TextDiff.removedColor)
        case .inserting(let previous): return (previous, TextDiff.addedColor)
        }
    }

    var body: some View {
        let shown = change.shown
        let board = board(shown)
        GeometryReader { proxy in
            let size = WidgetPreviewCard.widgetSize
            let scale = min(proxy.size.width / size.width, maxScale)
            content(board, look: shown)
                .frame(width: size.width, height: size.height, alignment: .leading)
                .scaleEffect(scale, anchor: .topLeading)
                .frame(width: size.width * scale, height: size.height * scale, alignment: .topLeading)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
        .frame(height: WidgetPreviewCard.widgetSize.height * maxScale)
        .animation(Theme.Motion.content, value: board)
        .onChange(of: look) { _, new in
            change.move(to: new, animated: !reduceMotion) { old, new in
                (old.style.showsHeader && !new.style.showsHeader)
                    || zip(feed.lines(model: model, station: station, look: old), feed.lines(model: model, station: station, look: new))
                        .contains { TextDiff.removesText(from: $0, to: $1) }
                    || feed.lines(model: model, station: station, look: old).count > feed.lines(model: model, station: station, look: new).count
            }
        }
    }

    @ViewBuilder
    private func content(_ board: Board?, look: WidgetLook) -> some View {
        if let board {
            let compared = compared
            let other = compared.flatMap { self.board($0.look) }
            let headerTint: Color? = compared.flatMap { $0.look.style.showsHeader ? nil : $0.color }
            BoardWidgetView(board: board, fetchedAt: feed.now, fontStyle: look.font, style: look.style, decorate: compared.map { compared in
                { index, perLine, text in
                    let lines = other?.lines(perLine: perLine) ?? []
                    return TextDiff.attributed(text, comparedTo: index < lines.count ? lines[index].text : "", color: compared.color)
                }
            }, headerTint: headerTint) { headerRow in
                if isInteractive {
                    Button {
                        Task { await feed.refresh() }
                    } label: {
                        headerRow.opacity(feed.isRefreshing ? 0.4 : 1)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Refresh the preview")
                    .accessibilityIdentifier("previewRefresh")
                } else {
                    headerRow
                }
            } tapArea: { line in
                if isInteractive, let target = line.target {
                    Button {
                        model.open(origin: board.station, target: target)
                    } label: {
                        Color.clear.contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Shows these trains")
                }
            }
        } else {
            Text("Download the schedule to see the widgets")
                .font(.system(size: 12))
        }
    }
}

/// The round lock screen widget, drawn by the widget's own view at its real size and
/// then enlarged. A change is shown the way the rectangle shows it.
struct RoundPreviewCard: View {
    /// The look with whatever it takes from the Rectangle widget already filled in.
    let look: RoundLook
    var scale: CGFloat = 1.6

    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var location: LocationService
    @EnvironmentObject private var feed: PreviewFeed
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var change: LookChange<RoundLook>

    init(look: RoundLook, scale: CGFloat = 1.6) {
        self.look = look
        self.scale = scale
        _change = StateObject(wrappedValue: LookChange(look))
    }

    /// The round lock screen widget's width in points: a little larger on the widest phones.
    static var widgetSize: CGFloat {
        UIScreen.main.bounds.width >= 430 ? 76 : 72
    }

    private func face(_ look: RoundLook) -> RoundFace? {
        feed.board(model: model, station: model.station(nearest: location.station), style: look.boardStyle)
            .flatMap { RoundFace.make(board: $0, look: look, line: model.roundLine, now: feed.now) }
    }

    private var tint: RoundTint {
        switch change.phase {
        case .idle: return RoundTint()
        case .removing(let next): return RoundTint(face: face(change.shown), differingFrom: face(next), color: TextDiff.removedColor)
        case .inserting(let previous): return RoundTint(face: face(change.shown), differingFrom: face(previous), color: TextDiff.addedColor)
        }
    }

    var body: some View {
        let size = RoundPreviewCard.widgetSize
        let face = face(change.shown)
        RoundWidgetView(face: face, look: change.shown, tint: tint)
            .frame(width: size, height: size)
            .background(.white.opacity(0.12), in: .circle)
            .scaleEffect(scale)
            .frame(width: size * scale, height: size * scale)
            .animation(Theme.Motion.content, value: face)
            .onChange(of: look) { _, new in
                change.move(to: new, animated: !reduceMotion) { old, new in
                    let kept = Set(self.face(new)?.parts ?? [])
                    return !(self.face(old)?.parts ?? []).allSatisfy(kept.contains)
                }
            }
    }
}

/// The inline lock screen widget, drawn by the widget's own view above a stand-in clock,
/// the way a real lock screen was seen to draw it (2026-11-29): a short date first
/// ("Sun 29"), then the widget's text, in the system font at regular weight. How wide
/// iOS lets the line run is still an estimate.
struct InlinePreviewCard: View {
    let look: InlineLook

    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var location: LocationService
    @EnvironmentObject private var feed: PreviewFeed
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var change: LookChange<InlineLook>

    init(look: InlineLook) {
        self.look = look
        _change = StateObject(wrappedValue: LookChange(look))
    }

    /// Roughly the room the lock screen gives the whole line above the clock, date
    /// included, in points. A line 281 points long was seen to fit on a 395-point screen.
    static let lineWidth: CGFloat = 320
    static let fontSize: CGFloat = 20
    /// The space iOS leaves between the date and the widget's text.
    static let dateGap: CGFloat = 10

    /// "Sun 29": the date iOS keeps in front of an inline widget.
    static func datePrefix(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("EEEd")
        return formatter.string(from: date).replacingOccurrences(of: ",", with: "")
    }

    private static func width(_ text: String) -> CGFloat {
        (text as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: fontSize, weight: .regular)]).width
    }

    /// The room left for the widget's own text after the date.
    static func textRoom(date: Date = Date()) -> CGFloat {
        lineWidth - width(datePrefix(date)) - dateGap
    }

    /// How much the line is shrunk to fit a preview card on this phone.
    static var scale: CGFloat {
        min(1, (UIScreen.main.bounds.width - 2 * 44 - 2 * Theme.Spacing.md - 12) / lineWidth)
    }

    /// How many trains the preview has room to name for `face`: the first of its lines,
    /// fullest first, that fits the width. `nil` when there is nothing to draw.
    static func fittedTrains(_ face: InlineFace?) -> Int? {
        guard let face, !face.candidates.isEmpty else { return nil }
        let room = textRoom() - (face.symbol == nil ? 0 : 28)
        let index = face.candidates.firstIndex { width($0) <= room } ?? face.candidates.count - 1
        return face.candidates.count - index
    }

    private func face(_ look: InlineLook) -> InlineFace? {
        feed.board(model: model, station: model.station(nearest: location.station), style: look.boardStyle)
            .flatMap { InlineFace.make(board: $0, look: look, line: model.inlineLine, now: feed.now) }
    }

    /// The other side of the change being shown: its fullest line, and the color for what differs.
    private var compared: (text: String, color: Color)? {
        switch change.phase {
        case .idle: return nil
        case .removing(let next): return (face(next)?.candidates.first ?? "", TextDiff.removedColor)
        case .inserting(let previous): return (face(previous)?.candidates.first ?? "", TextDiff.addedColor)
        }
    }

    var body: some View {
        let face = face(change.shown)
        let compared = compared
        VStack(spacing: 0) {
            HStack(spacing: InlinePreviewCard.dateGap) {
                Text(InlinePreviewCard.datePrefix(feed.now))
                    .fixedSize()
                    .accessibilityHidden(true)
                InlineWidgetView(face: face, decorate: compared.map { compared in
                    { TextDiff.attributed($0, comparedTo: compared.text, color: compared.color) }
                })
                    .frame(width: InlinePreviewCard.textRoom(date: feed.now), alignment: .leading)
            }
                .font(.system(size: InlinePreviewCard.fontSize, weight: .regular))
                .frame(width: InlinePreviewCard.lineWidth, height: 26)
                .scaleEffect(InlinePreviewCard.scale)
                .frame(width: InlinePreviewCard.lineWidth * InlinePreviewCard.scale, height: 26 * InlinePreviewCard.scale)
            Text(CompactTimes.clock(feed.now))
                .font(.system(size: 64, weight: .bold, design: .rounded))
                .opacity(0.35)
                .accessibilityHidden(true)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .animation(Theme.Motion.content, value: face)
        .onChange(of: look) { _, new in
            change.move(to: new, animated: !reduceMotion) { old, new in
                TextDiff.removesText(from: self.face(old)?.candidates.first ?? "", to: self.face(new)?.candidates.first ?? "")
            }
        }
    }
}
