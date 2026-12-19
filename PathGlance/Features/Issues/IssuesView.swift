import SwiftUI

/// The Issues tab: a tab per line, and under it the line drawn as its stops, each open
/// issue written out at the stop it names. Issues that name the line but no stop sit
/// above the stops; issues that name nothing sit under every tab; ended ones are one
/// row at the bottom.
struct IssuesView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var location: LocationService

    /// The tab that is underlined, and the page showing. They part only mid-swipe.
    @State private var chosen: IssueTab?
    @State private var page: IssueTab?
    /// Where a swipe between the pages has the pager, for the tabs' underline.
    @State private var swipe = PagerProgress()
    /// The archive is this tab's own sheet. An issue's details are the app's shared one
    /// (`AppPopup.issue`), which lies over the archive when opened from there; closing
    /// it goes back to the list it came from.
    @State private var archive: ArchiveItem?

    private struct ArchiveItem: Identifiable {
        let id = "archive"
    }

    private var tabs: [IssueTab] { IssueBoard.tabs(order: model.lineOrder) }
    private var current: IssueTab { chosen ?? tabs.first ?? .journalSquare33 }
    private var station: Station { model.station(nearest: location.station) }

    private func tab(_ tab: IssueTab, issues: [Issue]) -> UnderlineTab<IssueTab> {
        let count = IssueBoard.count(tab, issues: issues, muted: model.mutedKinds)
        return UnderlineTab(
            id: tab,
            title: tab.title,
            detail: IssueBoard.countText(count),
            detailColor: count == 0 ? .green : .orange,
            spokenTitle: tab.spokenTitle
        )
    }

    var body: some View {
        let issues = model.boardIssues
        // The lines page sideways like the lines on the Trains tab.
        /* TODO: iOS-69 The second hand-made paging tab view (see TrainsView.pages for all three). Eager: HStack, ForEach over IssueTab
           (Identifiable), .id(tab), `chosen` and `page` kept in step by hand with UnderlineTabs. In FolledoUI this is the pager's default
           (eager); items need only be Hashable. */
        // The tab's full screen (`FullScreenView`): its header over the pages, which bring
        // their own scroll views (each takes the bottom room itself), on the page's colour.
        // The title and the line tabs are a bar over the pages: the issues scroll up under it and show through.
        FullScreenView(scrolls: false) {
            VStack(spacing: 0) {
                TabTitle(title: "Issues") {
                    // The same symbol as the Trains tab's button: both change how their
                    // tab looks. What a tap goes to is in the label and the explanation.
                    RoundButton(
                        symbol: HeaderSymbol.look,
                        label: model.issuesAsList ? "Show issues by stop" : "Show issues as a list",
                        identifier: "issuesViewToggle"
                    ) {
                        withMotion(Theme.Motion.content) { model.issuesAsList.toggle() }
                    }
                    .infoPopover(
                        "List or stops",
                        "Switches between each line drawn as its stops and a plain list of its issues, newest first.",
                        "The app remembers which you chose."
                    )
                }
                UnderlineTabs(
                    tabs: tabs.map { tab($0, issues: issues) },
                    selection: current,
                    progress: swipe
                ) { picked in
                    chosen = picked
                    withMotion(Theme.Motion.page) { page = picked }
                }
                .padding(.horizontal, Theme.Spacing.contentSide)
                .padding(.top, Theme.Spacing.sm)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("issueTabs")
            }
        } content: {
            ScrollView(.horizontal) {
                HStack(spacing: 0) {
                    ForEach(tabs) { tab in
                        IssueLinePage(
                            tab: tab,
                            issues: issues,
                            station: station,
                            muted: model.mutedKinds,
                            asList: model.issuesAsList,
                            archivedCount: model.archivedIssues.count,
                            resets: model.resetCount[.issues] ?? 0
                        ) {
                            model.present(.issue($0))
                        } openArchive: {
                            archive = ArchiveItem()
                        } refresh: {
                            await model.refreshIssues()
                        }
                        .containerRelativeFrame(.horizontal)
                        .id(tab)
                    }
                }
                .scrollTargetLayout()
            }
            // The system's own paging, on its side too (see `TrainsView.pages`, 2026-12-13).
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $page)
            .scrollIndicators(.hidden)
            // One page at a time, with the phone on its side too (see `TrainsView.pages`).
            .clippedSideways()
            // The tabs' underline follows a swipe as it happens (`TabSlide`).
            .pagerProgress(swipe, pages: tabs.count)
            // Turned or resized, back to the line underlined (`PagerTurn`, 2026-12-13).
            .pagerKeepsSelection(current, progress: swipe)
            .onScrollPhaseChange { _, phase in
                if phase == .idle, let landed = swipe.landed(
                    page: page,
                    selection: current
                ) { chosen = landed }
            }
            // The line last looked at comes back at launch, and is remembered as it changes.
            .onAppear {
                if chosen == nil, let last = model.remembered.issueTab, tabs.contains(last) {
                    chosen = last
                    page = last
                }
            }
            .onChange(of: chosen) { _, tab in
                if let tab { model.remember(issueTab: tab) }
            }
        }
        .onChange(of: model.resetCount[.issues]) {
            archive = nil
        }
        .appSheet(item: $archive, isCovered: model.popup != nil) { _ in
            "Archived"
        } content: { _ in
            IssueArchiveList(
                issues: model.archivedIssues,
                muted: model.mutedKinds
            ) { model.present(.issue($0)) }
        }
    }
}

