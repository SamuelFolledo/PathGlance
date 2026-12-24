import Combine
import SwiftUI

/// Which count row was opened for typing, by its id.
private final class TypingSignal {
    let started = PassthroughSubject<String, Never>()
    /// The row opened while the keypad was still down: it is shown when the keypad's
    /// height is known.
    var waiting: String?
    /// Each page's bottom inset as it last said: the tab bar's, or the keypad's with it.
    var bottomInset: [WidgetShape: CGFloat] = [:]
}

/// One card of a preset carousel.
private struct PresetCard<Look>: Identifiable {
    let id: String
    let name: String
    let look: Look
    /// It differs from the way the preset is built.
    let isEdited: Bool
    /// It holds changes that were not saved, and is not the one being viewed.
    let isUnsaved: Bool
}

/// The Widget tab: the three lock screen widgets as they will look, and everything that
/// changes them. Underline tabs pick the shape; under them the preview is a carousel of
/// that shape's presets. Edits change the preset being viewed and show in its preview at
/// once; they reach the real widget on Save, which also puts that widget on this preset.
/// A preset left behind keeps its unsaved changes and is marked. The gear button opens
/// the settings that are not about the widgets.
struct WidgetView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var location: LocationService
    /// Which count holds the keypad: Save and Cancel put it away.
    @EnvironmentObject private var counts: CountEditSession
    @StateObject private var feed = PreviewFeed()
    @State private var showsSettings: SettingsItem?
    /// Says which count row has just been opened for typing, so its page brings it into
    /// view above the keypad. A signal and not view state: nothing is drawn again for it.
    @State private var typing = TypingSignal()
    /// The shape whose tab is underlined, and the page showing. They part only mid-swipe.
    @State private var shape = WidgetShape.rectangle
    @State private var page: WidgetShape? = .rectangle
    @State private var restoredShape = false
    /// Where a swipe between the shapes has the pager, for the tabs' underline.
    @State private var swipe = PagerProgress()
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct SettingsItem: Identifiable {
        let id = "settings"
    }

    /// A phone on its side has too little height to give some of it up for good: the
    /// preset strip is a tall pinned part, released in compact height (`PinnedPart`).
    private var pinsPreview: Bool { PinnedPart.tall.isPinned(
        compactHeight: verticalSizeClass == .compact
    ) }

    private var titleRow: some View {
        TabTitle(title: "Widget") {
            RoundButton(
                symbol: HeaderSymbol.settings,
                label: "Settings",
                identifier: "settingsButton"
            ) { showsSettings = SettingsItem() }
                .infoPopover(
                    "Settings",
                    "Your station, location and muted issues, the lines you prefer, the schedule, text size and restoring defaults."
                )
        }
        // Opposite the Settings button: live or sample trains in the previews.
        .overlay(alignment: .leading) {
            liveSwitch
                .padding(.leading, Theme.Spacing.contentSide)
                // Clear of an iPad window's controls in the top leading corner (2026-12-12).
                // TODO: iOS-65 FolledoUI's header places its leading items clear of the window's corner itself.
                .containerCornerOffset(.leading, sizeToFit: true)
        }
    }

    var body: some View {
        // The shapes page sideways like the lines on the Trains tab. A swipe on a
        // carousel moves the carousel; a swipe anywhere under it changes the shape.
        /* TODO: iOS-69 The third hand-made paging tab view (see TrainsView.pages for all three). Eager: HStack over WidgetShape
           (Identifiable), .id(shape). Its tabs sit in a pinned strip with the previews, so the package pager must let the tabs be
           placed apart from the pages. Items need only be Hashable. */
        // The tab's full screen (`FullScreenView`): its header over the pages, which bring
        // their own scroll views (each takes the bottom room itself), on the page's colour.
        // The title and the shape tabs lie over the pages: the options scroll up under them, and the presets.
        FullScreenView(scrolls: false) {
            VStack(spacing: 0) {
                titleRow
                UnderlineTabs(
                    tabs: WidgetShape.allCases.map { UnderlineTab(
                        id: $0,
                        title: $0.name,
                        spokenTitle: "\($0.name) widget"
                    ) },
                    selection: shape,
                    progress: swipe
                ) { chosen in
                    shape = chosen
                    withMotion(Theme.Motion.page) { page = chosen }
                }
                .padding(.horizontal, Theme.Spacing.contentSide)
                .padding(.top, Theme.Spacing.sm)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("shapePicker")
            }
        } content: {
            ScrollView(.horizontal) {
                HStack(spacing: 0) {
                    ForEach(WidgetShape.allCases) { shape in
                        shapePage(shape)
                            .containerRelativeFrame(.horizontal)
                            .id(shape)
                    }
                }
                .scrollTargetLayout()
            }
            // The system's own paging, on its side too (as `TrainsView.pages`, 2026-12-13).
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $page)
            .scrollIndicators(.hidden)
            // One page at a time, with the phone on its side too (see `TrainsView.pages`).
            .clippedSideways()
            // The tabs' underline follows a swipe as it happens (`TabSlide`).
            .pagerProgress(swipe, pages: WidgetShape.allCases.count)
            // Turned or resized, back to the shape underlined (`PagerTurn`, 2026-12-13).
            .pagerKeepsSelection(shape, progress: swipe)
            .onScrollPhaseChange { _, phase in
                if phase == .idle, let landed = swipe.landed(
                    page: page,
                    selection: shape
                ) { shape = landed }
            }
            // The shape last looked at comes back at launch, and is remembered as it changes.
            .onAppear {
                guard !restoredShape else { return }
                restoredShape = true
                shape = model.remembered.widgetShape
                page = shape
            }
            .onChange(of: shape) { _, shape in model.remember(shape: shape) }
        }
        .environmentObject(feed)
        .task(id: model.station(nearest: location.station)) { await feed.refresh() }
        .onChange(of: model.showsLiveData, initial: true) { _, live in feed.usesSample = !live }
        // The previews keep time while the tab is open: "Now" turns into the next wait.
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(PreviewFeed.tickEvery))
                if !feed.usesSample { await feed.tick() }
            }
        }
        // Cancel and Save for the preset being viewed on the shape showing, while it is
        // not what that widget has saved: the tab's pinned footer, above the tab bar and
        // over the keypad while a count is typed. Neither touches another preset or shape.
        .pinnedFooter(
            id: "look",
            isShown: model.tab == .widget && model.showsSaveButtons(shape),
            buttons: [
                .cancel(id: "cancelLook", keyboardID: "countCancel") {
                    counts.finish()
                    withMotion(Theme.Motion.section) { model.cancelLook(shape) }
                },
                .save(id: "saveLook", keyboardID: "countSave") {
                    counts.finish()
                    withMotion(Theme.Motion.section) { model.saveLook(shape) }
                },
            ]
        )
        .appSheet(item: $showsSettings) { _ in
            "Settings"
        } content: { _ in
            SettingsSheet()
        }
        // A debug hook for pictures (`AppModel.showSettings`).
        .onChange(of: model.settingsRequests) { showsSettings = SettingsItem() }
    }

    /// One shape's page: its preset carousel held at the top, its options scrolling under.
    private func shapePage(_ shape: WidgetShape) -> some View {
        ScrollViewReader { reader in
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                    if !pinsPreview {
                        carousel(shape)
                            .padding(.horizontal, -Theme.Spacing.contentSide)
                            // A strip is drawn to the screen's edges; it only rests
                            // inside the page's sides (`StripRest`).
                            .outsidePageSides()
                            .padding(.bottom, -PageDotMetrics.reachBelow)
                    }
                    Color.clear
                        .frame(height: 0)
                        .id("top")
                    if !model.legendHidden {
                        legend(shape)
                    }
                    switch shape {
                    case .rectangle: rectangleOptions
                    case .round: roundOptions
                    case .inline: inlineOptions
                    }
                }
                .padding(.horizontal, Theme.Spacing.contentSide)
                // One vertical padding under the dots, as under every header. The pinned
                // strip ends with the room its dots' touch reaches down into, which the
                // strip's style counts off (`StripMetrics.fade.tail`).
                .firstUnderGlassHeader(
                    style: pinsPreview ? StripMetrics.fade : .standard,
                    hasBar: pinsPreview
                )
                // Every row a setting adds or takes away slides, and the rows under it
                // move to make room, whichever control made the change.
                // One row takes the shortest time; a control that moves several says
                // how many itself (`withMotion`) and is left its longer one.
                .transaction(value: lookKey(shape)) { change in
                    if reduceMotion {
                        change.animation = nil
                    } else if change.animation == nil {
                        change.animation = Theme.Motion.row
                    }
                }
            }
            // The presets stay put under the tabs, so every change is seen as it is
            // made. One fade runs from the top of the screen to a little under the dots,
            // which are the last pinned thing. The strip's last `reachBelow` points are
            // only room for a touch on a dot, so the fade is measured from the dots and
            // not from the strip's lower edge (`StripMetrics.fade`).
            .underGlassHeader(style: pinsPreview ? StripMetrics.fade : .standard) {
                if pinsPreview {
                    carousel(shape)
                        .padding(.top, Theme.Spacing.xs)
                        // Said here as well as on the tab's page (`ContentView.page`): from
                        // there it does not reach the pinned bar, and a preset card stayed
                        // in the accessibility tree, at its place, while another tab
                        // showed (seen in a UI test's tree, 2026-12-24; as `TrainListPage`).
                        .accessibilityHidden(model.tab != .widget)
                }
            }
            // The room under the last option: the top padding above Cancel and Save, the
            // tab bar or whatever stands highest at the bottom (`BottomRoom`). A fixed 80
            // until 2026-12-13.
            .bottomRoom()
            // A count is being typed: its row is brought, once, to the middle of the
            // room left between the pinned strip and the Cancel and Save bar over the
            // keypad. The scroll waits until the page has been told how high the keypad
            // will stand (its bottom inset grows in one step as the keypad starts to
            // rise), so it goes straight to where the row will rest; the bar's room is
            // held from the start, so the bar appearing later moves nothing.
            .onReceive(typing.started) { row in
                guard WidgetShape.allCases.first(
                    where: { WidgetWords.countRows($0).contains(row) }
                ) == shape else { return }
                if WidgetWords.keypadIsUp(bottomInset: typing.bottomInset[shape] ?? 0) {
                    show(row, in: reader)
                } else {
                    typing.waiting = row
                }
            }
            .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.bottom } action: { inset in
                typing.bottomInset[shape] = inset
                if WidgetWords.keypadIsUp(bottomInset: inset), let row = typing.waiting, WidgetWords.countRows(shape).contains(row) {
                    typing.waiting = nil
                    show(row, in: reader)
                }
            }
            .onChange(of: model.resetCount[.widget]) {
                showsSettings = nil
                withMotion(Theme.Motion.scroll) { reader.scrollTo("top", anchor: .top) }
            }
        }
    }

    /// Scrolls a count row to the middle of what is left of the page while it is typed into.
    private func show(_ row: String, in reader: ScrollViewProxy) {
        withMotion(Theme.Motion.row) { reader.scrollTo(row, anchor: .center) }
    }

    /// Everything a shape's settings show, as one value: when it changes, rows may have
    /// come or gone.
    private func lookKey(_ shape: WidgetShape) -> AnyHashable {
        switch shape {
        case .rectangle: return AnyHashable(model.look)
        case .round: return AnyHashable(
            [AnyHashable(model.roundLook), AnyHashable(model.roundLine)]
        )
        case .inline: return AnyHashable(
            [AnyHashable(model.inlineLook), AnyHashable(model.inlineLine)]
        )
        }
    }

    // MARK: Live or sample data

    /// "Live", at the title's left: what the previews are drawn from. Off, which is how
    /// it starts, they show the same sample trains every time, so each preset reads as it
    /// was made to. On, they show what this phone's widgets would show right now.
    private var liveSwitch: some View {
        Button {
            withMotion(Theme.Motion.content) { model.showsLiveData.toggle() }
        } label: {
            // The word over the switch, one control: a tap on either flips it.
            VStack(spacing: 1) {
                Text("Live")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(
                        model.showsLiveData ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary)
                    )
                Toggle("Live", isOn: .constant(model.showsLiveData))
                    .labelsHidden()
                    .allowsHitTesting(false)
                    // A full-size switch would crowd the title.
                    .scaleEffect(0.7)
                    .frame(width: 44, height: 24)
            }
            .frame(minWidth: Theme.Size.roundButton, minHeight: Theme.Size.roundButton)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Show live data in the previews")
        .accessibilityValue(RowWords.switchValue(isOn: model.showsLiveData))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("showsLiveData")
        .infoPopover(
            "Live",
            "Off, the previews use the same sample trains every time, 4, 14 and 24 minutes away from Journal Square, so each preset shows what it was made to show.",
            "On, every preview shows exactly what the widget would show on this phone right now if you saved it.",
            "It changes only these previews. The widgets on your lock screen always show live data, whatever this is set to."
        )
    }

    // MARK: Legend

    /// What each mark in the widgets means, all of them at once in one grey banner. Its
    /// X puts the whole legend away for good.
    private func legend(_ shape: WidgetShape) -> some View {
        LegendBanner(items: WidgetWords.legend(shape)) {
            WidgetWords.legendTips($0.id, shape: shape)
        } dismiss: {
            withMotion(Theme.Motion.several) { model.legendHidden = true }
        }
        .infoPopover(
            "Legend",
            "What each mark in this widget means.",
            "The X closes it for good. Widget legend, under About in Settings, brings it back."
        )
    }

    // MARK: Carousels

    @ViewBuilder
    private func carousel(_ shape: WidgetShape) -> some View {
        // Each card is the widget at the size it has on the lock screen, spaced as the
        // lock screen spaces them (`StripMetrics`).
        let metrics = StripMetrics.make(
            shape,
            screenWidth: InlineRoom.screenWidth,
            screenHeight: InlineRoom.screenHeight,
            measured: SharedStore.measuredRoom(shape)
        )
        switch shape {
        case .rectangle:
            let cards = WidgetPreset.builtIn.map {
                PresetCard(
                    id: $0.id,
                    name: $0.name,
                    look: model.look(forPreset: $0.id),
                    isEdited: model.isEdited(preset: $0.id, shape: .rectangle),
                    isUnsaved: model.isUnsaved(preset: $0.id, shape: .rectangle)
                )
            }
            let outset = metrics.outlineOutset
            Carousel(
                items: cards,
                selection: selection(.rectangle),
                metrics: metrics,
                overflow: outset + 2,
                noun: "Preset",
                names: cards.map(\.name)
            ) { card, isSelected in
                VStack(spacing: 6 + outset) {
                    // The text stands straight on the strip, as it does on a wallpaper:
                    // the lock screen puts no card behind a widget. Only the chosen one
                    // is marked, by an outline a little outside its frame.
                    WidgetPreviewCard(look: card.look, isInteractive: isSelected, maxScale: 1)
                        .overlay {
                            PresetOutlineView(
                                outline: mark(card, isSelected).outline,
                                shape: RoundedRectangle(cornerRadius: WidgetView.cardRadius)
                            )
                            .padding(-outset)
                        }
                        .accessibilityHidden(!isSelected)
                    presetName(
                        mark(card, isSelected),
                        id: card.id,
                        isSelected: isSelected,
                        width: metrics.itemWidth
                    )
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("lockScreenPreview")
            .infoPopover(
                "Lock screen preview",
                "These are the widget at the size it has on your lock screen, two side by side as there. Tap one to choose it, or swipe for more presets.",
                "Live, at the top left, chooses between sample trains and your trains right now.",
                "On the chosen one, tap the top row to refresh it. On the lock screen, a line opens its trains.",
                "Changes you save stay with the preset. Restore preset, at the bottom, undoes them.",
                WidgetWords.unsavedTip()
            )
        case .round:
            let cards = RoundPreset.builtIn.map {
                PresetCard(
                    id: $0.id,
                    name: $0.name,
                    look: model.roundLook(forPreset: $0.id),
                    isEdited: model.isEdited(preset: $0.id, shape: .round),
                    isUnsaved: model.isUnsaved(preset: $0.id, shape: .round)
                )
            }
            Carousel(
                items: cards,
                selection: selection(.round),
                metrics: metrics,
                overflow: WidgetView.ringGap + 2,
                noun: "Preset",
                names: cards.map(\.name)
            ) { card, isSelected in
                VStack(spacing: 6 + WidgetView.ringGap) {
                    // Only the dim circle iOS draws, as on the lock screen: no card behind it.
                    RoundPreviewCard(look: card.look.resolved(rectangle: model.look))
                        .overlay {
                            // A ring a little outside the circle marks the chosen one.
                            PresetOutlineView(
                                outline: mark(card, isSelected).outline,
                                shape: Circle()
                            )
                            .padding(-WidgetView.ringGap)
                        }
                        .accessibilityHidden(!isSelected)
                    // A name may be wider than its circle; it has the gap to run into.
                    presetName(
                        mark(card, isSelected),
                        id: "round-\(card.id)",
                        isSelected: isSelected,
                        width: metrics.pitch - 4
                    )
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("roundPreview")
            .infoPopover(
                "Round widget preview",
                "These are the one-slot widget at the size it has on your lock screen, four across as there. Tap one to choose it, or swipe for more presets.",
                "It follows one line, chosen under Line Format.",
                "Changes you save stay with the preset. Restore preset, at the bottom, undoes them.",
                WidgetWords.unsavedTip()
            )
        case .inline:
            let cards = InlinePreset.builtIn.map {
                PresetCard(
                    id: $0.id,
                    name: $0.name,
                    look: model.inlineLook(forPreset: $0.id),
                    isEdited: model.isEdited(preset: $0.id, shape: .inline),
                    isUnsaved: model.isUnsaved(preset: $0.id, shape: .inline)
                )
            }
            let outset = metrics.outlineOutset
            // Room above and below the line makes the strip tall enough to swipe with
            // ease (the line alone is 28 points), and holds the chosen one's outline.
            Carousel(
                items: cards,
                selection: selection(.inline),
                metrics: metrics,
                overflow: StripMetrics.inlineOverflow,
                noun: "Preset",
                names: cards.map(\.name)
            ) { card, isSelected in
                VStack(spacing: 6) {
                    // Plain text on the strip, as above the lock screen's clock.
                    InlinePreviewCard(look: card.look)
                        .padding(.vertical, StripMetrics.inlinePadding)
                        .overlay {
                            // The chosen one is outlined, as on the other shapes.
                            PresetOutlineView(
                                outline: mark(card, isSelected).outline,
                                shape: RoundedRectangle(cornerRadius: WidgetView.cardRadius)
                            )
                            .padding(.horizontal, -outset)
                        }
                        .accessibilityHidden(!isSelected)
                    presetName(
                        mark(card, isSelected),
                        id: "inline-\(card.id)",
                        isSelected: isSelected,
                        width: metrics.itemWidth
                    )
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("inlinePreview")
            .infoPopover(
                "Inline preview",
                "This is the line above the lock screen clock, at its real size. iOS keeps a short date in front and sets the line in its own font, size and weight, so this widget has no font settings.",
                "Tap one to choose it, or swipe for another preset. It follows one line, chosen under Line Format.",
                "Changes you save stay with the preset. Restore preset, at the bottom, undoes them.",
                WidgetWords.unsavedTip()
            )
        }
    }

    /// The corners of the chosen Rectangle card's outline, and how far outside its
    /// circle the chosen Round card's ring is drawn.
    private static let cardRadius: CGFloat = 14
    private static let ringGap: CGFloat = 5

    /// How a card is marked: viewed, holding unsaved changes, edited (`WidgetWords.presetMark`).
    private func mark<Look>(
        _ card: PresetCard<Look>,
        _ isSelected: Bool
    ) -> WidgetWords.PresetMark {
        WidgetWords.presetMark(
            card.name,
            isViewed: isSelected,
            isEdited: card.isEdited,
            isUnsaved: card.isUnsaved
        )
    }

    /// The preset being viewed. Turning to another leaves this one its unsaved changes.
    private func selection(_ shape: WidgetShape) -> Binding<String> {
        Binding {
            model.presetID(shape)
        } set: { id in
            withMotion(Theme.Motion.section) { model.selectPreset(id, shape: shape) }
        }
    }

    /// A preset's name under its card: in the tint color when it is the chosen one.
    private func presetName(
        _ mark: WidgetWords.PresetMark,
        id: String,
        isSelected: Bool,
        width: CGFloat
    ) -> some View {
        HStack(spacing: Theme.Spacing.xs) {
            if mark.showsDot {
                Circle()
                    .fill(PresetOutlineView<Circle>.unsavedColor)
                    .frame(width: 6, height: 6)
            }
            Text(mark.text)
                .font(.footnote.weight(isSelected ? .bold : .medium))
                .foregroundStyle(
                    isSelected ? AnyShapeStyle(Theme.Colors.brand) : AnyShapeStyle(.secondary)
                )
                .lineLimit(1)
                // A long name with "Edited" or "Unsaved" after it is shrunk before it is cut.
                .minimumScaleFactor(0.6)
        }
        .frame(width: width)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(mark.spoken)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("preset-\(id)")
    }

    // MARK: Options

    private var station: Station { model.station(nearest: location.station) }

    /// What a Rectangle option does, for its long-press explanation: the widget's lines
    /// with the option off and on, the difference in red and green. `set` is handed `false`
    /// for the first and `true` for the second.
    private func effect(
        _ set: @escaping (inout WidgetStyle, Bool) -> Void
    ) -> () -> [AttributedString] {
        {
            let looks = WidgetWords.pair(model.look) { look, isOn in set(&look.style, isOn) }
            return TextDiff.merged(
                from: feed.lines(model: model, station: station, look: looks.off),
                to: feed.lines(model: model, station: station, look: looks.on)
            )
        }
    }

    private func roundEffect(
        _ set: @escaping (inout RoundLook, Bool) -> Void
    ) -> () -> [AttributedString] {
        {
            let looks = WidgetWords.pair(model.roundLook, set)
            return TextDiff.merged(
                from: feed.lines(model: model, station: station, look: looks.off),
                to: feed.lines(model: model, station: station, look: looks.on)
            )
        }
    }

    private func inlineEffect(
        _ set: @escaping (inout InlineLook, Bool) -> Void
    ) -> () -> [AttributedString] {
        {
            let looks = WidgetWords.pair(model.inlineLook, set)
            return TextDiff.merged(
                from: feed.lines(model: model, station: station, look: looks.off),
                to: feed.lines(model: model, station: station, look: looks.on)
            )
        }
    }

    @ViewBuilder
    private var rectangleOptions: some View {
        FoldCard(id: "widget-font", title: "Font", value: model.fontStyle.name) {
            ForEach(WidgetFontStyle.allCases) { style in
                RadioRow(isSelected: model.fontStyle == style) {
                    model.fontStyle = style
                } label: {
                    // Each font is named in itself, with a sample line.
                    VStack(alignment: .leading, spacing: 2) {
                        Text(style.name)
                            .font(style.font(size: 17, weight: .semibold))
                        Text("33rd 7:16, 7:30, 7:50")
                            .font(style.font(size: 15))
                            .foregroundStyle(.secondary)
                    }
                }
                .infoPopover(
                    style.name,
                    "Sets the typeface of the whole Rectangle widget.",
                    "Round can follow it or keep its own, under its Font."
                )
                .accessibilityIdentifier("font-\(style.rawValue)")
            }
        }
        fontStyleCard(
            fold: "widget-fontstyle",
            prefix: "",
            summary: model.widgetStyle.fontStyleSummary,
            stations: model.widgetStyle.boldStations,
            times: model.widgetStyle.boldTimes,
            stationsTip: "The station in the top row and each line's name are drawn bold, so the eye finds the line first.",
            timesTip: "Clock times and waits are drawn bold too. Bold text is wider, so a line may hold one train fewer."
        ) { stations in
            model.widgetStyle.boldStations = stations
        } setTimes: { times in
            model.widgetStyle.boldTimes = times
        }
        FoldCard(id: "widget-size", title: "Font Size", value: model.widgetStyle.density.name) {
            ForEach(WidgetDensity.allCases) { density in
                RadioRow(isSelected: model.widgetStyle.density == density) {
                    model.widgetStyle.density = density
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(density.name)
                        Text(density.detail)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .infoPopover(
                    density.name,
                    density.detail + ".",
                    "Larger text shows fewer trains. A line is made a little smaller before a train is dropped."
                )
                .accessibilityIdentifier("size-\(density.rawValue)")
            }
        }
        timesCard(
            prefix: "",
            fold: "widget-times",
            countsMinutes: model.widgetStyle.showsMinutes,
            clockTips: ["Each line lists when its trains leave: 9:20, 9:40.", "Its own options show under it while it is chosen."],
            minutesTips: ["Each line counts the time until its trains: 4 min, 14, 24.", "A wait is never mixed with a clock time: an hour or more away is written 1 hr 5 min."],
            effect: effect { style, minutes in style.showsMinutes = minutes }
        ) { minutes in
            model.widgetStyle.showsMinutes = minutes
        } clock: {
            CheckRow(isOn: model.widgetStyle.showsPeriod) {
                model.widgetStyle.showsPeriod.toggle()
            } label: {
                rowLabel(
                    "Show AM and PM",
                    note: SettingNotes.timeFormat(
                        needsClock: true,
                        countsMinutes: model.widgetStyle.showsMinutes
                    )
                )
            }
            .infoPopover(
                "Show AM and PM",
                tips: ["Adds AM or PM after each line's last time.", "Where the times cross noon or midnight, each side ends with its own."],
                effect: effect { style, isOn in style.showsPeriod = isOn }
            )
            .accessibilityIdentifier("showsPeriod")
            CheckRow(isOn: model.widgetStyle.periodOnEvery) {
                model.widgetStyle.periodOnEvery.toggle()
            } label: {
                rowLabel(
                    "Show AM and PM after every time",
                    example: "11:50 PM, 12:10 AM",
                    note: SettingNotes.periodOnEvery(model.widgetStyle)
                )
            }
            .dependent(on: model.widgetStyle.showsPeriod)
            .infoPopover(
                "Show AM and PM after every time",
                tips: ["AM or PM follows every time, not only the last on the line.", "Nothing is left to work out late at night, but each time is longer, so a line holds fewer trains.",
                "It is used while Show AM and PM is on."],
                effect: effect { style, isOn in style.periodOnEvery = isOn }
            )
            .accessibilityIdentifier("periodOnEvery")
            CheckRow(isOn: model.widgetStyle.showArrival) {
                model.widgetStyle.showArrival.toggle()
            } label: {
                rowLabel(
                    "Show the arrival at the last stop",
                    note: SettingNotes.timeFormat(
                        needsClock: true,
                        countsMinutes: model.widgetStyle.showsMinutes
                    )
                )
            }
            .infoPopover(
                "Show the arrival at the last stop",
                tips: ["Adds when the first train on each line reaches its last stop.", "Shown with an arrow after the first time only: 7:16→7:35, 7:30."],
                effect: effect { style, isOn in style.showArrival = isOn }
            )
            .accessibilityIdentifier("showArrival")
        } minutes: {
            unitRows(
                id: "showsUnits",
                shows: model.widgetStyle.showsUnits,
                style: model.widgetStyle.unitStyle,
                note: SettingNotes.timeFormat(
                    needsClock: false,
                    countsMinutes: model.widgetStyle.showsMinutes
                ),
                styleNote: SettingNotes.unitStyle(
                    countsMinutes: model.widgetStyle.showsMinutes,
                    showsUnits: model.widgetStyle.showsUnits
                ),
                effect: effect { style, isOn in style.showsUnits = isOn }
            ) {
                model.widgetStyle.showsUnits.toggle()
            } choose: {
                model.widgetStyle.unitStyle = $0
            }
            rideRow(
                isOn: model.widgetStyle.showsRide,
                id: "showsRide",
                note: SettingNotes.timeFormat(
                    needsClock: false,
                    countsMinutes: model.widgetStyle.showsMinutes
                ),
                effect: effect { style, isOn in style.showsRide = isOn }
            ) {
                model.widgetStyle.showsRide.toggle()
            }
        }
        FoldCard(
            id: "widget-trains",
            title: "Train Format",
            value: model.widgetStyle.trainSummary
        ) {
            trainsRow(
                id: "maxTimesStepper",
                count: $model.widgetStyle.maxTimes,
                saved: savedRectangle.style.maxTimes,
                most: Board.mostPerLine,
                tips: ["The most trains each line names, from 1 to 8.",
                       "Fewer show when fewer fit: the text is made a little smaller before a train is dropped.",
                       "With one line that fills the room, it is the most trains over all its rows.",
                       "Where your station has fewer lines than you asked for, the first fills the free rows with as many trains as there is room for, whatever this is set to."]
            )
            CheckRow(isOn: model.widgetStyle.skipNext) {
                model.widgetStyle.skipNext.toggle()
            } label: {
                Text("Skip the next train")
            }
            .infoPopover(
                "Skip the next train",
                tips: ["Each line starts from its second train.", "For when the walk to the station is too long to catch the next one.", "The last train of the night still shows."],
                effect: effect { style, isOn in style.skipNext = isOn }
            )
            .accessibilityIdentifier("skipNext")
            compactRow(
                isOn: model.widgetStyle.isCompact,
                id: "compress",
                effect: effect { style, isOn in style.isCompact = isOn }
            ) {
                model.widgetStyle.isCompact.toggle()
            }
        }
        FoldCard(id: "widget-show", title: "Line Format", value: model.widgetStyle.lineSummary) {
            // 1 to 3 on every preset, and the number set, not the number drawn: the
            // station takes priority for the room it needs, and the note says so.
            linesRow(
                id: "linesStepper",
                count: Binding { model.widgetStyle.linesSet } set: { lines in model.widgetStyle.lines = lines },
                saved: savedRectangle.style.linesSet,
                most: WidgetStyle.mostLines,
                note: SettingNotes.lines(model.widgetStyle),
                tips: ["How many of your station's lines the widget shows, each on its own row: 1, 2 or 3.",
                       "The station row takes priority for the room it needs: while it is shown, two lines fit. So does Extra large text.",
                       "The number you set is kept. The widget shows what fits, and shows the rest as soon as there is room.",
                       "The lines come in the order under Lines preferred in Settings. With 1, it is the first of them."],
                effect: effect { style, isOn in style.lines = isOn ? WidgetStyle.mostLines : 1 }
            )
            CheckRow(isOn: model.widgetStyle.fillsRoom) {
                model.widgetStyle.fillsRoom.toggle()
            } label: {
                rowLabel(
                    "Fill the room with more trains",
                    note: SettingNotes.fill(model.widgetStyle)
                )
            }
            .infoPopover(
                "Fill the room with more trains",
                tips: ["Rows left free are filled by the first line carrying on with its later trains, without repeating its name.",
                "With Number of lines to show at 1, that line runs on over every row there is: two with the station shown, three with it hidden. It names up to the Number of trains to show, under Train Format.",
                "Where your station has fewer lines than you asked for, the first line carries on over the rows the others would have had.",
                "Off, every line stays on one row. Choose a larger Font Size to use the room that leaves."],
                effect: effect { style, isOn in style.fillsRoom = isOn }
            )
            .accessibilityIdentifier("fillsRoom")
        }
        FoldCard(id: "widget-layout", title: "Layout", value: model.widgetStyle.layoutSummary) {
            CheckRow(isOn: model.widgetStyle.showsHeader) {
                if model.widgetStyle.showsHeader {
                    model.ask(WidgetWords.hideHeaderGuide { model.widgetStyle.showsHeader = false })
                } else {
                    model.widgetStyle.showsHeader = true
                }
            } label: {
                Text("Show the station from")
            }
            .infoPopover(
                "Show the station from",
                tips: ["The top row: the station the trains leave from at the left, when the widget last updated at the right.",
                "Tapping that row on the lock screen refreshes the widget.",
                "It takes priority for the room it needs: while it is shown the widget has two rows of trains, and three with it hidden.",
                "Off, two lines stand further apart."],
                effect: effect { style, isOn in style.showsHeader = isOn }
            )
            .accessibilityIdentifier("showsHeader")
        }
        restoreButton(.rectangle)
    }

    /// Puts the preset in hand back the way it is built.
    private func restoreButton(_ shape: WidgetShape) -> some View {
        let canRestore = model.canRestorePreset(shape)
        return HoldSafeButton {
            withMotion(Theme.Motion.section) { model.restorePreset(shape) }
        } label: {
            Label("Restore preset", systemImage: "arrow.counterclockwise")
                .frame(maxWidth: .infinity)
                .padding(Theme.Spacing.contentSide)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .foregroundStyle(canRestore ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
        .card()
        .disabled(!canRestore)
        .accessibilityIdentifier(WidgetWords.restoreIdentifier(shape))
        .infoPopover(
            "Restore preset",
            "Puts this preset back the way it came, undoing your changes to it.",
            "Like any change, it reaches the widget when you tap Save."
        )
    }

    // MARK: Round

    @ViewBuilder
    private var roundOptions: some View {
        FoldCard(
            id: "round-font",
            title: "Font",
            value: WidgetWords.sourceValue(
                usesRectangle: model.roundLook.usesRectangleFont,
                own: model.roundLook.font.name
            )
        ) {
            sourceRows(
                id: "roundFontSource",
                what: "font",
                usesRectangle: model.roundLook.usesRectangleFont,
                rectangleValue: model.fontStyle.name
            ) {
                model.roundLook.usesRectangleFont = $0
            } own: {
                ForEach(WidgetFontStyle.allCases) { style in
                    // Choosing one of its own is choosing its own.
                    RadioRow(isSelected: model.roundLook.owns(style)) {
                        model.roundLook.choose(style)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(style.name)
                                .font(style.font(size: 17, weight: .semibold))
                            Text("33rd 4 min")
                                .font(style.font(size: 15))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .infoPopover(style.name, "Sets the typeface of the Round widget.")
                    .accessibilityIdentifier("roundFont-\(style.rawValue)")
                }
            }
        }
        fontStyleCard(
            fold: "round-fontstyle",
            prefix: "round",
            summary: model.roundLook.fontStyleSummary,
            stations: model.roundLook.boldStations,
            times: model.roundLook.boldTimes,
            stationsTip: "The station and the line's name are drawn bold.",
            timesTip: "The time or the wait is drawn bold instead of semibold."
        ) { stations in
            model.roundLook.boldStations = stations
        } setTimes: { times in
            model.roundLook.boldTimes = times
        }
        FoldCard(
            id: "round-size",
            title: "Font Size",
            value: WidgetWords.sourceValue(
                usesRectangle: model.roundLook.usesRectangleSize,
                own: model.roundLook.density.name
            )
        ) {
            sourceRows(
                id: "roundSizeSource",
                what: "size",
                usesRectangle: model.roundLook.usesRectangleSize,
                rectangleValue: model.widgetStyle.density.name
            ) {
                model.roundLook.usesRectangleSize = $0
            } own: {
                ForEach(WidgetDensity.allCases) { density in
                    RadioRow(isSelected: model.roundLook.owns(density)) {
                        model.roundLook.choose(density)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(density.name)
                            Text(WidgetWords.roundSizeDetail(density))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .infoPopover(
                        density.name,
                        WidgetWords.roundSizeDetail(density) + ".",
                        "The circle is small: text that would run over its edge is shrunk whatever the size."
                    )
                    .accessibilityIdentifier("roundSize-\(density.rawValue)")
                }
            }
        }
        timesCard(
            prefix: "round",
            fold: "round-times",
            countsMinutes: model.roundLook.showsMinutes,
            clockTips: ["When the train leaves: 9:20.", "Show AM and PM and the arrival belong to clock times, so they are under this."],
            minutesTips: ["The time until the train: 4 min.", "A wait is never mixed with a clock time: an hour or more away is written 1h 5m."],
            effect: roundEffect { look, minutes in look.showsMinutes = minutes }
        ) { minutes in
            model.roundLook.showsMinutes = minutes
        } clock: {
            CheckRow(isOn: model.roundLook.showsPeriod) {
                model.roundLook.showsPeriod.toggle()
            } label: {
                rowLabel("Show AM and PM", note: SettingNotes.period(model.roundLook))
            }
            .infoPopover(
                "Show AM and PM",
                tips: ["Adds AM or PM to the time.", "It sits under the time when that row is free, and small beside it otherwise.",
                "Beside a line's name, with two lines, there is no room for it."],
                effect: roundEffect { look, isOn in look.showsPeriod = isOn }
            )
            .accessibilityIdentifier("roundShowsPeriod")
            CheckRow(isOn: model.roundLook.showsArrival) {
                model.roundLook.showsArrival.toggle()
            } label: {
                rowLabel(
                    "Show the arrival at the last stop",
                    example: "9:20 over →9:42",
                    note: SettingNotes.arrival(model.roundLook)
                )
            }
            .infoPopover(
                "Show the arrival at the last stop",
                tips: ["Under when the train leaves, when it reaches the last stop of its line: 9:20, then →9:42.",
                "It takes a row and follows one train, so the circle then holds one line and one train.",
                "The Arrival preset starts with it on."],
                effect: roundEffect { look, isOn in look.showsArrival = isOn }
            )
            .accessibilityIdentifier("roundShowsArrival")
        } minutes: {
            unitRows(
                id: "roundShowsUnit",
                shows: model.roundLook.showsUnit,
                style: model.roundLook.unitStyle,
                note: SettingNotes.timeFormat(
                    needsClock: false,
                    countsMinutes: model.roundLook.showsMinutes
                ),
                styleNote: SettingNotes.unitStyle(model.roundLook),
                effect: roundEffect { look, isOn in look.showsUnit = isOn }
            ) {
                model.roundLook.showsUnit.toggle()
            } choose: {
                model.roundLook.unitStyle = $0
            }
            rideRow(
                isOn: model.roundLook.showsRide,
                id: "roundShowsRide",
                note: SettingNotes.ride(model.roundLook),
                effect: roundEffect { look, isOn in look.showsRide = isOn }
            ) {
                model.roundLook.showsRide.toggle()
            }
        }
        FoldCard(id: "round-trains", title: "Train Format", value: model.roundLook.trainSummary) {
            trainsRow(
                id: "roundMaxTrains",
                count: $model.roundLook.trains,
                saved: savedRound.trains,
                most: RoundLook.mostTrains,
                tips: ["One train, or the next two: 4m, 14.", "Two is the most a circle this small can hold.",
                       "With two lines each line has room for one train, and the arrival follows one train. The number you set is kept."]
            )
            CheckRow(isOn: model.roundLook.skipNext) {
                model.roundLook.skipNext.toggle()
            } label: {
                Text("Skip the next train")
            }
            .infoPopover(
                "Skip the next train",
                tips: ["The circle follows the line's second train.", "For when the walk to the station is too long to catch the next one.", "The last train of the night still shows."],
                effect: roundEffect { look, isOn in look.skipNext = isOn }
            )
            .accessibilityIdentifier("roundSkipNext")
        }
        FoldCard(
            id: "round-show",
            title: "Line Format",
            value: WidgetWords.lineValue(model.roundLook.lineSummary, following: model.roundLine)
        ) {
            // 1 or 2 on every preset. Two lines is only the preset that starts on 2.
            linesRow(
                id: "roundLines",
                count: Binding { model.roundLook.linesSet } set: { model.roundLook.lines = $0 },
                saved: savedRound.linesSet,
                most: RoundLook.mostLines,
                note: SettingNotes.lines(model.roundLook),
                tips: ["One line, or two: each line's name beside its next train, 33rd 4m over WTC 7m.",
                       "Two lines take both rows of the circle. The station takes priority for the row it needs, so with it shown the circle holds one line. So do the arrival and the ride to the last stop.",
                       "The number you set is kept, and the second line shows as soon as there is room.",
                       "The line this widget follows comes first, then your station's other line."],
                effect: roundEffect { look, isOn in look.lines = isOn ? 2 : 1 }
            )
            lineRows(
                prefix: "round",
                noun: "circle",
                line: model.roundLine
            ) { model.roundLine = $0 }
        }
        FoldCard(id: "round-layout", title: "Layout", value: model.roundLook.layoutSummary) {
            CheckRow(isOn: model.roundLook.showsFrom) {
                model.roundLook.showsFrom.toggle()
            } label: {
                Text("Show the station from")
            }
            .infoPopover(
                "Show the station from",
                tips: ["The station the trains leave from, small on top. The line moves under the number.",
                "It takes priority for the row it needs: with it shown the circle holds one line, whatever Number of lines to show is set to.",
                "Off, the line is on top and the number has more room."],
                effect: roundEffect { look, isOn in look.showsFrom = isOn }
            )
            .accessibilityIdentifier("roundShowsFrom")
            CheckRow(isOn: model.roundLook.lineBelow) {
                model.roundLook.lineBelow.toggle()
            } label: {
                rowLabel(
                    "Show the line under the number",
                    note: SettingNotes.lineBelow(model.roundLook)
                )
            }
            .infoPopover(
                "Show the line under the number",
                tips: ["Nothing stands above the number, so it is as large as it goes. The line's name is under it.",
                "The Big number preset starts with it on.",
                "With the station shown the line is under the number already."],
                effect: roundEffect { look, isOn in look.lineBelow = isOn }
            )
            .accessibilityIdentifier("roundLineBelow")
            CheckRow(isOn: model.roundLook.showsCircle) {
                model.roundLook.showsCircle.toggle()
            } label: {
                Text("Show a background")
            }
            .infoPopover(
                "Show a background",
                "The dim circle iOS draws behind the widget.",
                "Off, the text stands straight on your wallpaper, at the same size.",
                "On a busy photo the background keeps the text readable."
            )
            .accessibilityIdentifier("roundShowsCircle")
        }
        restoreButton(.round)
    }

    // MARK: Inline

    /// The Inline preview's line as things stand.
    private var inlineFace: InlineFace? {
        feed.board(model: model, station: station, style: model.inlineLook.boardStyle)
            .flatMap { InlineFace.make(
                board: $0,
                look: model.inlineLook,
                line: model.inlineLine,
                now: feed.now
            ) }
    }

    /// Whether the preview is drawing the two-line form.
    private var inlineShowsBoth: Bool { InlineRoom.showsBothLines(inlineFace, date: feed.now) }

    /// What sits under Inline's lines stepper: why one line shows although two are set.
    private var inlineLinesNote: String {
        let face = inlineFace
        return SettingNotes.lines(
            model.inlineLook,
            stationLines: WidgetWords.inlineStationLines(
                leading: face?.leading,
                showsTwoLines: model.inlineLook.showsTwoLines
            ),
            bothFit: InlineRoom.showsBothLines(face, date: feed.now)
        )
    }

    @ViewBuilder
    private var inlineOptions: some View {
        // No Font section: iOS draws the line above the clock in its own font, size,
        // weight and color, so there is nothing to choose and a section that said so
        // misled (the owner, 2026-12-03). `InlineLook` never stored a font.
        timesCard(
            prefix: "inline",
            fold: "inline-times",
            countsMinutes: model.inlineLook.showsMinutes,
            clockTips: ["The line lists when its trains leave: 9:20, 9:40.", "Its own options show under it while it is chosen."],
            minutesTips: ["Counts the time until the trains: in 4 min, 24.", "A wait is never mixed with a clock time: an hour or more away is written 1 hr 5 min."],
            effect: inlineEffect { look, minutes in look.showsMinutes = minutes }
        ) { minutes in
            model.inlineLook.showsMinutes = minutes
        } clock: {
            CheckRow(isOn: model.inlineLook.showsPeriod) {
                model.inlineLook.showsPeriod.toggle()
            } label: {
                rowLabel(
                    "Show AM and PM",
                    note: SettingNotes.inline(
                        needsClock: true,
                        look: model.inlineLook,
                        showsBoth: inlineShowsBoth
                    )
                )
            }
            .infoPopover(
                "Show AM and PM",
                tips: ["Adds AM or PM after the last time.", "Where the times cross noon or midnight, each side ends with its own."],
                effect: inlineEffect { look, isOn in look.showsPeriod = isOn }
            )
            .accessibilityIdentifier("inlineShowsPeriod")
            CheckRow(isOn: model.inlineLook.showArrival) {
                model.inlineLook.showArrival.toggle()
            } label: {
                rowLabel(
                    "Show the arrival at the last stop",
                    note: SettingNotes.inline(
                        needsClock: true,
                        look: model.inlineLook,
                        showsBoth: inlineShowsBoth
                    )
                )
            }
            .infoPopover(
                "Show the arrival at the last stop",
                tips: ["Adds when the next train reaches its last stop, after the first time only: 9:20 → 9:42, 9:40."],
                effect: inlineEffect { look, isOn in look.showArrival = isOn }
            )
            .accessibilityIdentifier("inlineShowArrival")
        } minutes: {
            unitRows(
                id: "inlineShowsUnits",
                shows: model.inlineLook.showsUnits,
                style: model.inlineLook.unitStyle,
                note: SettingNotes.timeFormat(
                    needsClock: false,
                    countsMinutes: model.inlineLook.showsMinutes
                ),
                styleNote: SettingNotes.unitStyle(
                    countsMinutes: model.inlineLook.showsMinutes,
                    showsUnits: model.inlineLook.showsUnits
                ),
                effect: inlineEffect { look, isOn in look.showsUnits = isOn }
            ) {
                model.inlineLook.showsUnits.toggle()
            } choose: {
                model.inlineLook.unitStyle = $0
            }
            rideRow(
                isOn: model.inlineLook.showsRide,
                id: "inlineShowsRide",
                note: SettingNotes.inline(
                    needsClock: false,
                    look: model.inlineLook,
                    showsBoth: inlineShowsBoth
                ),
                effect: inlineEffect { look, isOn in look.showsRide = isOn }
            ) {
                model.inlineLook.showsRide.toggle()
            }
        }
        FoldCard(id: "inline-trains", title: "Train Format", value: model.inlineLook.trainSummary) {
            trainsRow(
                id: "inlineMaxTrains",
                count: $model.inlineLook.maxTrains,
                saved: savedInline.maxTrains,
                most: InlineLook.mostTrains,
                tips: ["The most trains the line names, from 1 to 4.", "Fewer show when fewer fit: a train is dropped before any text is cut off.",
                       "On the lock screen iOS decides the room, so the real line may hold one more or one fewer than this preview."]
            )
            CheckRow(isOn: model.inlineLook.skipNext) {
                model.inlineLook.skipNext.toggle()
            } label: {
                Text("Skip the next train")
            }
            .infoPopover(
                "Skip the next train",
                tips: ["The line starts from the second train.", "For when the walk to the station is too long to catch the next one.", "The last train of the night still shows."],
                effect: inlineEffect { look, isOn in look.skipNext = isOn }
            )
            .accessibilityIdentifier("inlineSkipNext")
            compactRow(
                isOn: model.inlineLook.isCompact,
                id: "inlineCompress",
                effect: inlineEffect { look, isOn in look.isCompact = isOn }
            ) {
                model.inlineLook.isCompact.toggle()
            }
        }
        FoldCard(
            id: "inline-show",
            title: "Line Format",
            value: WidgetWords.lineValue(model.inlineLook.lineSummary, following: model.inlineLine)
        ) {
            linesRow(
                id: "inlineLines",
                count: $model.inlineLook.lines,
                saved: savedInline.lines,
                most: InlineLook.mostLines,
                note: inlineLinesNote,
                tips: ["One line with as many trains as you set, or the next train of two lines in the one row.",
                       "With two, the line this widget follows comes first, then your station's other line.",
                       "The station takes priority for the room it needs: when both lines do not fit, the row shows the one line, and your 2 is kept.",
                       "At a station with one line it changes nothing."],
                effect: inlineEffect { look, isOn in look.lines = isOn ? 2 : 1 }
            )
            lineRows(
                prefix: "inline",
                noun: "line",
                line: model.inlineLine
            ) { model.inlineLine = $0 }
        }
        FoldCard(id: "inline-layout", title: "Layout", value: model.inlineLook.layoutSummary) {
            CheckRow(isOn: model.inlineLook.showsFrom) {
                model.inlineLook.showsFrom.toggle()
            } label: {
                Text("Show the station from")
            }
            .infoPopover(
                "Show the station from",
                tips: ["Starts the line with the station the trains leave from: JSQ → 33rd.", "Off, there is room for one more train."],
                effect: inlineEffect { look, isOn in look.showsFrom = isOn }
            )
            .accessibilityIdentifier("inlineShowsFrom")
            CheckRow(isOn: model.inlineLook.showsIssueMark) {
                model.inlineLook.showsIssueMark.toggle()
            } label: {
                Text("Show a warning sign")
            }
            .infoPopover(
                "Show a warning sign",
                "A warning sign leads the line while your line or your station has a delay or a PATH issue: an outline for a small one, filled for a big one.",
                "It only shows while there is something to warn of, so most of the time this changes nothing you can see.",
                "Off, the line never carries a sign."
            )
            .accessibilityIdentifier("inlineShowsIssueMark")
        }
        restoreButton(.inline)
    }

    // MARK: Rows every shape shares

    /// What the widget has saved for the preset being viewed: where an erased count goes
    /// back to.
    private var savedRectangle: WidgetLook { model.rectangleDesk.savedLook(
        model.presetID
    ) ?? model.look }
    private var savedRound: RoundLook { model.roundDesk.savedLook(
        model.roundPresetID
    ) ?? model.roundLook }
    private var savedInline: InlineLook { model.inlineDesk.savedLook(
        model.inlinePresetID
    ) ?? model.inlineLook }

    /// "Number of trains to show": the same row, worded the same, first in Train Format on
    /// every shape. It has no note under its name (the owner, 2026-12-04): what the
    /// widget does with the number is in the row's explanation.
    private func trainsRow(
        id: String,
        count: Binding<Int>,
        saved: Int,
        most: Int,
        tips: [String]
    ) -> some View {
        countRow(
            id: id,
            title: WidgetWords.trainsTitle,
            count: count,
            saved: saved,
            most: most,
            note: nil,
            tips: tips,
            effect: nil
        )
    }

    /// "Number of lines to show": first in Line Format on the shapes that can show more than one.
    private func linesRow(
        id: String,
        count: Binding<Int>,
        saved: Int,
        most: Int,
        note: String,
        tips: [String],
        effect: (() -> [AttributedString])?
    ) -> some View {
        countRow(
            id: id,
            title: WidgetWords.linesTitle,
            count: count,
            saved: saved,
            most: most,
            note: note,
            tips: tips,
            effect: effect
        )
    }

    /// A count as a `CountRow`: its name, and a note when it has one, at the left, then a
    /// field holding what it is set to, which can be typed into, then the system's stepper.
    private func countRow(
        id: String,
        title: String,
        count: Binding<Int>,
        saved: Int,
        most: Int,
        note: String?,
        tips: [String],
        effect: (() -> [AttributedString])?
    ) -> some View {
        CountRow(
            id: id,
            title: title,
            note: note,
            count: count,
            saved: saved,
            most: most
        ) { isTyping in
            if isTyping { typing.started.send(id) }
        }
        .id(id)
        .infoPopover(title, tips: tips + [WidgetWords.typingTip], effect: effect)
    }

    /// Which line's trains a one-line widget (Round or Inline) follows: the rows that
    /// were the "Trains toward" section until 2026-12-02, now in Line Format. The
    /// Rectangle has none: it shows your lines in the order set in Settings.
    @ViewBuilder
    private func lineRows(
        prefix: String,
        noun: String,
        line: Station?,
        set: @escaping (Station?) -> Void
    ) -> some View {
        RadioRow(isSelected: line == nil) {
            set(nil)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text("Use my first preferred line")
                Text("The first line your station has, in the order set in Settings")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .infoPopover(
            "Use my first preferred line",
            "This widget follows one line's trains. Left on this, it takes the first line your station has trains to.",
            "It changes as you move between stations, and with the order under Lines preferred in Settings."
        )
        .accessibilityIdentifier("\(prefix)Line-first")
        ForEach(BoardRules.terminals, id: \.self) { station in
            RadioRow(isSelected: line == station) {
                set(station)
            } label: {
                Text(station.name)
            }
            .infoPopover(
                "Trains toward \(station.name)",
                "The \(noun) always shows the trains that end at \(station.name).",
                "At a station those trains do not leave from, it uses your first preferred line instead."
            )
            .accessibilityIdentifier("\(prefix)Line-\(station.rawValue)")
        }
    }

    /// A setting Round can take from the Rectangle widget or keep for itself. Its own
    /// choices are listed under "Choose your own" on every preset.
    @ViewBuilder
    private func sourceRows<Own: View>(
        id: String,
        what: String,
        usesRectangle: Bool,
        rectangleValue: String,
        set: @escaping (Bool) -> Void,
        @ViewBuilder own: () -> Own
    ) -> some View {
        RadioRow(isSelected: usesRectangle) {
            set(true)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text("Use the same as Rectangle")
                Text("Now \(rectangleValue)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .infoPopover(
            "Use the same as Rectangle",
            "This widget takes its \(what) from the Rectangle widget, and changes whenever that does."
        )
        .accessibilityIdentifier("\(id)-same")
        RadioRow(isSelected: !usesRectangle) {
            set(false)
        } label: {
            Text("Choose your own")
        }
        .infoPopover(
            "Choose your own",
            "This widget keeps its own \(what), whatever the Rectangle widget is set to."
        )
        .accessibilityIdentifier("\(id)-own")
        // Always listed. While it follows the Rectangle none is marked, and choosing
        // one is choosing its own: the rows stay usable and turn "Choose your own" on.
        own().dependent(on: !usesRectangle) { set(false) }
    }

    // MARK: Font style

    /// "Font Style": which parts of the text are bold. Under Font on Rectangle and Round.
    /// Inline has no font sections at all: iOS draws it.
    private func fontStyleCard(
        fold: String,
        prefix: String,
        summary: String,
        stations: Bool,
        times: Bool,
        stationsTip: String,
        timesTip: String,
        setStations: @escaping (Bool) -> Void,
        setTimes: @escaping (Bool) -> Void
    ) -> some View {
        FoldCard(id: fold, title: "Font Style", value: summary) {
            CheckRow(isOn: stations) {
                setStations(!stations)
            } label: {
                Text("Bold the stations")
            }
            .infoPopover(
                "Bold the stations",
                stationsTip,
                "On is how the widget has always looked."
            )
            .accessibilityIdentifier(prefix.isEmpty ? "boldStations" : "\(prefix)BoldStations")
            CheckRow(isOn: times) {
                setTimes(!times)
            } label: {
                Text("Bold the times")
            }
            .infoPopover("Bold the times", timesTip)
            .accessibilityIdentifier(prefix.isEmpty ? "boldTimes" : "\(prefix)BoldTimes")
        }
    }

    // MARK: Clock times or minutes

    /// The one choice the other time options hang from, in a section of its own: clock
    /// times or minutes left. The options that only make sense for the chosen one slide in
    /// directly under it, set in, the way Muted issues opens in Settings.
    ///
    /// Every option is on every preset (the owner, 2026-12-03): the ones under the radio
    /// that is not chosen stay where they are, keep what they are set to, and say in a
    /// note that they wait for the other choice. Until then they slid away. Since
    /// 2026-12-10 they are also greyed and a tap leaves them alone (`DependentRule`); a
    /// press and hold still explains them, and what they hold is ignored until their
    /// radio is chosen.
    private func timesCard<Clock: View, Minutes: View>(
        prefix: String,
        fold: String,
        countsMinutes: Bool,
        clockTips: [String],
        minutesTips: [String],
        effect: @escaping () -> [AttributedString],
        set: @escaping (Bool) -> Void,
        @ViewBuilder clock: () -> Clock,
        @ViewBuilder minutes: () -> Minutes
    ) -> some View {
        FoldCard(
            id: fold,
            title: "Time Format",
            value: countsMinutes ? "Minutes left" : "Clock times"
        ) {
            RadioRow(isSelected: !countsMinutes) {
                set(false)
            } label: {
                Text("Show clock times")
            }
            // Read backwards: what choosing clock times takes away and puts in its place.
            .infoPopover("Show clock times", tips: clockTips) { effect().map(TextDiff.reversed) }
            .accessibilityIdentifier(prefix.isEmpty ? "timesClock" : "\(prefix)TimesClock")
            clock().dependent(on: !countsMinutes)
            RadioRow(isSelected: countsMinutes) {
                set(true)
            } label: {
                Text("Show minutes left")
            }
            .infoPopover("Show minutes left", tips: minutesTips, effect: effect)
            .accessibilityIdentifier(prefix.isEmpty ? "timesMinutes" : "\(prefix)TimesMinutes")
            minutes().dependent(on: countsMinutes)
        }
    }

    /// A row's name, with an example of what it writes and a note under it when it has
    /// one: why the widget shows less than the row says, or what the row waits for.
    private func rowLabel(
        _ title: String,
        example: String? = nil,
        note: String? = nil
    ) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
            if let example {
                Text(example)
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            if let note {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    /// "Use compact text": fits as many trains as the line holds. Clock times drop the hour
    /// where it repeats, waits lose their spaces, and on the Rectangle the letters sit closer.
    private func compactRow(
        isOn: Bool,
        id: String,
        effect: @escaping () -> [AttributedString],
        toggle: @escaping () -> Void
    ) -> some View {
        CheckRow(isOn: isOn, action: toggle) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Use compact text")
                Text("9:20 :40 :50 or 20m,50,1h20m")
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .infoPopover(
            "Use compact text",
            tips: ["Fits as many trains on a line as it can hold.", "Clock times drop the hour where it repeats: 9:20 :40 :50.",
            "Waits lose their spaces: 20m,50,1h20m."],
            effect: effect
        )
        .accessibilityIdentifier(id)
    }

    /// "4 min→22 min": how long the next train takes to the end of its line.
    private func rideRow(
        isOn: Bool,
        id: String,
        note: String?,
        effect: @escaping () -> [AttributedString],
        toggle: @escaping () -> Void
    ) -> some View {
        CheckRow(isOn: isOn, action: toggle) {
            rowLabel("Show the ride to the last stop", example: "4 min→22 min", note: note)
        }
        .infoPopover(
            "Show the ride to the last stop",
            tips: ["Adds how long the next train takes from your station to its last stop.",
            "Shown with an arrow after the first wait only: 4 min→22 min, 14.",
            "It is the schedule's usual ride time, not a live figure."],
            effect: effect
        )
        .accessibilityIdentifier(id)
    }

    /// "Show min and hr", and under it how they are written. The two ways stay in view
    /// while the tick is off, with `styleNote` saying what they wait for.
    @ViewBuilder
    private func unitRows(
        id: String,
        shows: Bool,
        style: WaitUnits,
        note: String?,
        styleNote: String?,
        effect: @escaping () -> [AttributedString],
        toggle: @escaping () -> Void,
        choose: @escaping (WaitUnits) -> Void
    ) -> some View {
        CheckRow(isOn: shows, action: toggle) {
            rowLabel("Show min and hr", note: note)
        }
        .infoPopover(
            "Show min and hr",
            tips: ["Says what the numbers count, on the first of each kind: 20 min, 50, 1 hr 20 min, 1 hr 50.", "Off, the numbers stand alone, which can be mistaken for something else.",
            "On, choose how they are written under this."],
            effect: effect
        )
        .accessibilityIdentifier(id)
        ForEach(WaitUnits.allCases) { units in
            RadioRow(isSelected: style == units) {
                choose(units)
            } label: {
                rowLabel(units.name, example: units.example, note: styleNote)
            }
            // Unavailable while min and hr are off (the owner, 2026-12-10).
            .dependent(on: shows)
            .infoPopover(
                units.name,
                units == .long ? "Units written out: 20 min, 50, 1 hr 20 min." : "Units as one letter: 20m, 50, 1h 20m. It fits more trains."
            )
            .accessibilityIdentifier("\(id)-\(units.rawValue)")
        }
    }
}

/// The outline round a preset's card: solid for the one being viewed, dashed (or in a
/// colour of its own) for one that holds unsaved changes. Which is `WidgetWords.presetMark`.
private struct PresetOutlineView<Outline: InsettableShape>: View {
    let outline: WidgetWords.PresetOutline
    let shape: Outline

    /// The unsaved mark's own colour, where the mark is a coloured outline or a dot:
    /// not the yellow, orange and red the banners and line colours already use.
    static var unsavedColor: Color { .purple }

    var body: some View {
        switch outline {
        case .none: EmptyView()
        case .viewed: shape.strokeBorder(Theme.Colors.brand, lineWidth: 2).allowsHitTesting(false)
        case .dashed: shape.strokeBorder(
            Theme.Colors.brand,
            style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [5, 5])
        ).allowsHitTesting(false)
        case .coloured: shape.strokeBorder(Self.unsavedColor, lineWidth: 2).allowsHitTesting(false)
        }
    }
}
