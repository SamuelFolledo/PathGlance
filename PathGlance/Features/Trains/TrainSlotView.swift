import SwiftUI

/// One block of a train list's children, as `ListFrame.pieces` cuts the list up. Its height
/// is said outright by the list, so nothing about where the list lies is a guess.
///
/// **A plain stack**: all of its rows are made, and the blocks are small (`ListFrame.step`)
/// with a small margin (`ListFrame.marginHeight`), so few more rows are made than a lazy
/// stack made (2026-12-15). Until then each block was a lazy stack of 20, and on its side,
/// scrolling on, each time the block at the top of what is drawn left, the scroll view
/// put the list back by the margin and a row: the owner's jump past today's last trains,
/// held by `TrainLookCostTests.steppingOnOnItsSideNeverFallsBackWhenABlockLeavesTheTop`.
struct TrainBlock: View, Equatable {
    let slots: ArraySlice<TrainList.Slot>
    /// The list's `version`: the same block of the same list has the same rows.
    let version: UUID
    let columns: [Station]
    let now: Date
    let origin: Station
    let target: Station
    let look: TrainsLook
    let rowHeight: CGFloat
    let skipped: Int
    let hidesTarget: Bool
    let showsPeriod: Bool
    let hasHiddenColumns: Bool
    let dimsScheduled: TrainDim
    let chosenID: Double?
    /// The ids of the list's first and last children, which carry the card's corners.
    let first: Double?
    let last: Double?
    /// The ids of the children that end a card, and that start one, where a new date
    /// starts (`TrainsLook.sectionEdges`). Worked out from the slots and the look, which
    /// the comparison below already holds.
    var sectionEnds: Set<Double> = []
    var sectionStarts: Set<Double> = []
    /// The Timeline look's rail beside each of `slots`, at the same indices; empty in
    /// other looks. Worked out from the slots and the look, like the edges.
    var rails: ArraySlice<TimelineRail> = []
    let onSelectTrain: (TrainTime) -> Void
    let onMenu: (TrainRowAction) -> Void