/// One tab's page: its line or lines, then what fits no line, then the archive.
private struct IssueLinePage: View {
    let tab: IssueTab
    let issues: [Issue]
    let station: Station
    let muted: Set<IssueKind>
    /// A plain list of the tab's issues instead of its lines drawn as stops.
    let asList: Bool
    let archivedCount: Int
    let resets: Int
    let open: (Issue) -> Void
    let openArchive: () -> Void
    let refresh: () async -> Void

    var body: some View {
        let other = IssueBoard.other(issues)
        ScrollViewReader { reader in
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                    Color.clear
                        .frame(height: 0)
                        .id("top")
                    if asList {
                        IssueListCard(
                            issues: IssueBoard.list(tab, issues: issues),
                            muted: muted,
                            open: open
                        )
                    }
                    ForEach(asList ? [] : tab.lines, id: \.self) { code in
                        let strip = IssueBoard.strip(code, issues: issues)
                        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                            // One line needs no name: the tab says it.
                            if tab.lines.count > 1 {
                                HStack(spacing: 6) {
                                    SplitRing(
                                        colors: strip.lines.map(\.color),
                                        lineWidth: Theme.Size.dot / 2
                                    ).frame(width: Theme.Size.dot, height: Theme.Size.dot)
                                    Text(IssueBoard.name(of: code))
                                }
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.secondary)
                                .padding(.leading, Theme.Spacing.xs)
                                .accessibilityElement(children: .combine)
                                .accessibilityAddTraits(.isHeader)
                            }
                            IssueStripCard(
                                strip: strip,
                                station: station,
                                muted: muted,
                                open: open
                            )
                        }
                    }
                    if !other.isEmpty {
                        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                            Text("Other")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.secondary)
                                .padding(.leading, Theme.Spacing.xs)
                                .accessibilityAddTraits(.isHeader)
                            VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                                ForEach(other) { issue in
                                    IssueEntry(
                                        issue: issue,
                                        isMuted: issue.isSilenced(by: muted),
                                        name: "otherIssue",
                                        open: open
                                    )
                                }
                            }
                            .padding(Theme.Spacing.contentSide)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .card()
                        }
                        .infoPopover(
                            "Other",
                            "PATH's wording for these names no line and no station, so they are listed under every line."
                        )
                    }
                    OpenRow(
                        title: "Archived",
                        value: IssueBoard.archivedText(archivedCount),
                        action: openArchive
                    )
                    .padding(.horizontal, Theme.Spacing.contentSide)
                    .padding(.vertical, Theme.Spacing.row)
                    .card()
                    .accessibilityIdentifier("archivedRow")
                }
                .padding(.horizontal, Theme.Spacing.contentSide)
                // One vertical padding under the line tabs, as under every header.
                .firstUnderGlassHeader()
            }
            .refreshable { await refresh() }
            .underGlassHeader()
            // The room under the last card: the top padding above the tab bar, or above
            // whatever stands higher at the bottom (`BottomRoom`). 24 until 2026-12-13.
            .bottomRoom()
            .onChange(of: resets) {
                withMotion(Theme.Motion.scroll) { reader.scrollTo("top", anchor: .top) }
            }
        }
    }
}

