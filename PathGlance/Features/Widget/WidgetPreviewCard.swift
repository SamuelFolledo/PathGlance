import SwiftUI
import Combine

/// The live times every preview on the Widget tab draws from, fetched once for all of them.
@MainActor
final class PreviewFeed: ObservableObject {
    @Published private(set) var arrivals: [RealtimeArrival] = []
    /// The moment the live previews are drawn for. It moves on with the clock (`tick`),
    /// so a preview left open never keeps saying "Now" about a train that has gone.
    @Published private(set) var liveNow = Date()
    @Published private(set) var isRefreshing = false
    /// Draw `SampleBoard` instead of this phone's trains: "Show live data" is off.
    @Published var usesSample = false
    /// What has been learned about which schedule the days around now run.
    private var overrides: [Int: Int] = [:]
    private var refreshedAt = Date.distantPast

    /// How often PATH is asked again while the tab stays open.
    nonisolated static let refreshEvery: TimeInterval = 2 * 60
    /// How often the previews are redrawn for the present moment.
    nonisolated static let tickEvery: TimeInterval = 15

    /// The moment every preview is drawn for: the present, or the sample's fixed morning.
    var now: Date { usesSample ? SampleBoard.now : liveNow }

    /// Moves the live previews on to the present, and asks PATH again now and then.
    func tick(to date: Date = Date()) async {
        liveNow = date
        if PreviewFeed.isDue(at: date, since: refreshedAt) { await refresh() }
    }

    /// Whether PATH should be asked again: the last answer is `refreshEvery` old.
    nonisolated static func isDue(at date: Date, since last: Date) -> Bool {
        date.timeIntervalSince(last) >= refreshEvery
    }

    func refresh() async {
        isRefreshing = true
        liveNow = Date()
        refreshedAt = liveNow
        let moment = liveNow
        let look = await SharedFeed.look(now: moment, maxAge: SharedFeed.appAge, usesRealtime: SharedStore.useRealtime)
        arrivals = look.arrivals
        overrides = await Task.detached { DayTypeLog.load().overrides(around: moment) }.value
        isRefreshing = false
    }

    /// The board the widgets would draw right now from `station`.
    func board(model: AppModel, station: Station, style: WidgetStyle) -> Board? {
        if usesSample { return SampleBoard.board(style: style) }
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
        let header = look.style.showsHeader ? ["\(BoardHeader.from(board.station))  \(BoardHeader.updated(now))"] : []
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
        StripMetrics.rectangleSize(screenWidth: PhoneScreen.bounds.width)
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
                // A row or a word that comes or goes is animated in place and the others
                // slide to make room; a change of typeface, size or weight fades the old
                // drawing into the new one.
                .swapsOnChange(of: shown.styleKey)
                // Being chosen or not changes nothing that is drawn, so nothing moves for it.
                .transaction(value: isInteractive) { $0.animation = nil }
                .frame(width: size.width, height: size.height, alignment: .leading)
                // The widget's frame: nothing is drawn past it on the lock screen either.
                .clipped()
                .scaleEffect(scale, anchor: .topLeading)
                .frame(width: size.width * scale, height: size.height * scale, alignment: .topLeading)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
        .frame(height: WidgetPreviewCard.widgetSize.height * maxScale)
        .animation(reduceMotion ? nil : PreviewMotion.swap, value: board)
        .onChange(of: look) { _, new in
            change.move(to: new, animated: !reduceMotion, restyles: new.restyles(from: change.shown)) { old, new in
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
            }, headerTint: headerTint, slides: reduceMotion ? nil : PreviewMotion.swap) { headerRow in
                // One structure whether or not this card is the chosen one: only whether
                // it takes touches changes. As two branches (a button when chosen, the
                // bare row when not), choosing a card by a tap or by swiping the strip
                // took the top row out and put it back, and it slid up and down as any
                // row that comes or goes does (seen by the owner, 2026-12-03).
                Button {
                    Task { await feed.refresh() }
                } label: {
                    headerRow.opacity(isInteractive && feed.isRefreshing ? 0.4 : 1)
                }
                .buttonStyle(.plain)
                .allowsHitTesting(isInteractive)
                .accessibilityLabel("Refresh the preview")
                .accessibilityIdentifier("previewRefresh")
            } tapArea: { line in
                if let target = line.target {
                    Button {
                        model.open(origin: board.station, target: target)
                    } label: {
                        Color.clear.contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .allowsHitTesting(isInteractive)
                    .accessibilityHint("Shows these trains")
                }
            }
        } else {
            Text("Download the schedule to see the widgets")
                .font(.system(size: 12))
        }
    }
}

/// The round lock screen widget, drawn by the widget's own view at the size it really
/// has: the circle iOS draws it in, which is its slot less 8 points at each side
/// (`StripMetrics.roundContentSize`), and nothing else. Until 2026-12-03 it was drawn in
/// the whole 76-point slot, so its text had 8 points more room at every side than on the
/// lock screen. A change is shown the way the rectangle shows it.
struct RoundPreviewCard: View {
    /// The look with whatever it takes from the Rectangle widget already filled in.
    let look: RoundLook
    var scale: CGFloat = 1

    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var location: LocationService
    @EnvironmentObject private var feed: PreviewFeed
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var change: LookChange<RoundLook>