    static func == (lhs: TrainBlock, rhs: TrainBlock) -> Bool {
        lhs.version == rhs.version && lhs.slots.startIndex == rhs.slots.startIndex && lhs.slots.endIndex == rhs.slots.endIndex
            && lhs.look == rhs.look && lhs.rowHeight == rhs.rowHeight && lhs.skipped == rhs.skipped && lhs.hidesTarget == rhs.hidesTarget
            && lhs.showsPeriod == rhs.showsPeriod && lhs.hasHiddenColumns == rhs.hasHiddenColumns && lhs.dimsScheduled == rhs.dimsScheduled
            && lhs.chosenID == rhs.chosenID && lhs.origin == rhs.origin && lhs.target == rhs.target
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(slots) { slot in
                // Equatable as well: a new mark changes two rows, not every row.
                TrainSlotView(
                    slot: slot,
                    columns: columns,
                    now: now,
                    origin: origin,
                    target: target,
                    look: look,
                    rowHeight: rowHeight,
                    skipped: skipped,
                    hidesTarget: hidesTarget,
                    showsPeriod: showsPeriod,
                    hasHiddenColumns: hasHiddenColumns,
                    dimsScheduled: dimsScheduled,
                    chosenID: chosenID,
                    isFirst: slot.id == first || sectionStarts.contains(slot.id),
                    isLast: slot.id == last || sectionEnds.contains(slot.id),
                    onSelectTrain: onSelectTrain,
                    onMenu: onMenu
                )
                .equatable()
            }
        }
        // The Timeline look's rail, one drawing for the whole block over the rows'
        // leading margin, where nothing else stands (2026-12-14: drawn row by row it
        // made the Timeline the one look that lagged when scrolled).
        .overlay(alignment: .topLeading) {
            if look == .timeline, rails.count == slots.count {
                RailColumn(
                    stops: railStops,
                    rowHeight: rowHeight,
                    cutout: Color(.secondarySystemGroupedBackground)
                )
                .frame(width: TrainBlock.railWidth, height: rowHeight * CGFloat(slots.count))
                .padding(.leading, TrainBlock.railX - TrainBlock.railWidth / 2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, look.margin)
                .insidePageSides()
                .allowsHitTesting(false)
            }
        }
    }

    // MARK: The timeline's rail

    /// Where the rail runs, from a row's leading edge, and how wide its drawing is.
    private static let railX: CGFloat = 17
    private static let railWidth: CGFloat = 14

    /// The Timeline look's rail beside each row of the block: a line down the left in
    /// the colour of the train's line, half and half for the combined service, with a
    /// mark where a train is. A train still to come is a ring in the line's colour (two
    /// halves for the combined service); a live train is a filled dot, green or yellow
    /// when late (it is the live dot: filled is live, a ring is the schedule); one that
    /// has left is a small grey dot, and its stretch of rail is dimmed with the row.
    /// Where the rail runs, and in which colours above and below a row's middle, is
    /// `TimelineRail`'s to say: it starts at a day's first train and stops at its last,
    /// and a route note's upper half keeps the service before it (2026-12-14).
    private var railStops: [RailColumn.Stop] {
        zip(slots, rails).map { slot, rail in
            var stop = RailColumn.Stop(
                above: rail.above.map { TrainBlock.colors($0) },
                below: rail.below.map { TrainBlock.colors($0) }
            )
            if case .train(let train, _, _, _) = slot.kind {
                switch TrainRowWords.railMark(train: train, isPast: slot.isPast) {
                case .live(let isLate): stop.mark = .dot(
                    isLate ? .yellow : .green,
                    diameter: 12,
                    border: 2
                )
                case .past: stop.mark = .dot(Color(.systemGray2), diameter: 8, border: 1)
                case .upcoming: stop.mark = .ring(
                    TrainBlock.colors(slot.lines),
                    diameter: 13,
                    lineWidth: 2.5
                )
                }
                if TrainRowWords.isDimmed(
                    isPast: slot.isPast,
                    dims: dimsScheduled,
                    isLive: train.isLive
                ) { stop.opacity = 0.45 }
            }
            return stop
        }
    }

    /// A service's colours on the rail; grey for one with no line known.
    private static func colors(_ lines: [PathLine]) -> [Color] {
        lines.isEmpty ? [Color(.systemGray3)] : lines.map(\.color)
    }
}

/// One child of a train list, in the look chosen for the tab: a day's heading, an hour's,
/// a route note or a train, at the look's one height, with its stretch of the card behind
/// it. Drawn again only when something it shows has changed: the list hands the stack
/// other children as it scrolls (`ListFrame`), and the ones that stay are left alone.
struct TrainSlotView: View, Equatable {
    let slot: TrainList.Slot
    /// The list's columns: the favorite stops on the way, then the destination.
    let columns: [Station]
    /// The moment the list was built for: waits are counted from it.
    let now: Date
    let origin: Station
    let target: Station
    let look: TrainsLook
    /// Every child of the list is this high: room for a late train's two lines.
    let rowHeight: CGFloat
    /// Leading columns left out because they do not fit.
    let skipped: Int
    /// The destination's column was hidden with a tap on its name.
    let hidesTarget: Bool
    /// AM and PM after each time.
    let showsPeriod: Bool
    let hasHiddenColumns: Bool
    /// The line is suspended or has no live trains: scheduled rows are greyed.
    let dimsScheduled: TrainDim
    /// The train whose stops were opened last, by its `TrainChoice.key`: its row is marked.
    let chosenID: Double?
    /// The list's first and last children carry the card's rounded corners.
    let isFirst: Bool
    let isLast: Bool
    let onSelectTrain: (TrainTime) -> Void
    let onMenu: (TrainRowAction) -> Void

    /// This child is the marked train.
    private var isChosen: Bool {
        if case .train(let train, _, _, _) = slot.kind { return TrainChoice.key(train) == chosenID }
        return false
    }