/// A tab's issues as a plain list, newest first.
private struct IssueListCard: View {
    let issues: [Issue]
    let muted: Set<IssueKind>
    let open: (Issue) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            if issues.isEmpty {
                Label("Good service", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.green)
            }
            ForEach(Array(issues.enumerated()), id: \.element.id) { index, issue in
                if index > 0 { Divider() }
                IssueEntry(
                    issue: issue,
                    isMuted: issue.isSilenced(by: muted),
                    name: "listIssue",
                    open: open
                )
            }
        }
        .padding(Theme.Spacing.contentSide)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

/// A line as a card: how it is doing, anything about the whole line, then its stops on a rail.
struct IssueStripCard: View {
    let strip: IssueStrip
    let station: Station
    let muted: Set<IssueKind>
    let open: (Issue) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            if strip.issues.isEmpty {
                Label("Good service", systemImage: "checkmark.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.green)
                    .accessibilityIdentifier("goodService-\(strip.code)")
            }
            if !strip.wholeLine.isEmpty {
                VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                    Text("Whole line")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(strip.wholeLine) { issue in
                        IssueEntry(
                            issue: issue,
                            isMuted: issue.isSilenced(by: muted),
                            name: "lineIssue",
                            open: open
                        )
                    }
                }
                Divider()
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(strip.stops.enumerated()), id: \.element.id) { index, stop in
                    IssueStopRow(
                        stop: stop,
                        lineColors: strip.lines.map(\.color),
                        isYou: stop.station == station,
                        muted: muted,
                        isFirst: index == 0,
                        isLast: index == strip.stops.count - 1,
                        open: open
                    )
                }
            }
        }
        .padding(Theme.Spacing.contentSide)
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

/// One stop on the rail: a quiet name, or the name and every issue there.
private struct IssueStopRow: View {
    let stop: IssueStop
    /// The line's colour, or the two of the combined service, the strip's own first.
    let lineColors: [Color]
    let isYou: Bool
    let muted: Set<IssueKind>
    let isFirst: Bool
    let isLast: Bool
    let open: (Issue) -> Void

    /// The marker takes the colour of the first issue that is not muted.
    private var markerColor: Color? {
        stop.marked(muted: muted)?.color
    }

    var body: some View {
        let hasIssues = !stop.issues.isEmpty
        VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
            HStack(spacing: Theme.Spacing.sm) {
                Text(stop.station.name)
                    .font(.subheadline)
                    .fontWeight(hasIssues || isYou || stop.status != nil ? .semibold : .regular)
                    .foregroundStyle(
                        hasIssues || isYou || stop.status != nil ? .primary : .secondary
                    )
                if isYou {
                    Tag(text: "You", color: Theme.Colors.brand, isStrong: true)
                        .accessibilityLabel("Your station")
                }
                if let word = stop.statusWord(muted: muted) {
                    Tag(text: word, color: .red, isStrong: true)
                        .accessibilityIdentifier("stopStatus-\(stop.station.rawValue)")
                }
            }
            .accessibilityElement(children: .combine)
            ForEach(stop.issues) { issue in
                IssueEntry(
                    issue: issue,
                    isMuted: issue.isSilenced(by: muted),
                    name: "stopIssue",
                    open: open
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, Theme.Spacing.railIndent)
        .padding(.bottom, isLast ? 0 : (hasIssues ? Theme.Spacing.lg : Theme.Spacing.md))
        // The rail: the line in its map colour for the height of this stop, half and half
        // for the combined service, its marker at the top. A stop without an issue is a
        // ring in the line's colour; a stop with one is a filled disc in the colour of
        // the issue's kind, a little larger, with the card's colour around it: filled
        // against hollow, so a delay's yellow on the yellow line still reads as an issue.
        .overlay(alignment: .topLeading) {
            ZStack(alignment: .top) {
                SplitRail(colors: lineColors, width: lineColors.count > 1 ? 4 : 3)
                    .padding(.top, isFirst ? Theme.Spacing.sm : 0)
                    .opacity(isFirst && isLast ? 0 : 1)
                if let markerColor {
                    Circle()
                        .fill(markerColor)
                        .overlay { Circle().strokeBorder(
                            Color(.secondarySystemGroupedBackground),
                            lineWidth: 2
                        ) }
                        .frame(width: 18, height: 18)
                        .padding(.top, Theme.Spacing.hairline)
                } else {
                    SplitRing(
                        colors: lineColors,
                        lineWidth: 2.5,
                        fill: Color(.secondarySystemGroupedBackground)
                    )
                    .frame(width: 14, height: 14)
                    .padding(.top, Theme.Spacing.nudge)
                }
            }
            .frame(width: 18)
            .frame(maxHeight: isLast ? 19 : .infinity, alignment: .top)
            .offset(x: -2)
            .accessibilityHidden(true)
        }
    }
}

/// An issue written out where it applies: what it is, then every update PATH sent,
/// newest first. Tapping it opens the issue's sheet.
private struct IssueEntry: View {
    let issue: Issue
    let isMuted: Bool
    /// The start of its accessibility identifier: where on the page it sits.
    let name: String
    let open: (Issue) -> Void