    init(look: RoundLook, scale: CGFloat = 1) {
        self.look = look
        self.scale = scale
        _change = StateObject(wrappedValue: LookChange(look))
    }

    /// The width of the circle the round lock screen widget draws in, in points: a
    /// little larger on the widest phones.
    static var widgetSize: CGFloat {
        StripMetrics.roundContentSize(screenWidth: PhoneScreen.bounds.width)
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
            .swapsOnChange(of: change.shown.styleKey)
            .frame(width: size, height: size)
            // The dim circle iOS draws behind the widget, and nothing else: a grey that
            // reads on a light page and a dark one, under text in the app's own color.
            // A look that leaves the background out keeps a trace of it: only the circle
            // thins, never the text.
            .background {
                Circle()
                    .fill(Color.gray.opacity(StripMetrics.circleOpacity(showsBackground: change.shown.showsCircle)))
                    .allowsHitTesting(false)
            }
            // What the real widget's frame would cut off is cut off here too.
            .clipShape(.rect)
            .scaleEffect(scale)
            .frame(width: size * scale, height: size * scale)
            .animation(reduceMotion ? nil : PreviewMotion.swap, value: face)
            .onChange(of: look) { _, new in
                change.move(to: new, animated: !reduceMotion, restyles: new.restyles(from: change.shown)) { old, new in
                    let kept = Set(self.face(new)?.parts ?? [])
                    return !(self.face(old)?.parts ?? []).allSatisfy(kept.contains)
                }
            }
    }
}

/// The inline lock screen widget, drawn by the widget's own view the way a real lock
/// screen was seen to draw it (2026-11-29): a short date first ("Sun 29"), then the
/// widget's text, in the system font at regular weight, the two centered together as
/// one line. Plain text with nothing behind it and no clock under it. How wide iOS lets
/// the line run is estimated from the phone's screen: see `InlineRoom`.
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

    /// The room the lock screen gives the whole line above the clock, date included,
    /// estimated from this phone's screen (`InlineRoom`).
    static var lineWidth: CGFloat { InlineRoom.lineWidth(screenWidth: InlineRoom.screenWidth) }
    static var fontSize: CGFloat { InlineRoom.fontSize() }
    static let dateGap = InlineRoom.dateGap

    /// "Sun 29": the date iOS keeps in front of an inline widget.
    static func datePrefix(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("EEEd")
        return formatter.string(from: date).replacingOccurrences(of: ",", with: "")
    }

    /// The room left for the widget's own text after the date.
    static func textRoom(date: Date = Date()) -> CGFloat {
        InlineRoom.textRoom(screenWidth: InlineRoom.screenWidth, dateWidth: InlineRoom.width(of: datePrefix(date)))
    }

    /// How many trains the preview has room to name for `face`: the first of its lines,
    /// fullest first, that fits the width. `nil` when there is nothing to draw.
    static func fittedTrains(_ face: InlineFace?, date: Date = Date()) -> Int? {
        guard let face else { return nil }
        let room = textRoom(date: date) - (face.symbol == nil ? 0 : InlineRoom.symbolWidth)
        // The two-line form is not a count of trains: when it fits there is nothing to note.
        if face.leading > 0, let both = face.candidates.first, InlineRoom.width(of: both) <= room { return nil }
        return InlineRoom.fittedTrains(widths: face.candidates.dropFirst(face.leading).map { InlineRoom.width(of: $0) }, room: room)
    }

    /// Whether the preview has room for the two-line form of `face`, and so draws it.
    static func showsBothLines(_ face: InlineFace?, date: Date = Date()) -> Bool {
        guard let face, face.leading > 0, let both = face.candidates.first else { return false }
        return InlineRoom.width(of: both) <= textRoom(date: date) - (face.symbol == nil ? 0 : InlineRoom.symbolWidth)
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
        // The date and the text hug what they say and sit in the middle together, as
        // above the lock screen's clock. The text is offered the room left after the
        // date and takes the fullest line that fits it.
        HStack(spacing: InlinePreviewCard.dateGap) {
            Text(InlinePreviewCard.datePrefix(feed.now))
                .fixedSize()
                .accessibilityHidden(true)
            InlineWidgetView(face: face, decorate: compared.map { compared in
                { TextDiff.attributed($0, comparedTo: compared.text, color: compared.color) }
            }, slides: reduceMotion ? nil : PreviewMotion.swap)
                .swapsOnChange(of: change.shown.styleKey)
        }
        .font(.system(size: InlinePreviewCard.fontSize, weight: .regular))
        .frame(width: InlinePreviewCard.lineWidth, height: 28, alignment: .center)
        .animation(reduceMotion ? nil : PreviewMotion.swap, value: face)
        .onChange(of: look) { _, new in
            change.move(to: new, animated: !reduceMotion, restyles: new.restyles(from: change.shown)) { old, new in
                TextDiff.removesText(from: self.face(old)?.candidates.first ?? "", to: self.face(new)?.candidates.first ?? "")
            }
        }
    }
}
