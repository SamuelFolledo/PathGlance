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
    @State private var now = AppClock.now()
    @State private var dayTypes = DayTypeLog()
    @State private var sheet: Sheet?
    @State private var datePicker: DatePick?
    /// The page the sideways scroll is on.
    @State private var page: Station?
    /// Where a swipe between the pages has the pager, for the tabs' underline.
    @State private var swipe = PagerProgress()
    @State private var showsStations = false
    /// The day at the top of the list on screen, and whether it has been scrolled on.
    @State private var header: TrainListHeader?
    /// The next train to each destination, for the waits on the tabs.
    @State private var nextTrains: [Station: TrainTime] = [:]
    /// The train whose stops were opened last: its row stays marked in the list.
    @State private var chosen: TrainChoice?
    /// Goes up each time the stops sheet opens on a train or turns to another: the list
    /// then puts that train's row first, under the column names.
    @State private var leads = 0
    /// The list on screen stands far enough from the next train for "Now" to be offered
    /// beside the tab bar, as that list says (`BackToTop`).
    @State private var isAway = false
    /// The height of what lies over the bottom of the lists: the tab bar and the room
    /// under it. The lists run on under it, so their scroll views do not know of it.
    @State private var bottomCover: CGFloat = 0
    /// The menu of looks, at the header's top right.
    @State private var showsLooks = false
    /// The banners' height at rest and as they show now, as measured (`HeaderRoom`).
    @State private var bannerRoom = HeaderRoom(rest: 0, shown: 0)

    private enum Sheet: Identifiable {
        /// One train's stops, with the day's other trains to step through.
        case stops(TrainTime, target: Station, trains: [TrainTime])
        /// A banner that is not an issue: the line's status, the holiday note or the
        /// old-schedule warning, each with a sheet of its own (`TrainBanners.note`).
        case note(IssueBannerItem)

        /// One id per kind: stepping to the next train changes the sheet's content in place.
        var id: String {
            switch self {
            case .stops: return "stops"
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
        BoardRules.destinations(
            from: origin,
            hidden: model.hiddenTargets,
            order: model.lineOrder,
            schedule: schedule
        )
    }

    private func selected(in destinations: [Station]) -> Station? {
        TrainsBoard.selected(model.browseTarget, in: destinations)
    }

    var body: some View {
        Group {
            if let schedule = model.schedule {
                // The station, the date, the tabs and any banner lie over the lists, not in
                // a block above them: the trains scroll up under all of it, to the top of
                // the screen, and show through. The header keeps one height however far
                // the list is scrolled (`top`), so the lists' inset never moves with them.
                // The tab's full screen (`FullScreenView`); the lists bring their own scroll
                // views, windowed, and each takes the bottom room itself.
                FullScreenView(scrolls: false, givesBack: bannerRoom.givesBack) {
                    VStack(spacing: Theme.Spacing.sm) {
                        top(shown)
                        tabs(schedule)
                    }
                } content: {
                    pages(schedule)
                }
            } else {
                // No schedule yet: the title as the header, and the state scrolling under it
                // (2026-12-13; a plain stack until then).
                FullScreenView {
                    title
                        .padding(.horizontal, Theme.Spacing.contentSide)
                } content: {
                    emptyState
                }
            }
        }
        .onGeometryChange(
            for: CGFloat.self
        ) { $0.safeAreaInsets.bottom } action: { bottomCover = $0 }
        // A station picked by hand with location on waits for Save: Cancel and Save
        // slide up above the tab bar, as the Widget tab's do.
        .pinnedFooter(
            id: "station",
            isShown: model.tab == .trains && StationPick.showsButtons(draft: model.stationDraft),
            buttons: [
                .cancel(
                    id: "cancelStation",
                    spoken: "Cancel the station change"
                ) { model.cancelStation() },
                .save(id: "saveStation") { model.saveStation() },
            ]
        )
        // "Now" is the tab bar's trailing accessory (`AppTabBar`): this list says when it
        // is offered and hears when it is tapped.
        .onChange(of: isAway, initial: true) { _, away in model.nowIsOffered = away }
        .onChange(of: model.nowRequests) { backToNow() }
        .appSheet(item: $sheet, isCovered: model.popup != nil, title: sheetTitle) { sheet in
            switch sheet {
            case .stops(let train, let target, let trains):
                if let schedule = model.schedule {
                    StopsView(
                        schedule: schedule,
                        origin: origin,
                        target: target,
                        train: train,
                        trains: trains,
                        now: now,
                        banners: issueBanners(target: target),
                        effects: effects(to: target),
                        onOpenBanner: open
                    ) {
                        model.dismissBanner($0.id, now: now)
                    } show: { other in
                        // The mark in the list follows the sheet from train to train.
                        chosen = TrainChoice.after(.stepped(other), current: chosen)
                        leads += 1
                        self.sheet = .stops(other, target: target, trains: trains)
                    }
                }
            case .note(let item):
                let note = TrainBanners.note(item)
                VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                    Text(note.text)
                        .font(.body.weight(.semibold))
                    if !note.detail.isEmpty {
                        Text(note.detail)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .appSheet(item: $datePicker, style: .popup) { _ in
            "Go to date"
        } content: { _ in
            DateJumpView(now: now, viewing: model.listAnchor) {
                datePicker = nil
            } onPick: { date in
                datePicker = nil
                ListAimLog.note("calendar picked \(date)")
                now = AppClock.now()
                chosen = TrainChoice.after(.wentToDate, current: chosen)
                model.jump(to: date)
            }
        }
        .onChange(of: sheet?.id) { _, open in
            // A sheet was closed: the train it showed last stays marked, and the list
            // stays where it is, with that train first.
            if open == nil { chosen = TrainChoice.after(.closed, current: chosen) }
        }
        .onChange(of: origin) { _, station in
            chosen = TrainChoice.after(.station(station), current: chosen)
            // The new station's lists start at the next train: "Now" is not offered for
            // the old list while they load (seen in a probe, 2026-12-13).
            isAway = false
        }
        .task(
            id: WaitKey(
                origin: origin,
                hidden: model.hiddenTargets,
                order: model.lineOrder,
                imported: model.schedule?.importedAt,
                now: now,
                arrivalCount: arrivals.count,
                firstArrival: arrivals.first?.arrival
            )
        ) {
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
        // A debug hook for pictures (`-demoOpen date`, `AppModel.openDemoSheet`).
        .onChange(of: model.dateRequests) { datePicker = DatePick() }
    }

    /// "Today · J Sq to 33rd": the day, then where from and to. The time is in the sheet,
    /// between the arrows, since that is what changes from train to train.
    private func sheetTitle(_ sheet: Sheet) -> String {
        switch sheet {
        case .stops(let train, let target, _): return TrainStops.title(
            train: train,
            origin: origin,
            target: target,
            now: now
        )
        case .note(let item): return TrainBanners.note(item).title
        }
    }

    // MARK: Banners

    /// Open issues that name this station or the line to `target`, less the ones put
    /// away today.
    /// One list for the tab and for a train's stops, so an issue reads the same in both:
    /// a line PATH has suspended is that issue's banner under the title "Suspended".
    private func issueBanners(target: Station?) -> [IssueBannerItem] {
        let relevant = model.relevantIssues(station: origin, target: target)
        let shown = relevant.filter { !model.isBannerDismissed(
            $0.issue.id,
            issue: $0.issue,
            now: now
        ) }.map { $0.issue.banner(now: now) }
        return TrainBanners.issues(
            shown,
            status: status(of: target),
            target: target,
            day: PathTime.ymd(of: now),
            suspension: target.flatMap { TrainsBoard.suspension(
                origin: origin,
                target: $0,
                issues: relevant.map(\.issue)
            ) }
        )
    }

    /// The issues, then the holiday note for `day` (a day's `note` and its `yyyymmdd`).
    private func banners(target: Station?, note: String?, day: Int) -> [IssueBannerItem] {
        let today = PathTime.ymd(of: now)
        let issues = issueBanners(target: target)
        return TrainBanners.items(
            issues: issues,
            // A line PATH has suspended is one banner, not the app's and PATH's.
            status: target.flatMap { target in
                status(of: target).flatMap { status in
                    TrainBanners.status(
                        status,
                        target: target,
                        day: today,
                        shown: issues,
                        suspension: TrainsBoard.suspension(
                            origin: origin,
                            target: target,
                            issues: model.relevantIssues(
                                station: origin,
                                target: target
                            ).map(\.issue)
                        )
                    )
                }
            },
            note: note.map { TrainBanners.dayNote($0, day: day) },
            warning: model.scheduleWarning(now: now).map { TrainBanners.scheduleWarning(
                $0,
                today: today
            ) }
        ) { model.isBannerDismissed($0, now: now) }
    }

    /// The banners for the day on screen, and the ones the header has at rest, with
    /// the list at the next train: today's. They differ only by a day's own note.
    private func bannerSets(
        target: Station?
    ) -> (shown: [IssueBannerItem], rest: [IssueBannerItem]) {
        let today = PathTime.ymd(of: now)
        let todayNote = dayTypes.resolution(forYMD: today)?.note
        let rest = banners(target: target, note: todayNote, day: today)
        if TrainBanners.isRest(
            note: shown.note,
            day: shown.day,
            todayNote: todayNote,
            today: today
        ) { return (rest, rest) }
        return (banners(target: target, note: shown.note, day: shown.day), rest)
    }

    /// A banner was tapped: its issue's details, or the note's.
    private func open(_ item: IssueBannerItem) {
        switch TrainBanners.opened(
            id: item.id,
            here: model.relevantIssues(station: origin, target: nil),
            onLine: model.relevantIssues(station: origin, target: model.browseTarget),
            all: model.openIssues + model.sampleIssues
        ) {
        // An issue's details are the app's one sheet for them, the same as on the
        // Issues tab; opened from a train's stops, it lies over them.
        case .issue(let issue, _): model.present(.issue(issue))
        case .note: sheet = .note(item)
        }
    }

    private func reload() async {
        now = AppClock.now()
        let schedule = model.schedule
        let usesRealtime = model.useRealtime
        // One look shared with the widgets. Whoever made it writes down which schedule
        // today's trains match, so the app learns a holiday without a widget installed.
        let look = usesRealtime ? await SharedFeed.look(
            now: now,
            maxAge: SharedFeed.appAge,
            usesRealtime: true
        ) : nil
        let moment = now
        dayTypes = await Task.detached(priority: .userInitiated) {
            if let look, TrainsBoard.learnsDayType(from: look), let schedule {
                return DayTypeLog.learn(arrivals: look.arrivals, schedule: schedule, now: moment)
            }
            return DayTypeLog.load()
        }.value
        if let look { arrivals = model.staged(look.arrivals) }
        // Only a look the live feed answered says anything about a line being quiet.
        if let look, TrainsBoard.saysQuiet(look), let schedule {
            let station = origin, targets = destinations(schedule), live = model.staged(look.arrivals), learns = look.isFresh
            quietTargets = await Task.detached(priority: .utility) {
                LiveGapLog.targets(
                    station: station,
                    targets: targets,
                    arrivals: live,
                    scheduled: { schedule.departures(
                        from: station,
                        to: $0,
                        after: moment,
                        limit: 6
                    ).map(\.time) },
                    now: moment,
                    learns: learns
                )
            }.value
        } else {
            quietTargets = []
        }
    }

    /// What the line to `target` says beyond its times: PATH has it suspended and no
    /// live train says otherwise, or the live feed has nothing for it.
    private func status(of target: Station?) -> LineStatus? {
        TrainsBoard.status(
            of: target,
            origin: origin,
            arrivals: arrivals,
            issues: target == nil ? [] : model.relevantIssues(
                station: origin,
                target: target
            ).map(\.issue),
            quiet: quietTargets,
            now: now
        )
    }

    /// What PATH's open issues mean for the trip to `target` (`IssueEffect.Answer`).
    private func answer(to target: Station?) -> IssueEffect.Answer {
        TrainsBoard.answer(
            origin: origin,
            target: target,
            issues: target == nil ? [] : model.relevantIssues(
                station: origin,
                target: target
            ).map(\.issue)
        )
    }

    /// The open issues' effects on the trip to `target`, for a train's stops.
    private func effects(to target: Station) -> [IssueEffect] {
        model.relevantIssues(station: origin, target: target).map { IssueEffect($0.issue) }
    }

    private func backToNow() {
        ListAimLog.note("Now tapped")
        chosen = TrainChoice.after(.backToNow, current: chosen)
        now = AppClock.now()
        model.jump(to: now)
    }

    /// The next train to each destination, live where the feed has it.
    private func updateWaits() {
        guard let schedule = model.schedule else {
            nextTrains = [:]
            return
        }
        // What has been learned about today since the app came to the front.
        nextTrains = TrainsBoard.nextTrains(
            station: origin,
            targets: destinations(schedule),
            schedule: schedule,
            overrides: dayTypes.overrides(around: now),
            arrivals: arrivals,
            usesRealtime: model.useRealtime,
            now: now
        )
    }

    /// The header's state: what the list on screen reports, or today until it has loaded.
    private var shown: TrainListHeader {
        header ?? .resting(anchor: model.listAnchor, now: now)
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
        .animation(reduceMotion ? nil : Theme.Motion.several, value: state.isAhead)
    }

    /// The round button at the header's top right: a menu of the looks the list can
    /// take. The choice is kept (`AppModel.trainsLook`).
    private var lookButton: some View {
        RoundButton(
            symbol: HeaderSymbol.look,
            label: "Look of the list",
            isOn: showsLooks,
            identifier: "trainsLookButton"
        ) {
            showsLooks.toggle()
        }
        .accessibilityValue(model.trainsLook.name)
        .popover(isPresented: $showsLooks) {
            PopoverMenu {
                ForEach(TrainsLook.allCases) { look in
                    PopoverRadioRow(
                        title: look.name,
                        detail: look.detail,
                        isOn: model.trainsLook == look,
                        identifier: "trainsLook-\(look.rawValue)"
                    ) {
                        model.trainsLook = look
                        showsLooks = false
                    }
                }
            }
        }
        .infoPopover(
            "Look of the list",
            "Chooses how the trains are drawn: plain, on a timeline, with large times, or a card for each train.",
            "Every look shows the same trains and times and works the same way. Your choice is remembered."
        )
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
        .accessibilityLabel(StationChoice.buttonLabel(origin))
        .accessibilityIdentifier("originMenu")
    }

    /// The wait under a line's name on its tab.
    private func tab(_ station: Station) -> UnderlineTab<Station> {
        let wait = TrainsBoard.tabWait(
            next: nextTrains[station],
            now: now,
            status: status(of: station),
            closure: answer(to: station)
        )
        let color: Color
        switch wait.tone {
        case .none: color = .secondary
        case .late: color = .yellow
        case .onTime: color = .green
        // The red of the banner over the line's list.
        case .suspended: color = .red
        }
        return UnderlineTab(
            id: station,
            title: station.lineLabel,
            detail: wait.text,
            detailColor: color,
            spokenTitle: station.name
        )
    }

    /// The destination tabs and, under them, what PATH says about the line showing.
    private func tabs(_ schedule: ScheduleData) -> some View {
        let destinations = destinations(schedule)
        let current = selected(in: destinations)

        return VStack(spacing: 0) {
            UnderlineTabs(
                tabs: destinations.map(tab),
                selection: current,
                progress: swipe
            ) { target in
                model.browse(target, from: origin)
                withMotion(Theme.Motion.page) { page = target }
            }
            .padding(.horizontal, Theme.Spacing.contentSide)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("destinationPicker")

            // The banners keep the room they have at rest (the hidden stack), whatever
            // day the list is scrolled to: a day's own note coming or going must not
            // move the lists' inset, which would move the list, which would change the
            // day (`HeaderRoom`). The banners showing lie over that room, and what they
            // do not use is given back to the column names and the fade.
            let sets = bannerSets(target: current)
            VStack(spacing: 0) {
                bannerStack(sets.rest)
                    .hidden()
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
            }
            .frame(maxWidth: .infinity)
            .onGeometryChange(
                for: CGFloat.self
            ) { $0.size.height.rounded() } action: { bannerRoom.rest = $0 }
            .overlay(alignment: .top) {
                VStack(spacing: 0) {
                    // On its side the banners leave with the station title, by the
                    // title's own rule, and come back with it (`BannerHiding`).
                    bannerStack(sets.shown, hiding: .withTitleOnACompactPhone)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
                .frame(maxWidth: .infinity)
                .fixedSize(horizontal: false, vertical: true)
                // As the title leaves and comes back, and in the same time.
                .animation(reduceMotion ? nil : Theme.Motion.several, value: shown.isAhead)
                .onGeometryChange(
                    for: CGFloat.self
                ) { $0.size.height.rounded() } action: { height in
                    withMotion(Theme.Motion.content) { bannerRoom.shown = height }
                }
            }
        }
    }

    /// The banners over the list, one a page.
    private func bannerStack(
        _ items: [IssueBannerItem],
        hiding: BannerHiding = .never
    ) -> some View {
        // The dots' room is kept under a single banner too: a line with one banner
        // and a line with several then have the same header, and the column names
        // and the list do not move when the destination changes.
        IssueBannerStack(
            items: items,
            onOpen: open,
            reservesDots: true,
            hiding: hiding,
            titleIsShown: !shown.isAhead
        ) { item in
            model.dismissBanner(item.id, now: now)
        }
        .padding(.horizontal, Theme.Spacing.contentSide)
        // As wide as the cards under it, not as the tabs over it (`PageSides`).
        .reachingPageSides()
        .padding(.top, Theme.Spacing.sm)
    }

    /// The lists, one page a destination, paging sideways under the header.
    private func pages(_ schedule: ScheduleData) -> some View {
        let destinations = destinations(schedule)
        let current = selected(in: destinations)

        /* TODO: iOS-69 The first of three hand-made paging tab views (here; IssuesView.body; WidgetView.body); FolledoUI's pager takes their place.
           This one is lazy: LazyHStack, ForEach(destinations, id: \.self) over Station (Hashable, not Identifiable), .scrollPosition(id: $page),
           the selection changed only once the swipe is idle, and UnderlineTabs kept in step by hand through model.browseTarget and `page`.
           The package pager must ask only Hashable of its items, be eager (HStack) by default with a lazy switch for many or unknown page counts
           (this tab keeps lazy: each page is a list of about 2,260 rows), and own the tab-to-page syncing. What stays here: which destinations
           there are, TrainListPage, and following the widget's line (browseTarget). */
        return ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(destinations, id: \.self) { target in
                    TrainListPage(
                        origin: origin,
                        target: target,
                        isSelected: target == current,
                        now: now,
                        arrivals: arrivals,
                        dayTypes: dayTypes,
                        dimsScheduled: TrainsBoard.dimsTrains(
                            status: status(of: target),
                            answer: answer(to: target)
                        ),
                        chosenID: chosen?.row(origin: origin, target: target),
                        leads: leads,
                        onSelectTrain: { train, trains in
                            chosen = TrainChoice.after(
                                .opened(train, origin: origin, target: target),
                                current: chosen
                            )
                            sheet = .stops(train, target: target, trains: trains)
                            leads += 1
                        },
                        onHeader: { header = $0 },
                        onAway: { isAway = $0 },
                        bottomCover: bottomCover
                    ) {
                                      await reload()
                                      await model.refreshIssues()
                                  }
                        .containerRelativeFrame(.horizontal)
                        .id(target)
                }
            }
            .scrollTargetLayout()
        }
        // The system's own paging, upright and on its side alike (2026-12-13): a page is
        // exactly the scroll view's width (874 of 874 on its side, measured), so a step
        // is a page. From 2026-12-12 to 2026-12-13 pages were aligned (`.viewAligned`),
        // which coasts to rest at the scroll view's normal pace: on its side, a whole
        // 874 points, it slowed down gently where upright it seemed to snap.
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $page)
        .scrollIndicators(.hidden)
        // One list at a time: with the phone on its side a page is as wide as the room
        // between the screen's side insets, and the next page showed in the inset
        // beside it until 2026-12-12.
        .clippedSideways()
        // The tabs' underline follows a swipe as it happens (`TabSlide`).
        .pagerProgress(swipe, pages: destinations.count)
        // Turned or resized, the pager goes back to the tab underlined, at once, and
        // nothing it says meanwhile picks another (`PagerTurn`, 2026-12-13).
        .pagerKeepsSelection(current, progress: swipe)
        // Each page is the full width of the screen and keeps its own side margins, so
        // the header's fade over it runs from edge to edge.
        .onScrollPhaseChange { _, phase in
            // Only once the swipe has come to rest: changing the selection while the
            // page is still moving stops it and it springs back.
            if phase == .idle, let landed = swipe.landed(
                page: page,
                selection: current
            ) { model.browse(landed, from: origin) }
        }
        .onChange(of: current) { _, target in
            // Another destination's list is on screen: the mark does not follow there.
            chosen = TrainChoice.after(.destination(target), current: chosen)
        }
        .onChange(of: model.browseTarget) { _, target in
            // A widget line was tapped.
            if let target, target != page { page = target }
        }
        // At launch and at another station: the destination last looked at from here.
        .onChange(of: origin, initial: true) {
            model.restoreTarget(from: origin)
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
        // One pager for one station (`TrainsBoard.pagerID`): at another station the lists
        // are built anew, standing on the page the tabs underline, and nothing of that
        // is animated. Until 2026-12-11 the old pager was kept and its pages changed in
        // place inside the animation that slides Cancel and Save up: the new lists slid
        // in over the old ones, two header fades deep, and could come to rest on a page
        // other than the tab underlined.
        .id(TrainsBoard.pagerID(origin: origin))
        // The old pager is gone at once: never two of them on screen, even inside
        // somebody else's animation.
        .transition(.identity)
        .transaction(value: origin) { $0.animation = nil }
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
        .padding(Theme.Spacing.xl)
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
    /// What the open issues do along this trip: a closed stop, a suspended line.
    var effects: [IssueEffect] = []
    var onOpenBanner: (IssueBannerItem) -> Void = { _ in }
    var onDismissBanner: (IssueBannerItem) -> Void = { _ in }
    let show: (TrainTime) -> Void

    @EnvironmentObject private var model: AppModel
    /// The page the sideways scroll is on: a train's time.
    @State private var page: Double?

    private var stepper: TrainStepper { TrainStepper(trains: trains, current: train) }

    private func id(_ train: TrainTime) -> Double { TrainStepper.id(train) }

    private func step(_ offset: Int) {
        if let other = stepper.train(by: offset) { show(other) }
    }

    private func canStep(_ offset: Int) -> Bool {
        stepper.canStep(offset)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            IssueBannerStack(
                items: banners,
                onOpen: onOpenBanner,
                surface: Color(.secondarySystemBackground),
                onDismiss: onDismissBanner
            )
            // Between the arrows: the one thing that changes from train to train.
            HStack {
                RoundButton(
                    symbol: "chevron.left",
                    label: "Earlier train",
                    identifier: "earlierTrain"
                ) { step(-1) }
                    .disabled(!canStep(-1))
                Spacer()
                VStack(spacing: 2) {
                    HStack(spacing: 6) {
                        Text(CompactTimes.clockWithPeriod(train.time))
                            .font(.title2.weight(.bold))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                        if train.isLive {
                            StatusDot(
                                color: train.isLate ? .yellow : .green,
                                label: train.liveLabel
                            )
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
                RoundButton(
                    symbol: "chevron.right",
                    label: "Later train",
                    identifier: "laterTrain"
                ) { step(1) }
                    .disabled(!canStep(1))
            }
            .animation(reduceMotion ? nil : Theme.Motion.content, value: train)

            // A sideways scroll of lazy pages guesses its own height and can come out short,
            // cutting off the last stop, so the height is taken from this train's own page.
            StopsPage(
                schedule: schedule,
                origin: origin,
                target: target,
                train: train,
                hasLeft: train.hasLeft(now: now),
                effects: effects
            )
            .hidden()
            .accessibilityHidden(true)
            .overlay(alignment: .top) { pager }
        }
    }

    /// One page per train. The page follows the finger and the next train slides in.
    private var pager: some View {
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: 0) {
                    ForEach(trains, id: \.time) { other in
                        StopsPage(
                            schedule: schedule,
                            origin: origin,
                            target: target,
                            train: other,
                            hasLeft: other.hasLeft(now: now),
                            effects: effects
                        )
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
                if phase == .idle, let landed = stepper.landed(page: page) {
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
    var effects: [IssueEffect] = []

    @EnvironmentObject private var model: AppModel

    var body: some View {
        let stops = schedule.stops(of: train, from: origin)
        let delay = train.lateBy
        VStack(alignment: .leading, spacing: 0) {
            switch TrainStops.notice(train: train, hasLeft: hasLeft) {
            case .late(let text):
                Label(text, systemImage: IssueKind.delay.symbolName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.yellow)
                    .padding(Theme.Spacing.md)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.yellow.opacity(0.14), in: .rect(cornerRadius: 12))
                    .padding(.bottom, Theme.Spacing.sm)
                    .accessibilityIdentifier("delayBanner")
            case .left:
                Text("This train has left.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.bottom, Theme.Spacing.sm)
            case nil:
                EmptyView()
            }
            let rows = TrainStops.rows(
                origin: origin,
                departs: train.time,
                stops: stops.map { ($0.station, $0.time) },
                target: target,
                effects: effects,
                isLive: train.isLive,
                line: train.line
            )
            ForEach(rows) { stop in
                row(
                    stop,
                    lateBy: delay,
                    isFavorite: stop.station != origin && model.favoriteStops.contains(stop.station)
                )
                .contextMenu {
                    if stop.station != origin {
                        Button {
                            model.toggleFavorite(stop.station)
                        } label: {
                            let action = TrainStops.favoriteAction(
                                stop.station,
                                isFavorite: model.favoriteStops.contains(stop.station)
                            )
                            Label(action.title, systemImage: action.symbol)
                        }
                    }
                    Button {
                        model.showsPeriod.toggle()
                    } label: {
                        Label(
                            TrainStops.periodAction(showsPeriod: model.showsPeriod),
                            systemImage: "clock"
                        )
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

    private func row(_ stop: TrainStops.Row, lateBy: TimeInterval, isFavorite: Bool) -> some View {
        HStack {
            Text(stop.station.name)
                .fontWeight(stop.isEnd ? .semibold : .regular)
            if isFavorite {
                Image(systemName: "star.fill")
                    .font(.caption)
                    .foregroundStyle(.yellow)
                    .accessibilityLabel("Favorite")
            }
            if let status = stop.status {
                // The stop is closed or its line suspended: the word, in the banner's red.
                Tag(text: status.word, color: .red, isStrong: true)
                    .accessibilityIdentifier("stopStatus-\(stop.station.rawValue)")
            }
            Spacer()
            if stop.status != nil {
                // No train stops here: the schedule's time, struck through.
                Text(model.clock(TrainStops.scheduled(stop.time, lateBy: lateBy) ?? stop.time))
                    .strikethrough()
                    .foregroundStyle(.secondary)
            } else if let scheduled = TrainStops.scheduled(stop.time, lateBy: lateBy) {
                Text(model.clock(scheduled))
                    .strikethrough()
                    .foregroundStyle(.yellow.opacity(0.7))
                Text(model.clock(stop.time))
                    .fontWeight(.semibold)
                    .foregroundStyle(.yellow)
            } else {
                if stop.isScheduleOnly {
                    // After a closed stop, with no live word on this train: the
                    // schedule's time, said to be that.
                    Text(TrainStops.scheduledWord)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text(model.clock(stop.time))
                    .foregroundStyle(
                        TrainStops.timeStandsOut(
                            isEnd: stop.isEnd,
                            isFavorite: isFavorite
                        ) ? .primary : .secondary
                    )
            }
        }
        .monospacedDigit()
        .padding(.vertical, Theme.Spacing.row)
        .overlay(alignment: .bottom) { Divider() }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(TrainStops.spoken(stop, time: model.clock(stop.time)))
    }
}

/// A month calendar for jumping the list to another day. It opens on the day being
/// viewed, which is highlighted; today keeps its own mark.
struct DateJumpView: View {
    let now: Date
    let onStay: () -> Void
    let onPick: (Date) -> Void

    @State private var date: Date

    init(
        now: Date,
        viewing: Date,
        onStay: @escaping () -> Void = {},
        onPick: @escaping (Date) -> Void
    ) {
        self.now = now
        self.onStay = onStay
        self.onPick = onPick
        _date = State(initialValue: viewing)
    }

    var body: some View {
        VStack(spacing: 8) {
            DatePicker(
                "Date",
                selection: $date,
                in: DateJump.range(now: now),
                displayedComponents: .date
            )
            .datePickerStyle(.graphical)
            .labelsHidden()
            .environment(\.timeZone, PathTime.calendar.timeZone)
            .environment(\.calendar, PathTime.calendar)
            .onChange(of: date) { _, picked in
                // Today lands on the next train; any other day on its first.
                onPick(DateJump.landing(picked: picked, now: now, moment: AppClock.now()))
            }
            HStack(spacing: 12) {
                // The calendar does not report a tap on the day it already shows, so
                // staying on that day has a button of its own.
                WideButton(title: DateJump.stayTitle(date), identifier: "stayOnDay") {
                    onStay()
                }
                WideButton(
                    title: "Back to now",
                    symbol: "clock.arrow.circlepath",
                    isProminent: true,
                    identifier: "calendarBackToNow"
                ) {
                    onPick(AppClock.now())
                }
            }
        }
    }
}
