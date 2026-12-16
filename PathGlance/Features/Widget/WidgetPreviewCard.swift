import SwiftUI
import Combine

/// The rectangular lock screen widget, drawn in the app by the same view the widget uses
/// and in the room the widget really has: the room measured for this phone's screen size.
/// That makes it accurate: the same number of times fit here as on the lock screen. (The widget uses fixed type sizes, so neither
/// the phone's text size setting nor the app's text size slider changes it.)
///
/// Its top row refreshes it, as the widget's does. A line does not open its trains here:
/// that is the lock screen's alone (the owner, 2026-12-10). A change of look is shown as
/// it happens: what goes turns red, what comes arrives green, then both settle.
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

    /// The rectangular lock screen widget's slot in points: a little larger on the widest
    /// phones. The card is this size, so the strip's spacing is the lock screen's.
    static var widgetSize: CGSize {
        StripMetrics.rectangleSize(
            screenWidth: InlineRoom.screenWidth,
            screenHeight: InlineRoom.screenHeight
        )
    }

    /// The room inside the slot that the widget's view is laid out in: iOS keeps a margin
    /// at every side (`LockScreenRoom`). The lines are fitted to this width.
    static var contentSize: CGSize {
        StripMetrics.rectangleContentSize(
            screenWidth: InlineRoom.screenWidth,
            screenHeight: InlineRoom.screenHeight,
            measured: SharedStore.measuredRoom(.rectangle)
        )
    }

    private var station: Station { model.station(nearest: location.station) }

    private func board(_ look: WidgetLook) -> Board? {
        feed.board(model: model, station: station, style: look.style)
    }

    /// The look on the other side of the change being shown, and the color for what differs.
    private var compared: (look: WidgetLook, color: Color)? {
        change.phase.other.map { ($0.look, TextDiff.color(isRemoval: $0.isRemoval)) }
    }

    var body: some View {
        let shown = change.shown
        let board = board(shown)
        GeometryReader { proxy in
            let size = WidgetPreviewCard.widgetSize, room = WidgetPreviewCard.contentSize
            let scale = min(proxy.size.width / size.width, maxScale)
            content(board, look: shown)
                // A row or a word that comes or goes is animated in place and the others
                // slide to make room; a change of typeface, size or weight fades the old
                // drawing into the new one.
                .swapsOnChange(of: shown.styleKey)
                // Being chosen or not changes nothing that is drawn, so nothing moves for it.
                .transaction(value: isInteractive) { $0.animation = nil }
                // Laid out in the room iOS leaves inside the slot, as on the lock screen:
                // as many trains fit in a line here as there.
                .frame(width: room.width, height: room.height, alignment: .leading)
                // The slot itself, with the margin round the room. Nothing is drawn past
                // it on the lock screen either; text taller than the room runs into the
                // margin before it is cut.
                .frame(width: size.width, height: size.height)
                .clipped()
                .scaleEffect(scale, anchor: .topLeading)
                .frame(
                    width: size.width * scale,
                    height: size.height * scale,
                    alignment: .topLeading
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        }
        .frame(height: WidgetPreviewCard.widgetSize.height * maxScale)
        .animation(reduceMotion ? nil : PreviewMotion.swap, value: board)
        .onChange(of: look) { _, new in
            change.move(
                to: new,
                animated: !reduceMotion,
                restyles: new.restyles(from: change.shown)
            ) { old, new in
                PreviewLines.rectangleLoses(
                    hadHeader: old.style.showsHeader,
                    hasHeader: new.style.showsHeader,
                    old: feed.lines(model: model, station: station, look: old),
                    new: feed.lines(model: model, station: station, look: new)
                )
            }
        }
    }

    @ViewBuilder
    private func content(_ board: Board?, look: WidgetLook) -> some View {
        if let board {
            let compared = compared
            let other = compared.flatMap { self.board($0.look) }
            let headerTint: Color? = compared.flatMap { $0.look.style.showsHeader ? nil : $0.color }
            BoardWidgetView(
                board: board,
                fetchedAt: feed.now,
                fontStyle: look.font,
                style: look.style,
                decorate: compared.map { compared in
                    { index, perLine, text in
                        let lines = other?.lines(perLine: perLine) ?? []
                        return TextDiff.attributed(
                            text,
                            comparedTo: PreviewLines.text(of: lines, at: index),
                            color: compared.color
                        )
                    }
                },
                headerTint: headerTint,
                slides: reduceMotion ? nil : PreviewMotion.swap
            ) { headerRow in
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
            } tapArea: { _ in
                // Only the real widget opens a line's trains; on the Widget tab a line is
                // a picture, read by VoiceOver but not a button (the owner, 2026-12-10).
                Color.clear
                    .accessibilityElement()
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
        StripMetrics.roundContentSize(
            screenWidth: InlineRoom.screenWidth,
            screenHeight: InlineRoom.screenHeight,
            measured: SharedStore.measuredRoom(.round)
        )
    }

    private func face(_ look: RoundLook) -> RoundFace? {
        feed.board(
            model: model,
            station: model.station(nearest: location.station),
            style: look.boardStyle
        )
        .flatMap { RoundFace.make(
            board: $0,
            look: look,
            line: model.roundLine,
            now: feed.now
        ) }
    }

    private var tint: RoundTint {
        guard let other = change.phase.other else { return RoundTint() }
        return RoundTint(
            face: face(change.shown),
            differingFrom: face(other.look),
            color: TextDiff.color(isRemoval: other.isRemoval)
        )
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
                    .fill(
                        Color.gray.opacity(
                            StripMetrics.circleOpacity(showsBackground: change.shown.showsCircle)
                        )
                    )
                    .allowsHitTesting(false)
            }
            // What the real widget's frame would cut off is cut off here too.
            .clipShape(.rect)
            .scaleEffect(scale)
            .frame(width: size * scale, height: size * scale)
            .animation(reduceMotion ? nil : PreviewMotion.swap, value: face)
            .onChange(of: look) { _, new in
                change.move(
                    to: new,
                    animated: !reduceMotion,
                    restyles: new.restyles(from: change.shown)
                ) { old, new in
                    PreviewLines.roundLoses(old: self.face(old), new: self.face(new))
                }
            }
    }
}

/// The inline lock screen widget, drawn by the widget's own view the way a real lock
/// screen was measured to draw it (2026-12-14, `InlineRoom.Metrics`): a short date first
/// ("Sun 29"), then the widget's text, in the system font at regular weight and the
/// lock screen's size, the two centered together as one line, with the lock screen's
/// gap between them; a leading sign at the small image scale and the lock screen's gap
/// after it. Plain text with nothing behind it and no clock under it. How wide iOS lets
/// the text run is by the phone's screen: see `InlineRoom`.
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

    /// Where the whole line above the clock is placed, date included (`InlineRoom`); the
    /// text in it is offered this phone's room after the day's date (`InlineRoom.textRoom`).
    static var lineWidth: CGFloat { InlineRoom.lineWidth(screenWidth: InlineRoom.screenWidth) }
    /// The font, gaps and room of this phone's lock screen line on the day of `date`.
    static func metrics(date: Date) -> InlineRoom.Metrics {
        InlineRoom.metrics(
            screenWidth: InlineRoom.screenWidth,
            screenHeight: InlineRoom.screenHeight,
            date: date
        )
    }

    private func face(_ look: InlineLook) -> InlineFace? {
        feed.board(
            model: model,
            station: model.station(nearest: location.station),
            style: look.boardStyle
        )
        .flatMap { InlineFace.make(
            board: $0,
            look: look,
            line: model.inlineLine,
            now: feed.now
        ) }
    }

    /// The other side of the change being shown: its fullest line, and the color for what differs.
    private var compared: (text: String, color: Color)? {
        change.phase.other.map { (face($0.look)?.candidates.first ?? "", TextDiff.color(
            isRemoval: $0.isRemoval
        )) }
    }

    var body: some View {
        let face = face(change.shown)
        let compared = compared
        let metrics = InlinePreviewCard.metrics(date: feed.now)
        // The date and the text hug what they say and sit in the middle together, as
        // above the lock screen's clock. The text is offered the room left after the
        // date and takes the fullest line that fits it.
        HStack(spacing: metrics.dateGap) {
            Text(InlineRoom.datePrefix(feed.now))
                .fixedSize()
                .accessibilityHidden(true)
            InlineWidgetView(
                face: face,
                decorate: compared.map { compared in
                    { TextDiff.attributed($0, comparedTo: compared.text, color: compared.color) }
                },
                slides: reduceMotion ? nil : PreviewMotion.swap
            )
            .swapsOnChange(of: change.shown.styleKey)
            // Offered the room for the text on this screen, and no more: the fullest
            // line that fits it is the one drawn (2026-12-14). It keeps the width of
            // what it draws, so the date's gap stays the lock screen's (a frame with
            // a largest width took all of it and set the text in its middle, 22
            // points further from the date than on the lock screen, until 2026-12-14).
            .modifier(AtMostWide(width: metrics.textRoom))
        }
        .font(.system(size: metrics.fontSize, weight: .regular))
        // The lock screen draws a sign at the small scale, as tall as a capital, and
        // leaves its own gap after it (measured 2026-12-14).
        .imageScale(.small)
        .labelStyle(InlineSignLabelStyle(gap: metrics.signGap))
        .frame(width: InlinePreviewCard.lineWidth, height: 28, alignment: .center)
        .animation(reduceMotion ? nil : PreviewMotion.swap, value: face)
        .onChange(of: look) { _, new in
            change.move(
                to: new,
                animated: !reduceMotion,
                restyles: new.restyles(from: change.shown)
            ) { old, new in
                PreviewLines.inlineLoses(old: self.face(old), new: self.face(new))
            }
        }
    }
}

/// A label as the lock screen's line above the clock draws one: the sign, then the text,
/// `gap` points apart, on one baseline.
struct InlineSignLabelStyle: LabelStyle {
    let gap: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: gap) {
            configuration.icon
            configuration.title
        }
    }
}

/// Offers its content at most `width`, and is as wide as the content then is: unlike a
/// frame with a largest width, it never grows to that width around something narrower.
struct AtMostWide: ViewModifier {
    let width: CGFloat

    func body(content: Content) -> some View {
        AtMostWideLayout(width: width) { content }
    }
}

private struct AtMostWideLayout: Layout {
    let width: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let child = subviews.first else { return .zero }
        return child.sizeThatFits(
            ProposedViewSize(width: min(proposal.width ?? width, width), height: proposal.height)
        )
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        subviews.first?.place(
            at: bounds.origin,
            proposal: ProposedViewSize(width: bounds.width, height: bounds.height)
        )
    }
}
