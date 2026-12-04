import SwiftUI
import UIKit

/// One destination's trains: the column names fixed on top, the days stacked in a card
/// below. The rows come from `TrainListCache`, worked out off the main thread.
struct TrainListPage: View {
    let origin: Station
    let target: Station
    let isSelected: Bool
    let now: Date
    let arrivals: [RealtimeArrival]
    let dayTypes: DayTypeLog
    /// The line is suspended or has no live trains: scheduled rows are greyed.
    var dimsScheduled = false
    /// The train whose stops were opened last, when it is in this list: its row is marked.
    var chosenID: Double?
    /// Goes up when the stops sheet is closed: the marked row is then brought into view
    /// if it is not in view already.
    var reveals = 0
    let onSelectTrain: (TrainTime, [TrainTime]) -> Void
    /// Called with the day at the top of the list and whether it has been scrolled on.
    let onHeader: (TrainListHeader) -> Void
    let onRefresh: () async -> Void

    @Environment(\.openURL) private var openURL

    @EnvironmentObject private var model: AppModel
    @State private var list: TrainList?
    @State private var topID: Double?
    /// Goes up each time the list is moved from here, so the rows take the new position.
    @State private var moves = 0
    /// How many times a tap to hide each column has been turned down. Each one is a shake.
    @State private var refusals: [Station: Int] = [:]
    @ScaledMetric(relativeTo: .subheadline) private var columnWidth: CGFloat = 76
    /// Where the list stands on screen, as its scroll view last said.
    @State private var window = ListWindowBox()

    /// How the tab draws its lists.
    private var look: TrainsLook { model.trainsLook }

    /// What the tab's header should show, while this is the list on screen.
    private var header: TrainListHeader? {
        guard isSelected, let list, let day = list.day(containing: topID) else { return nil }
        return TrainListHeader(title: day.title, isAhead: list.isAhead(top: topID, now: now), day: day.id, note: day.note)
    }

    /// What the rows are built from; a change rebuilds them.
    private struct BuildKey: Hashable {
        var origin: Station
        var target: Station
        var favorites: [Station]
        var imported: Date?
        var minute: Int
        var arrivalCount: Int
        var firstArrival: Date?
        var issueIDs: [String]
    }

    private var buildKey: BuildKey {
        BuildKey(origin: origin, target: target, favorites: model.columnStops,
                 imported: model.schedule?.importedAt,
                 minute: Int(now.timeIntervalSince1970 / 60),
                 arrivalCount: arrivals.count,
                 firstArrival: arrivals.first?.arrival,
                 issueIDs: model.issues.active.map(\.id))
    }