    @ScaledMetric(relativeTo: .footnote) private var timeWidth: CGFloat = 62
    @Environment(\.dynamicTypeSize) private var textSize

    /// When an update was sent: the time alone today, the date above the time before then.
    @ViewBuilder
    private func stamp(_ date: Date) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(PathFormat.stampLines(date, now: AppClock.now()), id: \.self) { line in
                Text(line)
            }
        }
        .monospacedDigit()
        .foregroundStyle(.secondary)
    }

    var body: some View {
        Button {
            open(issue)
        } label: {
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Image(systemName: issue.symbolName)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(issue.color)
                        .accessibilityLabel(issue.kind.title)
                    Text(issue.title)
                        .font(.subheadline.weight(.semibold))
                        .multilineTextAlignment(.leading)
                    if isMuted {
                        Image(systemName: "bell.slash.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .accessibilityLabel("Muted")
                    }
                    Spacer(minLength: Theme.Spacing.sm)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
                // Newest first, as PATH's own page lists them.
                ForEach(issue.updates.reversed()) { update in
                    Group {
                        if textSize.isAccessibilitySize {
                            // Large text: the time goes above what PATH said.
                            VStack(alignment: .leading, spacing: 0) {
                                stamp(update.date)
                                Text(update.body)
                            }
                        } else {
                            HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.sm) {
                                // The date over the time, not beside it: one narrow
                                // column, and the words beside it keep their width.
                                stamp(update.date)
                                    .frame(minWidth: timeWidth, alignment: .leading)
                                    .fixedSize()
                                Text(update.body)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }
                    .font(.footnote)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows the issue")
        .accessibilityIdentifier("\(name)-\(issue.id)")
    }
}

/// Ended issues: one group per day, most recent day and end time first.
private struct IssueArchiveList: View {
    let issues: [Issue]
    let muted: Set<IssueKind>
    let open: (Issue) -> Void

    var body: some View {
        LazyVStack(alignment: .leading, spacing: Theme.Spacing.lg) {
            if issues.isEmpty {
                Label("Nothing archived yet", systemImage: "archivebox")
                    .foregroundStyle(.secondary)
            }
            ForEach(IssueBoard.archiveDays(issues), id: \.day) { entry in
                VStack(alignment: .leading, spacing: Theme.Spacing.sm) {
                    Text(IssueBoard.archiveTitle(day: entry.day))
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.secondary)
                        .accessibilityAddTraits(.isHeader)
                    VStack(alignment: .leading, spacing: Theme.Spacing.md) {
                        ForEach(entry.issues) { issue in
                            IssueRow(issue: issue, isMuted: issue.isSilenced(by: muted), open: open)
                                .accessibilityIdentifier("archivedIssue-\(issue.id)")
                        }
                    }
                }
            }
        }
        .accessibilityIdentifier("archiveList")
    }
}
