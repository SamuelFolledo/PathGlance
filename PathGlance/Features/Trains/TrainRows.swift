import SwiftUI

/// What the list on screen last reported about itself, for working out whether a row is
/// in view (`ListWindow`). A plain box, not view state: it changes with every point
/// scrolled, and nothing is redrawn for it.
final class ListWindowBox {
    var window = ListWindow()
    /// The height of every child of the list, at the text size in use.
    var rowHeight: CGFloat = 44
}

/// The scrolling rows of a train list, in the look chosen for the tab. Redrawn only when
/// the list itself, the look or the marked train changes.
///
/// The list draws `TrainList.slots`: a day's heading, an hour's, a route note or a train,
/// every one at the look's one height. What a look changes is a train's row
/// (`TrainsLook.row`) and what lies behind the rows; the taps, the menu, the marks of a
/// live, late or departed train and the marked row are the same in all of them.
struct TrainRows: View, Equatable {
    let list: TrainList
    let origin: Station
    let target: Station
    let look: TrainsLook
    /// Leading columns left out because they do not fit.
    let skipped: Int
    /// The destination's column was hidden with a tap on its name.
    let hidesTarget: Bool
    /// Changes when the list was moved in code, which must reach the scroll view.
    let moves: Int
    /// AM and PM after each time.
    let showsPeriod: Bool
    let hasHiddenColumns: Bool
    /// The line is suspended or has no live trains: scheduled rows are greyed.
    var dimsScheduled = false
    /// The train whose stops were opened last, by its `TrainChoice.key`: its row is marked.
    var chosenID: Double?
    @Binding var topID: Double?
    let window: ListWindowBox
    let onSelectTrain: (TrainTime) -> Void
    let onMenu: (TrainRowAction) -> Void
    let onSettle: (Double) -> Void
    let onRefresh: () async -> Void

    /// How much the text size scales a row's height, in hundredths.
    @ScaledMetric(relativeTo: .body) private var scale: CGFloat = 100

    /// Every child of the list is this high: room for a late train's two lines.
    private var rowHeight: CGFloat { (look.rowHeight * scale / 100).rounded() }

    static func == (lhs: TrainRows, rhs: TrainRows) -> Bool {
        lhs.list.version == rhs.list.version && lhs.skipped == rhs.skipped && lhs.hidesTarget == rhs.hidesTarget && lhs.moves == rhs.moves
            && lhs.showsPeriod == rhs.showsPeriod && lhs.hasHiddenColumns == rhs.hasHiddenColumns
            && lhs.origin == rhs.origin && lhs.target == rhs.target && lhs.dimsScheduled == rhs.dimsScheduled
            && lhs.look == rhs.look && lhs.chosenID == rhs.chosenID
    }

    private func clock(_ date: Date) -> String {
        showsPeriod ? CompactTimes.clockWithPeriod(date) : CompactTimes.clock(date)
    }

