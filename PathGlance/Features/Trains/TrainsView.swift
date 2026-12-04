import SwiftUI

/// The home tab. The station is the title with the date as its subtitle, then underline
/// tabs for the destinations with the next train under each name, then the trains, day
/// after day. Scrolled on past the next train, the station title leaves and the date takes
/// its place. Swiping sideways turns to the next destination at the same time of day.
struct TrainsView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var location: LocationService

    @State private var arrivals: [RealtimeArrival] = []
    /// Lines the live feed has nothing for although the schedule has trains due.
    @State private var quietTargets: Set<Station> = []
    @State private var now = Date()
    @State private var dayTypes = DayTypeLog()
    @State private var sheet: Sheet?
    @State private var datePicker: DatePick?
    /// The page the sideways scroll is on.
    @State private var page: Station?
    @State private var showsStations = false
    /// The day at the top of the list on screen, and whether it has been scrolled on.
    @State private var header: TrainListHeader?
    /// The next train to each destination, for the waits on the tabs.
    @State private var nextTrains: [Station: TrainTime] = [:]
    /// The train whose stops were opened last: its row stays marked in the list.
    @State private var chosen: TrainChoice?
    /// Goes up each time a sheet closes: the list then brings the marked row into view
    /// if it is not there already.
    @State private var reveals = 0
    /// The menu of looks, at the header's top right.
    @State private var showsLooks = false

    private enum Sheet: Identifiable {
        /// One train's stops, with the day's other trains to step through.
        case stops(TrainTime, target: Station, trains: [TrainTime])
        /// An issue opened from a banner, with why it was shown.
        case issue(Issue, IssueRelevance?)
        /// A banner that is not an issue: the holiday timetable note.
        case note(IssueBannerItem)

        /// One id per kind: stepping to the next train changes the sheet's content in place.
        var id: String {
            switch self {
            case .stops: return "stops"
            case .issue: return "issue"
            case .note: return "note"
            }
        }
    }

    private struct DatePick: Identifiable {
        let id = "date"
    }

    /// What the waits on the tabs are worked out from.
    private struct WaitKey: Hashable {
        var origin: Station
        var hidden: Set<Station>
        var order: [Station]
        var imported: Date?
        var now: Date
        var arrivalCount: Int
        var firstArrival: Date?
    }

    private var origin: Station {
        model.station(nearest: location.station)
    }

    private func destinations(_ schedule: ScheduleData) -> [Station] {
        BoardRules.destinations(from: origin, hidden: model.hiddenTargets, order: model.lineOrder, schedule: schedule)
    }

    private func selected(in destinations: [Station]) -> Station? {
        if let chosen = model.browseTarget, destinations.contains(chosen) { return chosen }
        return destinations.first
    }

    /// Scrolled well away from the present: time to offer a way back.
    private var isAway: Bool {
        abs(model.listAnchor.timeIntervalSince(now)) > 3 * 60 * 60
    }

    var body: some View {
        Group {
            if let schedule = model.schedule {
                // The station, the date, the tabs and any banner lie over the lists, not in
                // a block above them: the trains scroll up under all of it, to the top of
                // the screen, and show through. The header keeps one height however far
                // the list is scrolled (`top`), so the lists' inset never moves with them.
                pages(schedule)
                    .glassHeader {
                        VStack(spacing: Theme.Spacing.sm) {
                            top(shown)
                            tabs(schedule)
                        }
                    }
            } else {
                VStack(spacing: Theme.Spacing.sm) {
                    title
                        .padding(.horizontal, Theme.Spacing.contentSide)
                        .padding(.top, Theme.Spacing.sm)
                    emptyState
                }
            }
        }
        .background(Color(.systemGroupedBackground))
        .overlay(alignment: .bottomTrailing) {
            if isAway {
                Button {
                    backToNow()
                } label: {
                    Label("Back to now", systemImage: "clock.arrow.trianglehead.counterclockwise.rotate.90")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 6)
                        .frame(height: 36)
                }
                .buttonStyle(.glass)
                .padding(.trailing, 16)
                .padding(.bottom, 12)
                .accessibilityLabel("Back to now")
                .accessibilityIdentifier("backToNow")
                .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(reduceMotion ? nil : Theme.Motion.mark, value: isAway)
        .appSheet(item: $sheet, title: sheetTitle, subtitle: sheetSubtitle) { sheet in
            switch sheet {
            case .stops(let train, let target, let trains):
                if let schedule = model.schedule {
                    StopsView(schedule: schedule, origin: origin, target: target, train: train, trains: trains, now: now,
                              banners: issueBanners(target: target),
                              onOpenBanner: open,
                              onDismissBanner: { model.dismissBanner($0.id, now: now) }) { other in
                        // The mark in the list follows the sheet from train to train.
                        chosen = TrainChoice.after(.stepped(other), current: chosen)
                        self.sheet = .stops(other, target: target, trains: trains)
                    }
                }
            case .issue(let issue, let relevance):
                IssueDetailView(issue: issue, relevance: relevance)
            case .note(let item):
                VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                    Text(item.subtitle.isEmpty ? item.title : "\(item.title): \(item.subtitle)")
                        .font(.body.weight(.semibold))
                    Text("PATH runs a different schedule on some holidays and does not always publish which. The app works it out from the live trains on the day and remembers it for next year.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .appSheet(item: $datePicker, style: .popup, title: { _ in "Go to date" }) { _ in
            DateJumpView(now: now, viewing: model.listAnchor, onStay: { datePicker = nil }) { date in
                datePicker = nil
                now = Date()
                chosen = TrainChoice.after(.wentToDate, current: chosen)
                model.jump(to: date)
            }
        }
        .onChange(of: sheet?.id) { _, open in
            // A sheet was closed: the train it showed last stays marked, and is brought
            // into view if the arrows carried it out of it.
            if open == nil {
                chosen = TrainChoice.after(.closed, current: chosen)
                reveals += 1
            }
        }
        .onChange(of: origin) { _, station in
            chosen = TrainChoice.after(.station(station), current: chosen)
        }
        .task(id: WaitKey(origin: origin, hidden: model.hiddenTargets, order: model.lineOrder, imported: model.schedule?.importedAt, now: now,
                          arrivalCount: arrivals.count, firstArrival: arrivals.first?.arrival)) {
            updateWaits()
        }
        .task(id: origin) {
            await reload()
        }
        .task {
            // Keep "now" and the live times fresh while the app is open.
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                await reload()
            }
        }
        .onChange(of: model.resetCount[.trains]) {
            sheet = nil
            datePicker = nil
        }
        .onChange(of: model.favoritesRequests) {
            // The station list opens from the bar beneath: nothing may lie over it.
            datePicker = nil
            sheet = nil
        }
    }

    /// "Today · J Sq to 33rd": the day, then where from and to. The time is in the sheet,
    /// between the arrows, since that is what changes from train to train.
    private func sheetTitle(_ sheet: Sheet) -> String {
        switch sheet {
        case .stops(let train, let target, _): return "\(PathFormat.relativeDay(train.time, now: now)) · \(origin.shortName) to \(target.shortName)"
        case .issue(let issue, _): return issue.title
        case .note: return "Holiday schedule"
        }
    }

    // MARK: Banners

    /// Open issues that name this station or the line to `target`, less the ones put
    /// away today.
    private func issueBanners(target: Station?) -> [IssueBannerItem] {
        model.relevantIssues(station: origin, target: target)
            .filter { !model.isBannerDismissed($0.issue.id, issue: $0.issue, now: now) }
            .map { $0.issue.banner(now: now) }
    }

    /// The issues, then the holiday note for the day on screen.
    private func banners(target: Station?) -> [IssueBannerItem] {
        var items = issueBanners(target: target)
        if let target, let status = status(of: target) {
            let item = TrainsView.statusBanner(status, target: target, day: PathTime.ymd(of: now))
            if !model.isBannerDismissed(item.id, now: now) { items.insert(item, at: 0) }
        }
        if let note = shown.note {
            let parts = note.split(separator: ": ", maxSplits: 1).map(String.init)
            let item = IssueBannerItem(id: "daynote-\(shown.day)", symbol: "calendar.badge.exclamationmark", color: .orange,
                                       title: parts.first ?? note, subtitle: parts.count > 1 ? parts[1].prefix(1).uppercased() + parts[1].dropFirst() : "", time: "")
            if !model.isBannerDismissed(item.id, now: now) { items.append(item) }
        }
        if let warning = model.scheduleWarning(now: now) {
            let item = IssueBannerItem(id: "schedule-old-\(PathTime.ymd(of: now))", symbol: "clock.badge.exclamationmark", color: .orange,
                                       title: "Schedule may be out of date", subtitle: warning, time: "")
            if !model.isBannerDismissed(item.id, now: now) { items.append(item) }
        }
        return items
    }

    /// The strip over a line's list when the line is suspended or has no live trains.
    static func statusBanner(_ status: LineStatus, target: Station, day: Int) -> IssueBannerItem {
        switch status {
        case .suspended:
            return IssueBannerItem(id: "suspended-\(target.rawValue)-\(day)", symbol: "xmark.octagon.fill", color: .red, title: LineStatus.suspendedText,
                                   subtitle: "PATH says trains to \(target.name) are not running. The times below are the schedule.", time: "")
        case .noLive:
            return IssueBannerItem(id: "nolive-\(target.rawValue)-\(day)", symbol: "antenna.radiowaves.left.and.right.slash", color: .orange, title: LineStatus.noLiveText,
                                   subtitle: "PATH's live feed shows no trains to \(target.name) right now. The times below are the schedule.", time: "")
        }
    }

    /// A banner was tapped: its issue's details, or the note's.
    private func open(_ item: IssueBannerItem) {
        if let found = model.relevantIssues(station: origin, target: nil).first(where: { $0.issue.id == item.id })
            ?? model.relevantIssues(station: origin, target: model.browseTarget).first(where: { $0.issue.id == item.id }) {
            sheet = .issue(found.issue, found.relevance)
        } else if let issue = (model.issues.active + model.sampleIssues).first(where: { $0.id == item.id }) {
            sheet = .issue(issue, .line)
        } else {
            sheet = .note(item)
        }
    }

    private func sheetSubtitle(_ sheet: Sheet) -> String? {
        switch sheet {
        case .stops, .note: return nil
        case .issue: return nil
        }
    }

    private func reload() async {
        now = Date()
        let schedule = model.schedule
        let usesRealtime = model.useRealtime
        // One look shared with the widgets. Whoever made it writes down which schedule
        // today's trains match, so the app learns a holiday without a widget installed.
        let look = usesRealtime ? await SharedFeed.look(now: now, maxAge: SharedFeed.appAge, usesRealtime: true) : nil
        let moment = now
        dayTypes = await Task.detached(priority: .userInitiated) {
            if let look, look.isFresh, !look.arrivals.isEmpty, let schedule {
                return DayTypeLog.learn(arrivals: look.arrivals, schedule: schedule, now: moment)
            }
            return DayTypeLog.load()
        }.value
        if let look { arrivals = look.arrivals }
        // Only a look the live feed answered says anything about a line being quiet.
        if let look, !look.liveMissing, !look.arrivals.isEmpty, let schedule {
            let station = origin, targets = destinations(schedule), live = look.arrivals, learns = look.isFresh
            quietTargets = await Task.detached(priority: .utility) {
                LiveGapLog.targets(station: station, targets: targets, arrivals: live,
                                   scheduled: { schedule.departures(from: station, to: $0, after: moment, limit: 6).map(\.time) },
                                   now: moment, learns: learns)
            }.value
        } else {
            quietTargets = []
        }
    }

    /// What the line to `target` says beyond its times: PATH has it suspended and no
    /// live train says otherwise, or the live feed has nothing for it.
    private func status(of target: Station?) -> LineStatus? {
        guard let target else { return nil }
        let hasLive = arrivals.contains { $0.station == origin && $0.arrival > now.addingTimeInterval(-30) && RealtimeFeed.serves(headSign: $0.headSign, from: origin, to: target) }
        let suspended = model.relevantIssues(station: origin, target: target)
            .contains { $0.issue.kind == .suspension && $0.issue.affects(from: origin, to: target) }
        if suspended, !hasLive { return .suspended }
        return quietTargets.contains(target) ? .noLive : nil
    }

    private func backToNow() {
        chosen = TrainChoice.after(.backToNow, current: chosen)
        now = Date()
        model.jump(to: now)
    }

    /// The next train to each destination, live where the feed has it.
    private func updateWaits() {
        guard var schedule = model.schedule else {
            nextTrains = [:]
            return
        }
        // What has been learned about today since the app came to the front.
        schedule.dayOverrides = dayTypes.overrides(around: now)
        var plan = BoardPlan(station: origin, targets: destinations(schedule), schedule: schedule, now: now, limit: 1)
        if model.useRealtime { plan.apply(realtime: arrivals, now: now) }
        var next: [Station: TrainTime] = [:]
        for group in plan.groups {
            next[group.target] = group.trains.first
        }
        nextTrains = next
    }

    /// The header's state: what the list on screen reports, or today until it has loaded.
    private var shown: TrainListHeader {
        header ?? TrainListHeader(title: TrainList.dayTitle(model.listAnchor, now: now), isAhead: false, day: PathTime.ymd(of: model.listAnchor))
    }

    // MARK: Pieces

    /// The station title with the date under it. Scrolled on, the title leaves and the
    /// date is the title. The date is always there: it is the way to the calendar.
    ///
    /// The two together keep the height they have at rest. Until 2026-12-03 the header
    /// grew shorter when the title left; with the lists now running under the header and
    /// inset by its height, a height that followed the scrolling fed the scrolling back
    /// (a UI test hung on it on 2026-12-02).
    private func top(_ state: TrainListHeader) -> some View {
        ZStack {
            // Never seen: the header as it stands at rest, which sets the height.
            VStack(spacing: 2) {
                titleLabel
                dateLabel(state.title, isAhead: false)
            }
            .hidden()
            .accessibilityHidden(true)
            VStack(spacing: 2) {
                if !state.isAhead {
                    title
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
                Button {
                    datePicker = DatePick()
                } label: {
                    dateLabel(state.title, isAhead: state.isAhead)
                        .foregroundStyle(Theme.Colors.brand)
                        .frame(maxWidth: .infinity)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(state.title). Choose a date")
                .accessibilityIdentifier("dayBar")
            }
            // The station and the date stay centered and clear of the button at the right.
            .padding(.horizontal, Theme.Size.roundButton + Theme.Spacing.sm)
        }
        // Where the Widget and Issues tabs have their round button: level with the title.
        // It is centered on a row as high as their titles' (`TabTitle`), so it stands at
        // the same height on all three tabs.
        .overlay(alignment: .topTrailing) {
            Text(" ")
                .font(.title3.weight(.bold))
                .frame(minHeight: Theme.Size.roundButton)
                .hidden()
                .accessibilityHidden(true)
                .overlay(alignment: .trailing) { lookButton.fixedSize() }
        }
        .padding(.horizontal, Theme.Spacing.contentSide)
        .padding(.top, Theme.Spacing.sm)
        .animation(reduceMotion ? nil : Theme.Motion.several, value: state.isAhead)
    }

    /// The round button at the header's top right: a menu of the looks the list can
    /// take. The choice is kept (`AppModel.trainsLook`).
    private var lookButton: some View {
        RoundButton(symbol: "rectangle.grid.1x2", label: "Look of the list", isOn: showsLooks, identifier: "trainsLookButton") {
            showsLooks.toggle()
        }
        .accessibilityValue(model.trainsLook.name)
        .popover(isPresented: $showsLooks) {
            PopoverMenu {
                ForEach(TrainsLook.allCases) { look in
                    PopoverRadioRow(title: look.name, detail: look.detail, isOn: model.trainsLook == look, identifier: "trainsLook-\(look.rawValue)") {
                        model.trainsLook = look
                        showsLooks = false
                    }
                }
            }
        }
        .infoPopover("Look of the list", "Chooses how the trains are drawn: on a card or plain, on a timeline, with large times, in small rows, by the hour, or a card for each train.",
                     "Every look shows the same trains and times and works the same way. Your choice is remembered.")
    }

    /// "Today · Thu, Dec 3 ›": small under the station, title-sized once it stands alone.
    private func dateLabel(_ text: String, isAhead: Bool) -> some View {
        HStack(spacing: Theme.Spacing.xs) {
            Text(text)
                .font(isAhead ? .title3.weight(.bold) : .subheadline.weight(.bold))
            Image(systemName: "chevron.right")
                .font(.caption.weight(.bold))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }

    private var titleLabel: some View {
        HStack(spacing: Theme.Spacing.xs) {
            Text("From \(origin.name)")
                .font(.title3.weight(.bold))
                .multilineTextAlignment(.center)
                .lineLimit(2)
            Image(systemName: "chevron.down")
                .font(.footnote.weight(.bold))
        }
    }

    /// "From Journal Square", centered. Tap for the station list and favorite stops.
    private var title: some View {
        Button {
            showsStations.toggle()
        } label: {
            titleLabel
                .foregroundStyle(.primary)
        }
        .buttonStyle(.plain)
        .popover(isPresented: $showsStations) {
            StationMenu(isShowing: $showsStations)
        }
        .frame(maxWidth: .infinity)
        .accessibilityLabel("From \(origin.name). Change station")
        .accessibilityIdentifier("originMenu")
    }

    /// The wait under a line's name on its tab.
    private func tab(_ station: Station) -> UnderlineTab<Station> {
        let next = nextTrains[station]
        return UnderlineTab(id: station, title: station.lineLabel,
                            detail: next.map { TrainList.waitText(until: $0.time, now: now) } ?? "No trains",
                            detailColor: next == nil ? .secondary : (next?.isLate == true ? .yellow : .green),
                            spokenTitle: station.name)
    }

    /// The destination tabs and, under them, what PATH says about the line showing.
    private func tabs(_ schedule: ScheduleData) -> some View {
        let destinations = destinations(schedule)
        let current = selected(in: destinations)

        return VStack(spacing: 0) {
            UnderlineTabs(tabs: destinations.map(tab), selection: current) { target in
                model.browseTarget = target
                withMotion(Theme.Motion.page) { page = target }
            }
            .padding(.horizontal, Theme.Spacing.contentSide)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("destinationPicker")

            IssueBannerStack(items: banners(target: current), onOpen: open) { item in
                model.dismissBanner(item.id, now: now)
            }
            .padding(.horizontal, Theme.Spacing.contentSide)
            .padding(.top, Theme.Spacing.sm)
        }
    }

    /// The lists, one page a destination, paging sideways under the header.
    private func pages(_ schedule: ScheduleData) -> some View {
        let destinations = destinations(schedule)
        let current = selected(in: destinations)

        return ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(destinations, id: \.self) { target in
                    TrainListPage(origin: origin, target: target, isSelected: target == current, now: now,
                                  arrivals: arrivals, dayTypes: dayTypes, dimsScheduled: status(of: target) != nil,
                                  chosenID: chosen?.row(origin: origin, target: target), reveals: reveals,
                                  onSelectTrain: { train, trains in
                                      chosen = TrainChoice.after(.opened(train, origin: origin, target: target), current: chosen)
                                      sheet = .stops(train, target: target, trains: trains)
                                  },
                                  onHeader: { header = $0 },
                                  onRefresh: {
                                      await reload()
                                      await model.refreshIssues()
                                  })
                        .containerRelativeFrame(.horizontal)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $page)
        .scrollIndicators(.hidden)
        // Each page is the full width of the screen and keeps its own side margins, so
        // the header's fade over it runs from edge to edge.
        .onScrollPhaseChange { _, phase in
            // Only once the swipe has come to rest: changing the selection while the
            // page is still moving stops it and it springs back.
            if phase == .idle, let page, page != current { model.browseTarget = page }
        }
        .onChange(of: current) { _, target in
            // Another destination's list is on screen: the mark does not follow there.
            chosen = TrainChoice.after(.destination(target), current: chosen)
        }
        .onChange(of: model.browseTarget) { _, target in
            // A widget line was tapped.
            if let target, target != page { page = target }
        }
        .onChange(of: origin) {
            page = selected(in: self.destinations(schedule))
        }
        .onChange(of: destinations) { _, changed in
            // Lines were put in another order or hidden: the page follows the tab
            // that is underlined, wherever it now sits.
            page = selected(in: changed)
        }
        .onAppear {
            if page == nil { page = current }
        }
        .ignoresSafeArea(edges: .bottom)
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            if model.isImporting {
                ProgressView("Downloading the schedule")
            } else {
                Text("No schedule yet.")
                    .foregroundStyle(.secondary)
            }
            if let error = model.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }
            Button("Download schedule") {
                Task { await model.downloadSchedule() }
            }
            .buttonStyle(.glassProminent)
            .disabled(model.isImporting)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Every stop one train makes, with its arrival time. The arrows, or a sideways swipe that
/// follows the finger, turn to the train before or after it.
struct StopsView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let schedule: ScheduleData
    let origin: Station
    let target: Station
    let train: TrainTime
    /// The list this train came from, in order.
    let trains: [TrainTime]
    let now: Date
    /// Issues on this station or line, shown above the stops.
    var banners: [IssueBannerItem] = []
    var onOpenBanner: (IssueBannerItem) -> Void = { _ in }
    var onDismissBanner: (IssueBannerItem) -> Void = { _ in }
    let show: (TrainTime) -> Void

    @EnvironmentObject private var model: AppModel
    /// The page the sideways scroll is on: a train's time.
    @State private var page: Double?

    private var index: Int? { trains.firstIndex(of: train) }

    private func id(_ train: TrainTime) -> Double { train.time.timeIntervalSince1970 }

    private func step(_ offset: Int) {
        guard let index, trains.indices.contains(index + offset) else { return }
        show(trains[index + offset])
    }

    private func canStep(_ offset: Int) -> Bool {
        guard let index else { return false }
        return trains.indices.contains(index + offset)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            IssueBannerStack(items: banners, onOpen: onOpenBanner, onDismiss: onDismissBanner)
            // Between the arrows: the one thing that changes from train to train.
            HStack {
                RoundButton(symbol: "chevron.left", label: "Earlier train", identifier: "earlierTrain") { step(-1) }
                    .disabled(!canStep(-1))
                Spacer()
                VStack(spacing: 2) {
                    HStack(spacing: 6) {
                        Text(CompactTimes.clockWithPeriod(train.time))
                            .font(.title2.weight(.bold))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                        if train.isLive {
                            StatusDot(color: train.isLate ? .yellow : .green, label: train.isLate ? "Live, running late" : "Live")
                        }
                    }
                    let route = schedule.routeName(of: train, from: origin)
                    if !route.isEmpty {
                        Text("To \(route)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("stopsTime")
                Spacer()
                RoundButton(symbol: "chevron.right", label: "Later train", identifier: "laterTrain") { step(1) }
                    .disabled(!canStep(1))
            }
            .animation(reduceMotion ? nil : Theme.Motion.content, value: train)

            // A sideways scroll of lazy pages guesses its own height and can come out short,
            // cutting off the last stop, so the height is taken from this train's own page.
            StopsPage(schedule: schedule, origin: origin, target: target, train: train, hasLeft: hasLeft(train))
                .hidden()
                .accessibilityHidden(true)
                .overlay(alignment: .top) { pager }
        }
    }

    private func hasLeft(_ train: TrainTime) -> Bool {
        !train.isLive && train.time <= now.addingTimeInterval(-BoardPlan.grace)
    }

    /// One page per train. The page follows the finger and the next train slides in.
    private var pager: some View {
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: 0) {
                    ForEach(trains, id: \.time) { other in
                        StopsPage(schedule: schedule, origin: origin, target: target, train: other,
                                  hasLeft: hasLeft(other))
                            .containerRelativeFrame(.horizontal)
                            .id(id(other))
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $page)
            .scrollIndicators(.hidden)
            .onScrollPhaseChange { _, phase in
                // Once the swipe has come to rest, the sheet is about that train.
                if phase == .idle, let page, page != id(train), let landed = trains.first(where: { id($0) == page }) {
                    show(landed)
                }
            }
            .onChange(of: train) { _, new in
                if page != id(new) {
                    withMotion(Theme.Motion.content) { page = id(new) }
                }
            }
            .onAppear { page = id(train) }
    }
}

/// One train's stops: a banner if it is running late, then every stop.
private struct StopsPage: View {
    let schedule: ScheduleData
    let origin: Station
    let target: Station
    let train: TrainTime
    /// Already gone: shown a little greyed.
    let hasLeft: Bool

    @EnvironmentObject private var model: AppModel

    var body: some View {
        let stops = schedule.stops(of: train, from: origin)
        let delay = TimeInterval(train.isLate ? train.delayMinutes * 60 : 0)
        VStack(alignment: .leading, spacing: 0) {
            if train.isLate {
                Label("Running \(TrainTime.delayText(train.delayMinutes)) late. Later stops are moved by the same amount.",
                      systemImage: IssueKind.delay.symbolName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.yellow)
                    .padding(Theme.Spacing.md)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.yellow.opacity(0.14), in: .rect(cornerRadius: 12))
                    .padding(.bottom, Theme.Spacing.sm)
                    .accessibilityIdentifier("delayBanner")
            } else if hasLeft {
                Text("This train has left.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, Theme.Spacing.sm)
            }
            row(name: origin.name, time: train.time, lateBy: delay, isFavorite: false, isEnd: true)
            ForEach(stops, id: \.station) { stop in
                row(name: stop.station.name, time: stop.time, lateBy: delay,
                    isFavorite: model.favoriteStops.contains(stop.station), isEnd: stop.station == target)
                    .contextMenu {
                        Button {
                            model.toggleFavorite(stop.station)
                        } label: {
                            Label(model.favoriteStops.contains(stop.station) ? "Unfavorite \(stop.station.name)" : "Favorite \(stop.station.name)",
                                  systemImage: model.favoriteStops.contains(stop.station) ? "star.slash" : "star")
                        }
                        Button {
                            model.showsPeriod.toggle()
                        } label: {
                            Label(model.showsPeriod ? "Hide AM and PM" : "Show AM and PM", systemImage: "clock")
                        }
                    }
            }
            if stops.isEmpty {
                Text("Stop times are not available for this train.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.top, Theme.Spacing.sm)
            }
        }
        .opacity(hasLeft ? 0.55 : 1)
    }

    private func row(name: String, time: Date, lateBy: TimeInterval, isFavorite: Bool, isEnd: Bool) -> some View {
        HStack {
            Text(name)
                .fontWeight(isEnd ? .semibold : .regular)
            if isFavorite {
                Image(systemName: "star.fill")
                    .font(.caption)
                    .foregroundStyle(.yellow)
                    .accessibilityLabel("Favorite")
            }
            Spacer()
            if lateBy > 0 {
                Text(model.clock(time.addingTimeInterval(-lateBy)))
                    .strikethrough()
                    .foregroundStyle(.yellow.opacity(0.7))
                Text(model.clock(time))
                    .fontWeight(.semibold)
                    .foregroundStyle(.yellow)
            } else {
                Text(model.clock(time))
                    .foregroundStyle(isEnd ? .primary : .secondary)
            }
        }
        .monospacedDigit()
        .padding(.vertical, Theme.Spacing.row)
        .overlay(alignment: .bottom) { Divider() }
        .accessibilityElement(children: .combine)
    }
}

/// A month calendar for jumping the list to another day. It opens on the day being
/// viewed, which is highlighted; today keeps its own mark.
struct DateJumpView: View {
    let now: Date
    let onStay: () -> Void
    let onPick: (Date) -> Void

    @State private var date: Date

    init(now: Date, viewing: Date, onStay: @escaping () -> Void = {}, onPick: @escaping (Date) -> Void) {
        self.now = now
        self.onStay = onStay
        self.onPick = onPick
        _date = State(initialValue: viewing)
    }

    private var range: ClosedRange<Date> {
        let calendar = PathTime.calendar
        let today = calendar.startOfDay(for: now)
        let first = calendar.date(byAdding: .day, value: -AppModel.daysBack, to: today) ?? today
        let last = calendar.date(byAdding: .day, value: AppModel.daysAhead + 1, to: today)?.addingTimeInterval(-1) ?? today
        return first...last
    }

    var body: some View {
        VStack(spacing: 8) {
            DatePicker("Date", selection: $date, in: range, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .labelsHidden()
                .environment(\.timeZone, PathTime.calendar.timeZone)
                .environment(\.calendar, PathTime.calendar)
                .onChange(of: date) { _, picked in
                    // Today lands on the next train; any other day on its first.
                    let isToday = PathTime.ymd(of: picked) == PathTime.ymd(of: now)
                    onPick(isToday ? Date() : PathTime.calendar.startOfDay(for: picked))
                }
            HStack(spacing: 12) {
                // The calendar does not report a tap on the day it already shows, so
                // staying on that day has a button of its own.
                WideButton(title: "Stay on \(PathFormat.monthDay(date))", identifier: "stayOnDay") {
                    onStay()
                }
                WideButton(title: "Back to now", symbol: "clock.arrow.circlepath", isProminent: true, identifier: "calendarBackToNow") {
                    onPick(Date())
                }
            }
        }
    }
}