    static func == (lhs: TrainSlotView, rhs: TrainSlotView) -> Bool {
        lhs.slot == rhs.slot && lhs.columns == rhs.columns && lhs.now == rhs.now && lhs.origin == rhs.origin && lhs.target == rhs.target
            && lhs.look == rhs.look && lhs.rowHeight == rhs.rowHeight && lhs.skipped == rhs.skipped && lhs.hidesTarget == rhs.hidesTarget
            && lhs.showsPeriod == rhs.showsPeriod && lhs.hasHiddenColumns == rhs.hasHiddenColumns && lhs.dimsScheduled == rhs.dimsScheduled
            && lhs.isChosen == rhs.isChosen && lhs.isFirst == rhs.isFirst && lhs.isLast == rhs.isLast
    }

    private func clock(_ date: Date) -> String {
        showsPeriod ? CompactTimes.clockWithPeriod(date) : CompactTimes.clock(date)
    }

    var body: some View {
        slotView(slot)
            // The card is part of what scrolls: its grey and its rounded top go up under
            // the header with the rows. (Until 2026-12-03 it stood still behind them, and
            // rows that passed its top edge were left on the page's own color.) Each
            // child draws its own stretch of it, and the page's margin with it, so every
            // child is as wide as the list.
            .background(hasCard ? Color(.secondarySystemGroupedBackground) : Color.clear)
            .clipShape(cardPart(isFirst: isFirst, isLast: isLast))
            .padding(.horizontal, look.margin)
            // All of it, the card too, stays inside the page's sides: on its side the
            // card ends where a banner does (for a day, 2026-12-12, it ran on to the
            // screen's edges).
            .insidePageSides()
    }

    /// This child lies on the card: in a look with a card, every child but a day's
    /// heading where the look ends its card at a new date, which stands on the page
    /// between two cards (2026-12-13).
    private var hasCard: Bool {
        guard look.hasCard else { return false }
        if look.endsSectionAtNewDay, case .dayDivider = slot.kind { return false }
        return true
    }

    /// One child's stretch of the card: square, but for the list's first and last
    /// children, and those before and after a new date, which carry a card's rounded corners.
    private func cardPart(isFirst: Bool, isLast: Bool) -> UnevenRoundedRectangle {
        let radius = look.hasCard ? Theme.Radius.card : 0
        return UnevenRoundedRectangle(
            topLeadingRadius: isFirst ? radius : 0,
            bottomLeadingRadius: isLast ? radius : 0,
            bottomTrailingRadius: isLast ? radius : 0,
            topTrailingRadius: isFirst ? radius : 0
        )
    }

    // MARK: Slots

    @ViewBuilder
    private func slotView(_ slot: TrainList.Slot) -> some View {
        switch slot.kind {
        case .dayDivider(let title, let isToday):
            dayDivider(title, isToday: isToday)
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
        case .trainDivider(let name):
            trainDivider(name, lines: slot.lines)
        case .train(let train, let cells, let ride, let route):
            trainRow(
                slot,
                train: train,
                allCells: cells,
                ride: ride,
                route: route
            )
        }
    }

