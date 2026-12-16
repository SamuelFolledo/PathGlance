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
    /// The line is suspended or has no live trains: scheduled rows are greyed. The
    /// station itself is closed: the live ones too (`TrainDim`).
    var dimsScheduled = TrainDim.none
    /// The train whose stops were opened last, when it is in this list: its row is marked.
    var chosenID: Double?
    /// Goes up each time the stops sheet opens on a train or turns to another: the
    /// marked train's row then goes to the top of the list, under the column names.
    var leads = 0
    let onSelectTrain: (TrainTime, [TrainTime]) -> Void
    /// Called with the day at the top of the list and whether it has been scrolled on.
    let onHeader: (TrainListHeader) -> Void
    /// Called, while this is the list on screen, with whether the way back to the next
    /// train is offered where it stands (`BackToTop`).
    var onAway: (Bool) -> Void = { _ in }
    /// How much of the list's bottom the tab bar lies over: the list runs on under it.
    var bottomCover: CGFloat = 0
    let onRefresh: () async -> Void

    @Environment(\.openURL) private var openURL

    @EnvironmentObject private var model: AppModel
    /// The page is as wide as the screen; the columns are fitted inside its sides.
    @Environment(\.pageSides) private var sides
    @State private var list: TrainList?
    @State private var topID: Double?
    /// Whether the list stands far enough from the next train for the way back to be
    /// offered, as its rows last said.
    /// `nil` until its rows have said: a list just built has no word on it yet, and
    /// saying "no" meanwhile took the button away and brought it back from the side at
    /// every change of station (the owner, 2026-12-11).
    @State private var isAway: Bool?
    /// The last move of the list asked for from here, for the rows to carry out.
    @State private var place = ListMove()
    /// How many times a tap to hide each column has been turned down. Each one is a shake.
    @State private var refusals: [Station: Int] = [:]
    @ScaledMetric(relativeTo: .subheadline) private var columnWidth: CGFloat = 76
    /// Where the list stands on screen, as its scroll view last said.
    @State private var window = ListWindowBox()

    /// What this list has put off while it was not on screen.
    @State private var standby = ListStandbyBox()
    /// The page is on screen, wholly or in part: its tab is showing or being swiped to.
    @State private var isOnScreen = false

    /// On screen, or the tab chosen: the list is kept up to date. Otherwise it waits.
    private var isActive: Bool { isSelected || isOnScreen }

    /// How this list is drawn: the tab's look, which a list that is not on screen takes
    /// when it comes on screen (`ListStandby`).
    private var look: TrainsLook {
        standby.value.look(wanted: model.trainsLook, isActive: isActive)
    }

    /// What the tab's header should show, while this is the list on screen.
    private var header: TrainListHeader? {
        guard isSelected else { return nil }
        return list?.header(top: topID, now: now)
    }

    /// What the tab is told about the way back, while this is the list on screen.
    private var away: Bool? {
        isSelected && list != nil ? isAway : nil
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
        BuildKey(
            origin: origin,
            target: target,
            favorites: model.columnStops,
            imported: model.schedule?.importedAt,
            minute: Int(now.timeIntervalSince1970 / 60),
            arrivalCount: arrivals.count,
            firstArrival: arrivals.first?.arrival,
            issueIDs: model.openIssues.map(\.id)
        )
    }

    var body: some View {
        GeometryReader { proxy in
            if let list {
                // The departure column plus as many arrival columns as fit, always keeping
                // the destination (the last one).
                // A hidden destination column is simply not drawn; hidden favorites are
                // already left out of the list's columns.
                let fit = ColumnFit(
                    columns: list.columns,
                    hidesTarget: model.hiddenColumns.contains(target),
                    width: sides.inner(proxy.size.width),
                    look: look,
                    columnWidth: columnWidth
                )

                VStack(spacing: 0) {
                    // Equatable: scrolling changes `topID` many times a second, and the
                    // rows must not be laid out again for that.
                    TrainRows(
                        list: list,
                        origin: origin,
                        target: target,
                        look: look,
                        skipped: fit.skipped,
                        hidesTarget: fit.hidesTarget,
                        move: place,
                        showsPeriod: model.showsPeriod,
                        hasHiddenColumns: !model.hiddenColumns.isEmpty,
                        dimsScheduled: dimsScheduled,
                        chosenID: chosenID,
                        topID: $topID,
                        isAway: $isAway,
                        settles: isSelected,
                        bottomCover: bottomCover,
                        window: window,
                        onSelectTrain: { onSelectTrain($0, list.trains) },
                        onMenu: handle,
                        onSettle: { model.listAnchor = TrainList.time(of: $0) },
                        onRefresh: onRefresh
                    )
                    .equatable()
                    // The column names are pinned right under the tab's header, one
                    // bar with it: scrolled, the trains and the card they are on go
                    // up under the names, the tabs, the date and the status bar, and
                    // show through the header's fade.
                    .underGlassHeader {
                        columnNames(columns: fit.shown, canHide: fit.canHide)
                    }
                    // The list's end rests the top padding above the tab bar, or above
                    // whatever stands highest at the bottom (`BottomRoom`).
                    .bottomRoom()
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
        // A debug hook for pictures: the next train's stops, on the list showing.
        .onChange(of: model.stopsRequests) {
            if isSelected, let list, let next = list.trains.first(
                where: { $0.time > now }
            ) ?? list.trains.first {
                onSelectTrain(next, list.trains)
            }
        }
        .onChange(of: header, initial: true) { old, header in
            if let header {
                if old?.day != header.day { ListAimLog.note(
                    "header day \(old?.day ?? 0)->\(header.day) ahead=\(header.isAhead) top=\(topID ?? -1) offset=\(window.window.offset)"
                ) }
                onHeader(header)
            }
        }
        .onChange(of: away, initial: true) { _, away in
            if let away { onAway(away) }
        }
        .task(id: buildKey) {
            guard let schedule = model.schedule else { return }
            let old = list
            let built = await model.trainLists.list(
                schedule: schedule,
                origin: origin,
                target: target,
                favorites: model.columnStops,
                arrivals: arrivals,
                issues: model.openIssues,
                dayTypes: dayTypes,
                now: now
            )
            guard !Task.isCancelled else { return }
            // Live times arriving change which rows there are: where the list then has
            // to go is `TrainList.move`.
            list = built
            if let time = TrainList.move(
                from: old,
                to: built,
                top: topID,
                anchor: model.listAnchor,
                now: now,
                byHour: look.groupsByHour
            ) {
                move(to: time, in: built, reason: "rebuilt")
            }
        }
        .onAppear {
            isOnScreen = true
            catchUp()
        }
        .onDisappear { isOnScreen = false }
        .onChange(of: isSelected) { _, selected in
            if selected { catchUp() }
        }
        .onChange(of: model.listAnchor) { _, anchor in
            // The list on screen was scrolled: the others follow it, each when it is seen.
            if !isSelected, standby.value.moved(isActive: isActive) { move(
                to: anchor,
                in: list,
                reason: "followed the list on screen"
            ) }
        }
        .onChange(of: model.jumpCount) {
            if standby.value.moved(isActive: isActive) { move(
                to: model.listAnchor,
                in: list,
                animated: isSelected,
                reason: "jump"
            ) }
        }
        .onChange(of: leads) {
            if isSelected { leadChosen() }
        }
    }

    /// The list came on screen: it goes to where the lists were moved while it was away.
    private func catchUp() {
        if standby.value.cameOnScreen() { move(
            to: model.listAnchor,
            in: list,
            reason: "came on screen"
        ) }
    }

    /// The stops sheet shows the marked train: its row goes to the top of the list,
    /// right under the column names, where it shows above the sheet. On its way there
    /// the list scrolls; with Reduce Motion it is put there.
    private func leadChosen() {
        guard let top = list?.lead(chosen: chosenID, byHour: look.groupsByHour) else { return }
        topID = top
        place = place.next(to: top, animated: !UIAccessibility.isReduceMotionEnabled)
    }

    /// Puts the first train at or after `time` at the top. The list on screen scrolls
    /// there; the others just take the position.
    private func move(
        to time: Date,
        in list: TrainList?,
        animated: Bool = false,
        reason: String
    ) {
        guard let id = list?.rowID(for: time) else { return }
        ListAimLog.note(
            "page move (\(reason)) \(target.rawValue) to \(time) from topID=\(topID ?? -1) selected=\(isSelected)",
            window: window.window,
            frame: ListFrame(count: 0, rowHeight: window.rowHeight),
            home: nil
        )
        topID = id
        place = place.next(to: id, animated: animated && !UIAccessibility.isReduceMotionEnabled)
    }

    /// Hides a stop's column, unless that would leave your station's column on its own:
    /// one column of times says where a train leaves and nothing about where it gets to.
    private func hide(_ stop: Station) {
        if ColumnFit.canHide(
            columns: list?.columns.count ?? 0,
            hidesTarget: model.hiddenColumns.contains(target)
        ) {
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
        let report = TrainRowWords.report(
            train: train,
            origin: origin,
            target: target,
            feedVersion: model.schedule?.feedVersion
        )
        return AppInfo.email(
            subject: report.subject,
            body: "What was wrong:\n",
            details: report.details
        )
    }

    /// The widest a time gets, for sizing the columns.
    private var sampleTime: String { TrainList.sampleTime(showsPeriod: model.showsPeriod) }

    /// Columns hidden with a tap on their name that this list would otherwise show.
    private var hiddenStops: [Station] {
        TrainList.hiddenColumns(
            schedule: model.schedule,
            origin: origin,
            target: target,
            favorites: model.favoriteStops,
            hidden: model.hiddenColumns
        )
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
                            withMotion(
                                Theme.Motion.several
                            ) { _ = model.hiddenColumns.remove(stop) }
                        } label: {
                            Text(stop.shortName)
                                .strikethrough()
                                .padding(.horizontal, Theme.Spacing.tagSide)
                                .padding(.vertical, Theme.Spacing.xs)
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
                .padding(.top, Theme.Spacing.xs)
            }
            HStack(spacing: 0) {
                TrainColumn(
                    header: origin.shortName,
                    sample: sampleTime,
                    place: .first,
                    font: look.firstTimeFont
                ) {
                    Text(origin.shortName)
                        .padding(.vertical, Theme.Spacing.tight)
                }
                ForEach(columns) { stop in
                    Spacer(minLength: 4)
                    TrainColumn(
                        header: stop.shortName,
                        sample: sampleTime,
                        place: stop == columns.last ? .last : .middle,
                        font: look.timeFont
                    ) {
                        Button {
                            if canHide {
                                withMotion(
                                    Theme.Motion.several
                                ) { _ = model.hiddenColumns.insert(stop) }
                            } else {
                                refuse(stop)
                            }
                        } label: {
                            Text(stop.shortName)
                                .padding(.vertical, Theme.Spacing.tight)
                                .contentShape(.rect)
                                .modifier(Shake(shakes: CGFloat(refusals[stop, default: 0])))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(stop.name)
                        .accessibilityHint(
                            canHide ? "Hides this column" : "The last column next to your station always shows"
                        )
                        .accessibilityIdentifier("column-\(stop.rawValue)")
                    }
                }
            }
            .font(.footnote.weight(.semibold))
            // The primary label colour, white in dark and black in light, in every look:
            // readable over what passes under the header (the owner, 2026-12-13: "make the
            // column's title white instead of gray"). Secondary grey until then.
            .foregroundStyle(.primary)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        // The page's margin, then the row's own: the names stand over the rows' times,
        // whichever look the rows are drawn in.
        .padding(.leading, look.margin + look.leading)
        .padding(.trailing, look.margin + look.trailing)
        .padding(.top, Theme.Spacing.xxs)
    }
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
        let scheduled = TrainStops.scheduled(time, lateBy: lateBy)
        if let scheduled, inline {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(clock(scheduled))
                    .font(.caption)
                    .strikethrough()
                    .foregroundStyle(.secondary)
                Text(clock(time))
                    .font(font)
                    .foregroundStyle(.yellow)
            }
            .fixedSize()
        } else if let scheduled {
            VStack(alignment: isTrailing ? .trailing : .leading, spacing: 0) {
                Text(clock(scheduled))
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
}