    var body: some View {
        GeometryReader { proxy in
            if let list {
                // The departure column plus as many arrival columns as fit, always keeping
                // the destination (the last one).
                // A hidden destination column is simply not drawn; hidden favorites are
                // already left out of the list's columns.
                let hidesTarget = model.hiddenColumns.contains(target)
                let visible = hidesTarget ? Array(list.columns.dropLast()) : list.columns
                // The page is the screen's width: a margin each side, then the card's own.
                let fit = max(1, Int((proxy.size.width - 2 * look.margin - look.leading - look.trailing) / columnWidth) - 1)
                let skipped = max(0, visible.count - fit)

                VStack(spacing: 0) {
                    // Equatable: scrolling changes `topID` many times a second, and the
                    // rows must not be laid out again for that.
                    TrainRows(list: list, origin: origin, target: target, look: look, skipped: skipped, hidesTarget: hidesTarget, moves: moves,
                              showsPeriod: model.showsPeriod, hasHiddenColumns: !model.hiddenColumns.isEmpty, dimsScheduled: dimsScheduled,
                              chosenID: chosenID, topID: $topID, window: window,
                              onSelectTrain: { onSelectTrain($0, list.trains) },
                              onMenu: handle,
                              onSettle: { if isSelected { model.listAnchor = TrainList.time(of: $0) } },
                              onRefresh: onRefresh)
                        .equatable()
                        // The column names are pinned right under the tab's header, one
                        // bar with it: scrolled, the trains and the card they are on go
                        // up under the names, the tabs, the date and the status bar, and
                        // show through the header's fade.
                        .underGlassHeader {
                            columnNames(columns: Array(visible.dropFirst(skipped)), canHide: AppModel.canHideColumn(visible: visible.count))
                        }
                }
            } else {
                ProgressView("Loading trains")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        // Said here as well as on the tab's page (`ContentView.page`): from there it did
        // not reach these rows, which stayed in the accessibility tree, at their places
        // on screen, while another tab was showing (seen in a UI test's element tree,
        // 2026-12-04, and the same on the build before).
        .accessibilityHidden(model.tab != .trains)
        .onChange(of: header, initial: true) { _, header in
            if let header { onHeader(header) }
        }
        .task(id: buildKey) {
            guard let schedule = model.schedule else { return }
            let isFirst = list == nil
            let built = await model.trainLists.list(schedule: schedule, origin: origin, target: target, favorites: model.columnStops,
                                                    arrivals: arrivals, issues: model.issues.active, dayTypes: dayTypes, now: now)
            guard !Task.isCancelled else { return }
            // Live times arriving change which rows there are. A list resting at the
            // present stays at the present, and one whose top row has gone takes the row
            // that stands where it was; otherwise the next train could end up above the
            // top of the list and the header would say it had been scrolled past.
            let restedAtNow = list.map { $0.rowID(for: now) == topID } ?? false
            list = built
            if isFirst {
                move(to: model.listAnchor, in: built)
            } else if restedAtNow {
                if built.rowID(for: now) != topID { move(to: now, in: built) }
            } else if let top = topID, !built.hasRow(top), !(look.groupsByHour && built.hasSlot(top, byHour: true)) {
                move(to: Date(timeIntervalSince1970: top), in: built)
            }
        }
        .onChange(of: model.listAnchor) { _, anchor in
            if !isSelected { move(to: anchor, in: list) }
        }
        .onChange(of: model.jumpCount) {
            move(to: model.listAnchor, in: list, animated: isSelected)
        }
        .onChange(of: reveals) {
            if isSelected { revealChosen() }
        }
    }

    /// The stops sheet was closed: the marked train's row is brought into view if it is
    /// under the header, its fade, the column names or the tab bar, or off screen. In
    /// view already, nothing moves (`ListWindow.reveal`).
    private func revealChosen() {
        guard let list, let chosenID else { return }
        let slots = list.slots(byHour: look.groupsByHour)
        guard let index = slots.firstIndex(where: { slot in
            if case .train(let train, _, _, _) = slot.kind { return TrainChoice.key(train) == chosenID }
            return false
        }),
              let top = window.window.reveal(index: index, rowHeight: window.rowHeight), slots.indices.contains(top) else { return }
        withAnimation(UIAccessibility.isReduceMotionEnabled ? nil : Theme.Motion.scroll) {
            topID = slots[top].id
            moves += 1
        }
    }

    /// Puts the first train at or after `time` at the top. The list on screen scrolls
    /// there; the others just take the position.
    private func move(to time: Date, in list: TrainList?, animated: Bool = false) {
        guard let id = list?.rowID(for: time) else { return }
        withAnimation(animated && !UIAccessibility.isReduceMotionEnabled ? Theme.Motion.scroll : nil) {
            topID = id
            moves += 1
        }
    }

    /// Hides a stop's column, unless that would leave your station's column on its own:
    /// one column of times says where a train leaves and nothing about where it gets to.
    private func hide(_ stop: Station) {
        let hidesTarget = model.hiddenColumns.contains(target)
        let visible = (list?.columns.count ?? 0) - (hidesTarget ? 1 : 0)
        if AppModel.canHideColumn(visible: visible) {
            model.hiddenColumns.insert(stop)
        } else {
            refuse(stop)
        }
    }

    /// The name shakes and the phone gives its error tap: this column is not going anywhere.
    private func refuse(_ stop: Station) {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
        withMotion(Theme.Motion.shake) { refusals[stop, default: 0] += 1 }
    }

    /// What a row's long-press menu asked for.
    private func handle(_ action: TrainRowAction) {
        switch action {
        case .hideColumn(let stop): hide(stop)
        case .unfavorite(let stop): model.toggleFavorite(stop)
        case .showHiddenColumns: model.hiddenColumns = []
        case .togglePeriod: model.showsPeriod.toggle()
        case .editFavorites: model.editFavorites()
        case .report(let train):
            if let url = reportURL(train) { openURL(url) }
        }
    }

    /// An email to the developer, filled in with which train it is about.
    private func reportURL(_ train: TrainTime) -> URL? {
        let when = "\(PathFormat.dayWithYear(train.time)) \(CompactTimes.clockWithPeriod(train.time))"
        return AppInfo.email(
            subject: "\(AppInfo.name): wrong time, \(origin.name) to \(target.name)",
            body: "What was wrong:\n",
            details: [
                "Train: \(when) from \(origin.name) to \(target.name)\(train.isLive ? " (live time)" : "")",
                "Schedule: \(model.schedule?.feedVersion ?? "unknown")",
            ]
        )
    }

    /// The widest a time gets, for sizing the columns.
    private var sampleTime: String { TrainColumn<Text>.sampleTime(showsPeriod: model.showsPeriod) }

    /// Columns hidden with a tap on their name that this list would otherwise show.
    private var hiddenStops: [Station] {
        guard !model.hiddenColumns.isEmpty, let schedule = model.schedule else { return [] }
        return TrainList.columns(schedule: schedule, origin: origin, target: target, favorites: model.favoriteStops)
            .filter(model.hiddenColumns.contains)
    }

    /// Fixed above the list: the column names as plain text. Tapping a name hides that
    /// stop's column; the hidden ones wait in a line above, and a tap brings one back.
    /// The first column, your own station, always stays. The date is in the tab's header
    /// (`TrainsView`).
    private func columnNames(columns: [Station], canHide: Bool) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            let hidden = hiddenStops
            if !hidden.isEmpty {
                HStack(spacing: 6) {
                    Label("Hidden", systemImage: "eye.slash")
                    ForEach(hidden) { stop in
                        Button {
                            withMotion(Theme.Motion.several) { _ = model.hiddenColumns.remove(stop) }
                        } label: {
                            Text(stop.shortName)
                                .strikethrough()
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(Color(.tertiarySystemFill), in: .capsule)
                                .contentShape(.capsule)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Show the \(stop.name) column")
                        .accessibilityIdentifier("showColumn-\(stop.rawValue)")
                    }
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.top, 4)
            }
            HStack(spacing: 0) {
                TrainColumn(header: origin.shortName, sample: sampleTime, place: .first, font: look.firstTimeFont) {
                    Text(origin.shortName)
                        .padding(.vertical, 6)
                }
                ForEach(columns) { stop in
                    Spacer(minLength: 4)
                    TrainColumn(header: stop.shortName, sample: sampleTime, place: stop == columns.last ? .last : .middle, font: look.timeFont) {
                        Button {
                            if canHide {
                                withMotion(Theme.Motion.several) { _ = model.hiddenColumns.insert(stop) }
                            } else {
                                refuse(stop)
                            }
                        } label: {
                            Text(stop.shortName)
                                .padding(.vertical, 6)
                                .contentShape(.rect)
                                .modifier(Shake(shakes: CGFloat(refusals[stop, default: 0])))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(stop.name)
                        .accessibilityHint(canHide ? "Hides this column" : "The last column next to your station always shows")
                        .accessibilityIdentifier("column-\(stop.rawValue)")
                    }
                }
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        // The page's margin, then the row's own: the names stand over the rows' times,
        // whichever look the rows are drawn in.
        .padding(.leading, look.margin + look.leading)
        .padding(.trailing, look.margin + look.trailing)
        .padding(.top, 2)
    }
}

/// What the Trains header shows for the list on screen.
struct TrainListHeader: Equatable {
    /// "Today · Sun, Nov 22"
    var title: String
    /// Scrolled on past the next train: the station title makes way for the date.
    var isAhead: Bool
    /// `yyyymmdd` of that day.
    var day: Int
    /// A holiday or learned-timetable warning about it, shown as a banner.
    var note: String?
}

/// What a train row's long-press menu can ask for.
enum TrainRowAction {
    case hideColumn(Station)
    case unfavorite(Station)
    case showHiddenColumns
    case togglePeriod
    case editFavorites
    case report(TrainTime)
}

/// One time in a train row. When the train is late, the timetable time is struck through
/// and the live time sits under it in yellow; `inline`, in a look whose rows have one line
/// for it, the struck time stands before the live one instead.
struct TrainTimeText: View {
    /// The time the train is now due.
    let time: Date
    /// How far behind the timetable that is. Zero for on time.
    let lateBy: TimeInterval
    let clock: (Date) -> String
    /// Every time in a row is set the same, whichever column it is in: semibold, in the
    /// primary color (the owner, 2026-12-03; until then only the first column was).
    static let font: Font = .body.weight(.semibold)
    /// In the last column, which is set against the right edge.
    var isTrailing = false
    /// The look's own font for a time.
    var font: Font = TrainTimeText.font
    var inline = false

    var body: some View {
        if lateBy > 0, inline {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(clock(time.addingTimeInterval(-lateBy)))
                    .font(.caption)
                    .strikethrough()
                    .foregroundStyle(.secondary)
                Text(clock(time))
                    .font(font)
                    .foregroundStyle(.yellow)
            }
            .fixedSize()
        } else if lateBy > 0 {
            VStack(alignment: isTrailing ? .trailing : .leading, spacing: 0) {
                Text(clock(time.addingTimeInterval(-lateBy)))
                    .font(.subheadline)
                    .strikethrough()
                    .foregroundStyle(.secondary)
                Text(clock(time))
                    .font(font)
                    .foregroundStyle(.yellow)
            }
        } else {
            Text(clock(time))
                .font(font)
                .foregroundStyle(.primary)
        }
    }
}

/// One column of the train list, in the header and in every row. Each is exactly as wide
/// as the widest thing it can hold, so the header and the rows line up, and the space left
/// over is shared equally between the columns however many there are.
struct TrainColumn<Content: View>: View {
    enum Place { case first, middle, last }

    /// The column's name in the header.
    let header: String
    /// The widest time a row can show.
    let sample: String
    let place: Place
    /// The font of the times in this column, which sets its width.
    var font: Font = TrainTimeText.font
    /// What is in the column may be wider than the column (a late train's two times
    /// side by side): it then runs over into the room beside it instead of widening it.
    var overflows = false
    @ViewBuilder let content: Content

    private var alignment: Alignment {
        switch place {
        case .first: return .topLeading
        case .middle: return .top
        case .last: return .topTrailing
        }
    }

    private var overflowAlignment: Alignment {
        switch place {
        case .first: return .leading
        case .middle: return .center
        case .last: return .trailing
        }
    }

    var body: some View {
        if overflows {
            sizing.overlay(alignment: overflowAlignment) { content.fixedSize() }
        } else {
            ZStack(alignment: alignment) {
                sizing
                content
            }
        }
    }

    /// Never seen: these only give the column its width.
    private var sizing: some View {
        ZStack {
            Text(header)
                .font(.footnote.weight(.semibold))
            Text(sample)
                .font(font)
                .monospacedDigit()
        }
        .lineLimit(1)
        .hidden()
        .accessibilityHidden(true)
    }

    /// "10:00 PM", or "10:00" without the period: no time is wider.
    static func sampleTime(showsPeriod: Bool) -> String {
        // 10:00 PM in New York.
        let late = Date(timeIntervalSinceReferenceDate: 3 * 60 * 60)
        return showsPeriod ? CompactTimes.clockWithPeriod(late) : CompactTimes.clock(late)
    }
}