    /// Where one day ends and the next begins: the day's words between two lines, the
    /// same in every look. Words and lines are one colour: the primary label colour,
    /// white in dark and black in light (the owner, 2026-12-14; grey words on separator
    /// lines until then), and today's in the brand color.
    private func dayDivider(_ title: String, isToday: Bool) -> some View {
        let color = isToday ? Theme.Colors.brand : Color.primary
        return rowHigh(alignment: .center) {
            LabelDivider(
                text: title,
                font: .subheadline.weight(.bold),
                textStyle: AnyShapeStyle(color),
                leading: color,
                trailing: color
            )
            .padding(.leading, look.leading)
            .padding(.trailing, look.trailing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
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
            .padding(.bottom, Theme.Spacing.badgeSide)
        }
        .overlay(alignment: .bottom) { Divider().padding(.leading, look.leading) }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    /// Where the route changes: its words between two lines in the colours of the
    /// service that runs from here on. Both colours when trains start running by way
    /// of Hoboken (the line being looked at first, on the left), one colour for both
    /// lines when they go back to one line. The words stay in the primary color: a
    /// line's yellow is not for reading on white.
    private func trainDivider(_ name: String, lines: [PathLine]) -> some View {
        let colors = lines.map(\.color)
        return rowHigh(alignment: .center) {
            LabelDivider(
                text: TrainRowWords.routeNote(name).text,
                textStyle: AnyShapeStyle(.primary),
                leading: colors.first ?? Theme.Colors.brand,
                trailing: colors.last ?? Theme.Colors.brand,
                lineWidth: 2
            )
            .padding(.leading, look.leading)
            .padding(.trailing, look.trailing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(TrainRowWords.routeNote(name).spoken)
    }

    /// Gives `content` exactly the height of a train row. The stack is lazy and guesses
    /// the height of the rows it has not drawn from the ones it has. A shorter heading or
    /// a taller late train among the few on screen changed that guess for the week of
    /// rows above, and when it scrolled away the list was thrown hours back. With every
    /// child the same height the guess is exact.
    private func rowHigh<Content: View>(
        alignment: Alignment,
        @ViewBuilder _ content: () -> Content
    ) -> some View {
        content()
            .frame(maxWidth: .infinity, alignment: alignment)
            .frame(height: rowHeight, alignment: alignment)
    }

    // MARK: A train

    private func trainRow(
        _ slot: TrainList.Slot,
        train: TrainTime,
        allCells: [Date?],
        ride: Int?,
        route: String
    ) -> some View {
        let cells = ColumnFit.shown(allCells, hidesTarget: hidesTarget, skipped: skipped)
        let stops = ColumnFit.shown(columns, hidesTarget: hidesTarget, skipped: skipped)
        let isChosen = isChosen
        let context = TrainRowContext(
            look: look,
            train: train,
            cells: cells,
            stops: stops,
            origin: origin,
            sample: TrainList.sampleTime(showsPeriod: showsPeriod),
            clock: clock,
            wait: slot.isPast ? nil : TrainList.waitChip(until: train.time, now: now),
            ride: ride,
            route: route,
            isChosen: isChosen
        )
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
                // the train's dot on the rail, which the block draws (`TrainBlock`).
                .overlay(alignment: .leading) {
                    if train.isLive, look != .timeline {
                        // Green: a live time, on schedule. Yellow: a live time, running late.
                        StatusDot(color: train.isLate ? .yellow : .green, label: train.liveLabel)
                            .padding(.leading, (look.leading - Theme.Size.dot) / 2)
                    }
                }
                .contentShape(.rect)
                // A train that has gone is still there to look at, a little greyed.
                .opacity(
                    TrainRowWords.isDimmed(
                        isPast: slot.isPast,
                        dims: dimsScheduled,
                        isLive: train.isLive
                    ) ? 0.45 : 1
                )
                .background { rowBackground(isChosen: isChosen) }
                .frame(height: rowHeight)
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) {
            // No line under the last train of a card.
            if look.hasDividers, !(
                isLast && look.endsSectionAtNewDay
            ) { Divider().padding(.leading, look.leading) }
        }
        .contextMenu { menu(train) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            TrainRowWords.spoken(
                train,
                columns: columns,
                cells: allCells,
                isPast: slot.isPast
            )
        )
        .accessibilityHint("Shows every stop")
        .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
    }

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
                        RoundedRectangle(cornerRadius: 16).fill(
                            Theme.Colors.brand.opacity(TrainRows.chosenTint)
                        )
                        RoundedRectangle(cornerRadius: 16).strokeBorder(
                            Theme.Colors.brand.opacity(0.7),
                            lineWidth: 1.5
                        )
                    }
                }
        case .plain:
            if isChosen {
                RoundedRectangle(cornerRadius: 10).fill(
                    Theme.Colors.brand.opacity(TrainRows.chosenTint)
                )
            }
        default:
            if isChosen {
                Theme.Colors.brand.opacity(TrainRows.chosenTint)
            }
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
        let stops = TrainList.menuColumns(columns, target: target)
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
                Label(TrainStops.periodAction(showsPeriod: showsPeriod), systemImage: "clock")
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
}