    var body: some View {
        let height = rowHeight
        let slots = list.slots(byHour: look.groupsByHour)
        let first = slots.first?.id, last = slots.last?.id
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(slots) { slot in
                    slotView(slot)
                        // The card is part of what scrolls: its grey and its rounded top
                        // go up under the header with the rows. (Until 2026-12-03 it stood
                        // still behind them, and rows that passed its top edge were left
                        // on the page's own color.) Each child draws its own stretch of
                        // it, and the page's margin with it, so every child is as wide
                        // as the list: a scroll view told to start at a row otherwise
                        // also slid sideways by that margin (seen 2026-12-04, when a
                        // change of look first made the list start afresh at a row).
                        .background(look.hasCard ? Color(.secondarySystemGroupedBackground) : Color.clear)
                        .clipShape(cardPart(isFirst: slot.id == first, isLast: slot.id == last))
                        .padding(.horizontal, look.margin)
                        .id(slot.id)
                }
            }
            .scrollTargetLayout()
        }
        .scrollPosition(id: $topID, anchor: .top)
        // Another look has rows of another height: the list is laid out afresh, at the
        // row it was on.
        .id(look)
        .onScrollPhaseChange { _, phase in
            // Once scrolling settles, the other destinations' lists follow this one.
            if phase == .idle, let topID { onSettle(topID) }
        }
        // Where the list stands, for telling whether the marked row is in view.
        .onScrollGeometryChange(for: ListWindow.self) { geometry in
            ListWindow(offset: geometry.contentOffset.y, height: geometry.containerSize.height,
                       topInset: geometry.contentInsets.top, bottomInset: geometry.contentInsets.bottom)
        } action: { _, new in
            window.window = new
            window.rowHeight = height
        }
        .onAppear { window.rowHeight = height }
        .onChange(of: height) { _, new in window.rowHeight = new }
        .refreshable { await onRefresh() }
    }

    /// One child's stretch of the card: square, but for the list's first and last
    /// children, which carry the card's rounded corners.
    private func cardPart(isFirst: Bool, isLast: Bool) -> UnevenRoundedRectangle {
        let radius = look.hasCard ? Theme.Radius.card : 0
        return UnevenRoundedRectangle(topLeadingRadius: isFirst ? radius : 0, bottomLeadingRadius: isLast ? radius : 0,
                                      bottomTrailingRadius: isLast ? radius : 0, topTrailingRadius: isFirst ? radius : 0)
    }

    // MARK: Slots

    @ViewBuilder
    private func slotView(_ slot: TrainList.Slot) -> some View {
        switch slot.kind {
        case .day(let title, let isToday):
            dayHeading(title, isToday: isToday)
        case .noTrains:
            rowHigh(alignment: .leading) {
                Text("No trains to \(target.name) on this day.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.leading, look.leading)
                    .padding(.trailing, look.trailing)
            }
        case .hour(let title, let trains):
            hourHeading(title, trains: trains)
        case .route(let name):
            routeNote(name)
        case .train(let train, let cells, let ride, let route):
            trainRow(slot, train: train, allCells: cells, ride: ride, route: route)
        }
    }

    /// Where one day ends and the next begins. Today's is in the accent color.
    private func dayHeading(_ title: String, isToday: Bool) -> some View {
        rowHigh(alignment: .bottomLeading) {
            Text(title)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(isToday ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                .lineLimit(1)
                .padding(.leading, look == .timeline ? Theme.Spacing.contentSide : look.leading)
                .padding(.trailing, look.trailing)
                .padding(.bottom, 6)
        }
        .background(look.hasCard ? Color(.tertiarySystemGroupedBackground) : Color.clear)
        .overlay(alignment: .bottom) {
            // With no card and no band, a line under the day's name parts it from its trains.
            if look == .plain { Divider().padding(.leading, look.leading) }
        }
        .accessibilityAddTraits(.isHeader)
    }

    /// "9 AM", with how many trains leave in that hour, over them.
    private func hourHeading(_ title: String, trains: Int) -> some View {
        rowHigh(alignment: .bottom) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.primary)
                Spacer(minLength: Theme.Spacing.sm)
                Text(TrainList.trainCount(trains))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .monospacedDigit()
            .lineLimit(1)
            .padding(.leading, look.leading)
            .padding(.trailing, look.trailing)
            .padding(.bottom, 5)
        }
        .overlay(alignment: .bottom) { Divider().padding(.leading, look.leading) }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    /// Says what the line means: from this train on, the route is another.
    private func routeNote(_ name: String) -> some View {
        rowHigh(alignment: .center) {
            HStack(spacing: Theme.Spacing.sm) {
                Rectangle().fill(.tint).frame(height: 1)
                Text("From here: to \(name)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tint)
                    .fixedSize()
                Rectangle().fill(.tint).frame(height: 1)
            }
            .padding(.leading, look.leading)
            .padding(.trailing, look.trailing)
        }
        .background(alignment: .leading) { rail(dot: nil) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("From here, trains run to \(name)")
    }

    /// Gives `content` exactly the height of a train row. The stack is lazy and guesses
    /// the height of the rows it has not drawn from the ones it has. A shorter heading or
    /// a taller late train among the few on screen changed that guess for the week of
    /// rows above, and when it scrolled away the list was thrown hours back. With every
    /// child the same height the guess is exact.
    private func rowHigh<Content: View>(alignment: Alignment, @ViewBuilder _ content: () -> Content) -> some View {
        content()
            .frame(maxWidth: .infinity, alignment: alignment)
            .frame(height: rowHeight, alignment: alignment)
    }

    // MARK: A train

    private func trainRow(_ slot: TrainList.Slot, train: TrainTime, allCells: [Date?], ride: Int?, route: String) -> some View {
        let cells = Array((hidesTarget ? Array(allCells.dropLast()) : allCells).dropFirst(skipped))
        let stops = Array((hidesTarget ? Array(list.columns.dropLast()) : list.columns).dropFirst(skipped))
        let isChosen = TrainChoice.key(train) == chosenID
        let context = TrainRowContext(look: look, train: train, cells: cells, stops: stops, origin: origin,
                                      sample: TrainColumn<Text>.sampleTime(showsPeriod: showsPeriod), clock: clock,
                                      wait: slot.isPast ? nil : TrainList.waitChip(until: train.time, now: list.now),
                                      ride: ride, route: route, isChosen: isChosen)
        let isCard = look == .cards
        return Button {
            onSelectTrain(train)
        } label: {
            look.row(context)
                .padding(.leading, look.leading)
                .padding(.trailing, look.trailing)
                // One height for every row, late (two lines) or not: see `rowHigh`.
                .frame(height: rowHeight - (isCard ? TrainRows.cardGap : 0))
                // The live dot sits in the margin, level with the middle of the row, so
                // the times line up with the rows that have none. On the timeline it is
                // the train's dot on the rail.
                .overlay(alignment: .leading) {
                    if train.isLive, look != .timeline {
                        // Green: a live time, on schedule. Yellow: a live time, running late.
                        StatusDot(color: train.isLate ? .yellow : .green, label: train.isLate ? "Live, running late" : "Live")
                            .padding(.leading, (look.leading - Theme.Size.dot) / 2)
                    }
                }
                .background(alignment: .leading) { rail(dot: RailDot(train: train, isPast: slot.isPast)) }
                .contentShape(.rect)
                // A train that has gone is still there to look at, a little greyed.
                .opacity(slot.isPast || (dimsScheduled && !train.isLive) ? 0.45 : 1)
                .background { rowBackground(isChosen: isChosen) }
                .frame(height: rowHeight)
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) {
            if look.hasDividers { Divider().padding(.leading, look.leading) }
        }
        .contextMenu { menu(train) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken(train, cells: allCells, isPast: slot.isPast))
        .accessibilityHint("Shows every stop")
        .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
    }

    /// Between two cards of the Cards look.
    static let cardGap: CGFloat = 8
    /// How strong the brand color lies behind the marked row.
    static let chosenTint = 0.2

    /// What lies behind one train: its own card in the Cards look, and the mark of the
    /// train whose stops were opened last: the brand color, quiet, behind the whole row
    /// (edge to edge on a card, a rounded shape where the rows stand on the page).
    @ViewBuilder
    private func rowBackground(isChosen: Bool) -> some View {
        switch look {
        case .cards:
            RoundedRectangle(cornerRadius: 16)
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay {
                    if isChosen {
                        RoundedRectangle(cornerRadius: 16).fill(Theme.Colors.brand.opacity(TrainRows.chosenTint))
                        RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.Colors.brand.opacity(0.7), lineWidth: 1.5)
                    }
                }
        case .plain:
            if isChosen {
                RoundedRectangle(cornerRadius: 10).fill(Theme.Colors.brand.opacity(TrainRows.chosenTint))
            }
        default:
            if isChosen {
                Theme.Colors.brand.opacity(TrainRows.chosenTint)
            }
        }
    }

    // MARK: The timeline's rail

    /// A train's dot on the rail.
    private struct RailDot {
        let train: TrainTime
        let isPast: Bool
    }

    /// Where the rail runs, from a row's leading edge.
    private static let railX: CGFloat = 17

    /// The Timeline look's rail: a line down the left of every row, with a dot where a
    /// train is. Filled green or yellow for a live train (it is the live dot), a ring in
    /// the brand color for one still to come, grey for one that has left.
    @ViewBuilder
    private func rail(dot: RailDot?) -> some View {
        if look == .timeline {
            ZStack {
                Rectangle()
                    .fill(Color(.systemGray3))
                    .frame(width: 2)
                if let dot {
                    if dot.train.isLive {
                        Circle()
                            .fill(dot.train.isLate ? Color.yellow : Color.green)
                            .frame(width: 12, height: 12)
                            .overlay { Circle().strokeBorder(Color(.secondarySystemGroupedBackground), lineWidth: 2) }
                            .accessibilityLabel(dot.train.isLate ? "Live, running late" : "Live")
                    } else if dot.isPast {
                        Circle()
                            .fill(Color(.systemGray3))
                            .frame(width: 8, height: 8)
                    } else {
                        Circle()
                            .fill(Color(.secondarySystemGroupedBackground))
                            .frame(width: 12, height: 12)
                            .overlay { Circle().strokeBorder(Theme.Colors.brand, lineWidth: 2) }
                    }
                }
            }
            .frame(width: 12)
            .frame(maxHeight: .infinity)
            .padding(.leading, TrainRows.railX - 6)
        }
    }

    // MARK: Menu and VoiceOver

    /// The long-press menu: what can be done about this train and about the columns.
    @ViewBuilder
    private func menu(_ train: TrainTime) -> some View {
        Button {
            onSelectTrain(train)
        } label: {
            Label("Show every stop", systemImage: "list.bullet")
        }
        let stops = list.columns.filter { $0 != target }
        if !stops.isEmpty {
            Section("Columns") {
                ForEach(stops) { stop in
                    Button {
                        onMenu(.hideColumn(stop))
                    } label: {
                        Label("Hide \(stop.name)", systemImage: "eye.slash")
                    }
                }
                ForEach(stops) { stop in
                    Button(role: .destructive) {
                        onMenu(.unfavorite(stop))
                    } label: {
                        Label("Unfavorite \(stop.name)", systemImage: "star.slash")
                    }
                }
            }
        }
        Section {
            if hasHiddenColumns {
                Button {
                    onMenu(.showHiddenColumns)
                } label: {
                    Label("Show hidden columns", systemImage: "eye")
                }
            }
            Button {
                onMenu(.togglePeriod)
            } label: {
                Label(showsPeriod ? "Hide AM and PM" : "Show AM and PM", systemImage: "clock")
            }
            Button {
                onMenu(.editFavorites)
            } label: {
                Label("Favorite stops", systemImage: "star")
            }
        }
        Section {
            Button {
                onMenu(.report(train))
            } label: {
                Label("Report a wrong time", systemImage: "envelope")
            }
        }
    }

    private func spoken(_ train: TrainTime, cells: [Date?], isPast: Bool) -> String {
        var parts = [(isPast ? "Departed " : "Departs ") + CompactTimes.clockWithPeriod(train.time)
                     + (train.isLive ? (train.isLate ? ", live, \(train.delayMinutes) minutes late" : ", live") : "")]
        for (stop, arrival) in zip(list.columns, cells) {
            if let arrival { parts.append("\(stop.name) \(CompactTimes.clockWithPeriod(arrival))") }
        }
        return parts.joined(separator: ", ")
    }
}
