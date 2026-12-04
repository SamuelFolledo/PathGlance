import SwiftUI

/// One card of a preset carousel.
private struct PresetCard<Look>: Identifiable {
    let id: String
    let name: String
    let look: Look
    /// It differs from the way the preset is built.
    let isEdited: Bool
}

/// The Widget tab: the three lock screen widgets as they will look, and everything that
/// changes them. Underline tabs pick the shape; under them the preview is a carousel of
/// that shape's presets. Edits change the preset in hand, show in the preview at once, and
/// reach the real widgets on Save, when they are also kept with that preset. The menu button opens the settings that are not
/// about the widgets.
struct WidgetView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var location: LocationService
    @StateObject private var feed = PreviewFeed()
    @State private var showsSettings: SettingsItem?
    /// The shape whose tab is underlined, and the page showing. They part only mid-swipe.
    @State private var shape = WidgetShape.rectangle
    @State private var page: WidgetShape? = .rectangle
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private struct SettingsItem: Identifiable {
        let id = "settings"
    }

    /// A phone on its side has too little height to give some of it up for good.
    private var pinsPreview: Bool { verticalSizeClass != .compact }

    private var titleRow: some View {
        TabTitle(title: "Widget") {
            RoundButton(symbol: "line.3.horizontal", label: "Settings", identifier: "settingsButton") { showsSettings = SettingsItem() }
                .infoPopover("Settings", "Your station, location and muted issues, the lines you prefer, the schedule, text size and restoring defaults.")
        }
        // Opposite the Settings button: live or sample trains in the previews.
        .overlay(alignment: .leading) {
            liveSwitch
                .padding(.leading, Theme.Spacing.contentSide)
                .padding(.top, Theme.Spacing.sm)
        }
    }

    var body: some View {
        // The shapes page sideways like the lines on the Trains tab. A swipe on a
        // carousel moves the carousel; a swipe anywhere under it changes the shape.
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
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $page)
        .scrollIndicators(.hidden)
        .onScrollPhaseChange { _, phase in
            if phase == .idle, let page, page != shape { shape = page }
        }
        // The title and the shape tabs lie over the pages, not in a block above them:
        // the options scroll up under them, and under the presets, and show through.
        .glassHeader {
            VStack(spacing: 0) {
                titleRow
                UnderlineTabs(tabs: WidgetShape.allCases.map { UnderlineTab(id: $0, title: $0.name, spokenTitle: "\($0.name) widget") },
                              selection: shape) { chosen in
                    shape = chosen
                    withMotion(Theme.Motion.page) { page = chosen }
                }
                .padding(.horizontal, Theme.Spacing.contentSide)
                .padding(.top, Theme.Spacing.sm)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("shapePicker")
            }
        }
        .background(Color(.systemGroupedBackground))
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
        .overlay(alignment: .bottom) {
            if model.hasUnsavedLook {
                HStack(spacing: Theme.Spacing.sm) {
                    // Back to what the widgets show now.
                    Button {
                        withMotion(Theme.Motion.section) { model.revertLook() }
                    } label: {
                        Label("Cancel", systemImage: "arrow.uturn.backward")
                            .font(.headline)
                            .padding(.horizontal, Theme.Spacing.sm)
                            .frame(height: 40)
                    }
                    .buttonStyle(.glass)
                    .accessibilityLabel("Cancel changes")
                    .accessibilityIdentifier("cancelLook")
                    Button {
                        model.saveLook()
                    } label: {
                        Label("Save", systemImage: "checkmark")
                            .font(.headline)
                            .padding(.horizontal, Theme.Spacing.md)
                            .frame(height: 40)
                    }
                    .buttonStyle(.glassProminent)
                    .accessibilityIdentifier("saveLook")
                }
                .padding(.bottom, Theme.Spacing.md)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(reduceMotion ? nil : Theme.Motion.sheet, value: model.hasUnsavedLook)
        .appSheet(item: $showsSettings, title: { _ in "Settings" }) { _ in
            SettingsSheet()
        }
    }

    /// One shape's page: its preset carousel held at the top, its options scrolling under.
    private func shapePage(_ shape: WidgetShape) -> some View {
        ScrollViewReader { reader in
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.lg) {
                    if !pinsPreview {
                        carousel(shape)
                            .padding(.horizontal, -Theme.Spacing.contentSide)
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
                // The pinned strip ends with the room its dots' touch reaches down into:
                // the first row starts as far under the dots as it always did.
                .padding(.top, Theme.Spacing.md - (pinsPreview ? PageDotMetrics.reachBelow : 0))
                .padding(.bottom, 80)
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
            // which are the last pinned thing: the fade's reach is measured from them.
            // The strip's last `reachBelow` points are only room for a touch on a dot, so
            // the fade's reach is shortened by as much and ends where it always did.
            .underGlassHeader(style: WidgetView.fadeStyle) {
                if pinsPreview {
                    carousel(shape)
                        .padding(.top, Theme.Spacing.xs)
                }
            }
            .onChange(of: model.resetCount[.widget]) {
                showsSettings = nil
                withMotion(Theme.Motion.scroll) { reader.scrollTo("top", anchor: .top) }
            }
        }
    }

    /// The standard fade, ending 14 points under the dots: its reach is counted from the
    /// strip's lower edge, which is `PageDotMetrics.reachBelow` under them.
    static let fadeStyle: HeaderFadeStyle = {
        var style = HeaderFadeStyle.standard
        style.reach -= PageDotMetrics.reachBelow
        return style
    }()

    /// Everything a shape's settings show, as one value: when it changes, rows may have
    /// come or gone.
    private func lookKey(_ shape: WidgetShape) -> AnyHashable {
        switch shape {
        case .rectangle: return AnyHashable(model.look)
        case .round: return AnyHashable([AnyHashable(model.roundLook), AnyHashable(model.roundLine)])
        case .inline: return AnyHashable([AnyHashable(model.inlineLook), AnyHashable(model.inlineLine)])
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
                    .foregroundStyle(model.showsLiveData ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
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
        .accessibilityValue(model.showsLiveData ? "On" : "Off")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("showsLiveData")
        .infoPopover("Live",
                     "Off, the previews use the same sample trains every time, 4, 14 and 24 minutes away from Journal Square, so each preset shows what it was made to show.",
                     "On, every preview shows exactly what the widget would show on this phone right now if you saved it.",
                     "It changes only these previews. The widgets on your lock screen always show live data, whatever this is set to.")
    }

    // MARK: Legend

    /// What each mark in the widgets means, all of them at once in one grey banner. Its
    /// X puts the whole legend away for good.
    private func legend(_ shape: WidgetShape) -> some View {
        LegendBanner(items: WidgetView.legend(shape), tips: { WidgetView.legendTips($0.id, shape: shape) }) {
            withMotion(Theme.Motion.several) { model.legendHidden = true }
        }
        .infoPopover("Legend", "What each mark in this widget means.", "The X closes it for good. Widget legend, under About in Settings, brings it back.")
    }

    /// The marks each widget can show, most often seen first. The warning sign has two
    /// entries, one for each weight; with no sign, all is well.
    static func legend(_ shape: WidgetShape) -> [IssueBannerItem] {
        func item(_ id: String, _ symbol: String, _ title: String, _ subtitle: String) -> IssueBannerItem {
            IssueBannerItem(id: "legend-\(id)", symbol: symbol, color: .gray, title: title, subtitle: subtitle, time: "")
        }
        // Until 2026-12-02 these were "33rd?" and "33rd!", and a third entry for the
        // triangle in the top row. One sign in two weights says all three now.
        let small = item("small", WarningSign.small, "Outline warning sign", "Small issue or short delay")
        let big = item("big", WarningSign.big, "Filled warning sign", "Big issue or long delay")
        switch shape {
        case .rectangle:
            return [
                item("refresh", "arrow.clockwise", "Refresh button", "Refreshes the times shown."),
                small,
                big,
                item("arrival", "arrow.right", "7:16→7:35", "Arrival time at that line's last stop."),
            ]
        case .round:
            return [
                item("now", "clock", "Now", "Under a minute away."),
                small,
                big,
                item("from", "arrow.up", "JSQ above the number", "The station you leave from."),
            ]
        case .inline:
            return [
                item("from", "arrow.right", "JSQ → 33rd", "Your station, then the line's last stop."),
                item("arrival", "arrow.right", "9:20 → 9:42", "Arrival time at that line's last stop."),
                small,
                big,
                item("fit", "scissors", "Fewer trains than you set", "The line ran out of room."),
            ]
        }
    }

    /// The longer explanation of one legend entry, shown when the entry is pressed and
    /// held: a sentence or two that says plainly what the mark means on this widget.
    static func legendTips(_ id: String, shape: WidgetShape) -> [String] {
        let place: String
        switch shape {
        case .rectangle: place = "It stands left of the line's name, or left of From when it is about the station you leave from."
        case .round: place = "It sits at the top of the circle."
        case .inline: place = "It leads the line, after the date. Show a warning sign, under Layout, turns it off."
        }
        switch id {
        case "legend-refresh":
            return ["Tap the top row of the widget to read PATH's live times again. The time beside the symbol is when they were last read.",
                    "It reads Schedule when only the schedule is shown. iOS ignores the tap while the phone is locked."]
        case "legend-small":
            return ["Something small: the line is 10 to 29 minutes late, PATH's live feed shows none of its trains, or PATH has posted an issue that does not stop trains.",
                    place]
        case "legend-big":
            return ["Something big: a delay of 30 minutes or more, or a PATH issue that says trains are suspended, not running, skipping a station or sharing one track.",
                    place + " A suspended line reads Suspended in place of its times."]
        case "legend-arrival":
            return ["The time after the arrow is when that train reaches the last stop of its line.", "Only the first train on a line has it."]
        case "legend-now":
            return ["The next train leaves in under a minute.", "It is written as a word because 0 min would read as a mistake."]
        case "legend-from":
            return shape == .round
                ? ["The small code on top is the station the trains leave from.", "The line they run on moves under the number."]
                : ["The line starts with your station's code, then an arrow, then the last stop of the line the trains run on."]
        case "legend-fit":
            return ["The line above the clock is short. When the trains you asked for do not fit, one is dropped at a time until the text fits.",
                    "No text is ever cut off part way."]
        default:
            return []
        }
    }

    // MARK: Carousels

    @ViewBuilder
    private func carousel(_ shape: WidgetShape) -> some View {
        // Each card is the widget at the size it has on the lock screen, spaced as the
        // lock screen spaces them (`StripMetrics`).
        let metrics = StripMetrics.make(shape, screenWidth: InlineRoom.screenWidth)
        switch shape {
        case .rectangle:
            let cards = WidgetPreset.builtIn.map {
                PresetCard(id: $0.id, name: $0.name, look: model.look(forPreset: $0.id), isEdited: model.isEdited(preset: $0.id, shape: .rectangle))
            }
            let outset = metrics.outlineOutset
            Carousel(items: cards, selection: selection(.rectangle), metrics: metrics, overflow: outset + 2, noun: "Preset", names: cards.map(\.name)) { card, isSelected in
                VStack(spacing: 6 + outset) {
                    // The text stands straight on the strip, as it does on a wallpaper:
                    // the lock screen puts no card behind a widget. Only the chosen one
                    // is marked, by an outline a little outside its frame.
                    WidgetPreviewCard(look: card.look, isInteractive: isSelected, maxScale: 1)
                        .overlay {
                            if isSelected {
                                RoundedRectangle(cornerRadius: WidgetView.cardRadius)
                                    .strokeBorder(Theme.Colors.brand, lineWidth: 2)
                                    .padding(-outset)
                                    .allowsHitTesting(false)
                            }
                        }
                        .accessibilityHidden(!isSelected)
                    presetName(card.name, id: card.id, isSelected: isSelected, isEdited: card.isEdited, width: metrics.itemWidth)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("lockScreenPreview")
            .infoPopover("Lock screen preview",
                         "These are the widget at the size it has on your lock screen, two side by side as there. Tap one to choose it, or swipe for more presets.",
                         "Live, at the top left, chooses between sample trains and your trains right now.",
                         "On the chosen one, tap the top row to refresh it and a line to see those trains.",
                         "Changes you save stay with the preset. Restore preset, at the bottom, undoes them.")
        case .round:
            let cards = RoundPreset.builtIn.map {
                PresetCard(id: $0.id, name: $0.name, look: model.roundLook(forPreset: $0.id), isEdited: model.isEdited(preset: $0.id, shape: .round))
            }
            Carousel(items: cards, selection: selection(.round), metrics: metrics, overflow: WidgetView.ringGap + 2, noun: "Preset", names: cards.map(\.name)) { card, isSelected in
                VStack(spacing: 6 + WidgetView.ringGap) {
                    // Only the dim circle iOS draws, as on the lock screen: no card behind it.
                    RoundPreviewCard(look: card.look.resolved(rectangle: model.look))
                        .overlay {
                            if isSelected {
                                // A ring a little outside the circle marks the chosen one.
                                Circle()
                                    .strokeBorder(Theme.Colors.brand, lineWidth: 2)
                                    .padding(-WidgetView.ringGap)
                                    .allowsHitTesting(false)
                            }
                        }
                        .accessibilityHidden(!isSelected)
                    // A name may be wider than its circle; it has the gap to run into.
                    presetName(card.name, id: "round-\(card.id)", isSelected: isSelected, isEdited: card.isEdited, width: metrics.pitch - 4)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("roundPreview")
            .infoPopover("Round widget preview",
                         "These are the one-slot widget at the size it has on your lock screen, four across as there. Tap one to choose it, or swipe for more presets.",
                         "It follows one line, chosen under Line Format.",
                         "Changes you save stay with the preset. Restore preset, at the bottom, undoes them.")
        case .inline:
            let cards = InlinePreset.builtIn.map {
                PresetCard(id: $0.id, name: $0.name, look: model.inlineLook(forPreset: $0.id), isEdited: model.isEdited(preset: $0.id, shape: .inline))
            }
            let outset = metrics.outlineOutset
            // Room above and below the line makes the strip tall enough to swipe with
            // ease (the line alone is 28 points), and holds the chosen one's outline.
            Carousel(items: cards, selection: selection(.inline), metrics: metrics, overflow: StripMetrics.inlineOverflow, noun: "Preset", names: cards.map(\.name)) { card, isSelected in
                VStack(spacing: 6) {
                    // Plain text on the strip, as above the lock screen's clock.
                    InlinePreviewCard(look: card.look)
                        .padding(.vertical, StripMetrics.inlinePadding)
                        .overlay {
                            if isSelected {
                                // The chosen one is outlined, as on the other shapes.
                                RoundedRectangle(cornerRadius: WidgetView.cardRadius)
                                    .strokeBorder(Theme.Colors.brand, lineWidth: 2)
                                    .padding(.horizontal, -outset)
                                    .allowsHitTesting(false)
                            }
                        }
                        .accessibilityHidden(!isSelected)
                    presetName(card.name, id: "inline-\(card.id)", isSelected: isSelected, isEdited: card.isEdited, width: metrics.itemWidth)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("inlinePreview")
            .infoPopover("Inline preview",
                         "This is the line above the lock screen clock, at its real size. iOS keeps a short date in front and sets the line in its own font, size and weight, so this widget has no font settings.",
                         "Tap one to choose it, or swipe for another preset. It follows one line, chosen under Line Format.",
                         "Changes you save stay with the preset. Restore preset, at the bottom, undoes them.")
        }
    }

    /// The corners of the chosen Rectangle card's outline, and how far outside its
    /// circle the chosen Round card's ring is drawn.
    private static let cardRadius: CGFloat = 14
    private static let ringGap: CGFloat = 5

    /// The preset in hand. Turning to another drops what was not saved on this one.
    private func selection(_ shape: WidgetShape) -> Binding<String> {
        Binding {
            model.presetID(shape)
        } set: { id in
            withMotion(Theme.Motion.section) { model.selectPreset(id, shape: shape) }
        }
    }

    /// A preset's name under its card: in the tint color when it is the chosen one.
    private func presetName(_ name: String, id: String, isSelected: Bool, isEdited: Bool, width: CGFloat) -> some View {
        Text(isEdited ? "\(name) · Edited" : name)
            .font(.footnote.weight(isSelected ? .bold : .medium))
            .foregroundStyle(isSelected ? AnyShapeStyle(Theme.Colors.brand) : AnyShapeStyle(.secondary))
            .lineLimit(1)
            // A long name with "Edited" after it is shrunk before it is cut.
            .minimumScaleFactor(0.6)
            .frame(width: width)
            .accessibilityLabel(isEdited ? "\(name), edited" : name)
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityIdentifier("preset-\(id)")
    }

    // MARK: Options

    private var station: Station { model.station(nearest: location.station) }

    /// What a Rectangle option does, for its long-press explanation: the widget's lines
    /// with the option off and on, the difference in red and green. `set` is handed `false`
    /// for the first and `true` for the second.
    private func effect(_ set: @escaping (inout WidgetStyle, Bool) -> Void) -> () -> [AttributedString] {
        {
            var before = model.look, after = model.look
            set(&before.style, false)
            set(&after.style, true)
            return TextDiff.merged(from: feed.lines(model: model, station: station, look: before), to: feed.lines(model: model, station: station, look: after))
        }
    }

    private func roundEffect(_ set: @escaping (inout RoundLook, Bool) -> Void) -> () -> [AttributedString] {
        {
            var before = model.roundLook, after = model.roundLook
            set(&before, false)
            set(&after, true)
            return TextDiff.merged(from: feed.lines(model: model, station: station, look: before), to: feed.lines(model: model, station: station, look: after))
        }
    }

    private func inlineEffect(_ set: @escaping (inout InlineLook, Bool) -> Void) -> () -> [AttributedString] {
        {
            var before = model.inlineLook, after = model.inlineLook
            set(&before, false)
            set(&after, true)
            return TextDiff.merged(from: feed.lines(model: model, station: station, look: before), to: feed.lines(model: model, station: station, look: after))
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
                .infoPopover(style.name, "Sets the typeface of the whole Rectangle widget.", "Round can follow it or keep its own, under its Font.")
                .accessibilityIdentifier("font-\(style.rawValue)")
            }
        }
        fontStyleCard(fold: "widget-fontstyle", prefix: "", summary: model.widgetStyle.fontStyleSummary,
                      stations: model.widgetStyle.boldStations, times: model.widgetStyle.boldTimes,
                      stationsTip: "The station in the top row and each line's name are drawn bold, so the eye finds the line first.",
                      timesTip: "Clock times and waits are drawn bold too. Bold text is wider, so a line may hold one train fewer.") { stations in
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
                .infoPopover(density.name, density.detail + ".", "The text is never shrunk to fit: larger text simply shows fewer trains.")
                .accessibilityIdentifier("size-\(density.rawValue)")
            }
        }
        timesCard(prefix: "", fold: "widget-times", countsMinutes: model.widgetStyle.showsMinutes,
                  clockTips: ["Each line lists when its trains leave: 9:20, 9:40.", "Its own options show under it while it is chosen."],
                  minutesTips: ["Each line counts the time until its trains: 4 min, 14, 24.", "A wait is never mixed with a clock time: an hour or more away is written 1 hr 5 min."],
                  effect: effect { style, minutes in style.showsMinutes = minutes }) { minutes in
            model.widgetStyle.showsMinutes = minutes
        } clock: {
            CheckRow(isOn: model.widgetStyle.showsPeriod) {
                model.widgetStyle.showsPeriod.toggle()
            } label: {
                rowLabel("Show AM and PM", note: SettingNotes.timeFormat(needsClock: true, countsMinutes: model.widgetStyle.showsMinutes))
            }
            .infoPopover("Show AM and PM", tips: ["Adds AM or PM after each line's last time.", "Where the times cross noon or midnight, each side ends with its own."],
                         effect: effect { style, isOn in style.showsPeriod = isOn })
            .accessibilityIdentifier("showsPeriod")
            CheckRow(isOn: model.widgetStyle.periodOnEvery) {
                model.widgetStyle.periodOnEvery.toggle()
            } label: {
                rowLabel("Show AM and PM after every time", example: "11:50 PM, 12:10 AM", note: SettingNotes.periodOnEvery(model.widgetStyle))
            }
            .dependent()
            .infoPopover("Show AM and PM after every time", tips: ["AM or PM follows every time, not only the last on the line.", "Nothing is left to work out late at night, but each time is longer, so a line holds fewer trains.",
                                                                 "It is used while Show AM and PM is on."],
                         effect: effect { style, isOn in style.periodOnEvery = isOn })
            .accessibilityIdentifier("periodOnEvery")
            CheckRow(isOn: model.widgetStyle.showArrival) {
                model.widgetStyle.showArrival.toggle()
            } label: {
                rowLabel("Show the arrival at the last stop", note: SettingNotes.timeFormat(needsClock: true, countsMinutes: model.widgetStyle.showsMinutes))
            }
            .infoPopover("Show the arrival at the last stop", tips: ["Adds when the first train on each line reaches its last stop.", "Shown with an arrow after the first time only: 7:16→7:35, 7:30."],
                         effect: effect { style, isOn in style.showArrival = isOn })
            .accessibilityIdentifier("showArrival")
        } minutes: {
            unitRows(id: "showsUnits", shows: model.widgetStyle.showsUnits, style: model.widgetStyle.unitStyle,
                     note: SettingNotes.timeFormat(needsClock: false, countsMinutes: model.widgetStyle.showsMinutes),
                     styleNote: SettingNotes.unitStyle(countsMinutes: model.widgetStyle.showsMinutes, showsUnits: model.widgetStyle.showsUnits),
                     effect: effect { style, isOn in style.showsUnits = isOn }) {
                model.widgetStyle.showsUnits.toggle()
            } choose: {
                model.widgetStyle.unitStyle = $0
            }
            rideRow(isOn: model.widgetStyle.showsRide, id: "showsRide", note: SettingNotes.timeFormat(needsClock: false, countsMinutes: model.widgetStyle.showsMinutes),
                    effect: effect { style, isOn in style.showsRide = isOn }) {
                model.widgetStyle.showsRide.toggle()
            }
        }
        FoldCard(id: "widget-trains", title: "Train Format", value: model.widgetStyle.trainSummary) {
            trainsRow(id: "maxTimesStepper", count: $model.widgetStyle.maxTimes, most: Board.mostPerLine, fillsAtMost: true,
                      note: SettingNotes.trains(model.widgetStyle),
                      tips: ["The most trains each line names, from 1 to 8. At 8, the most, the widget shows as many as fit.",
                             "Fewer show when fewer fit: the text is never shrunk.",
                             "With one line that fills the room, it is the most trains over all its rows.",
                             "Where your station has fewer lines than you asked for, the first fills the free rows with as many as fit, whatever this is set to."])
            CheckRow(isOn: model.widgetStyle.skipNext) {
                model.widgetStyle.skipNext.toggle()
            } label: {
                Text("Skip the next train")
            }
            .infoPopover("Skip the next train", tips: ["Each line starts from its second train.", "For when the walk to the station is too long to catch the next one.", "The last train of the night still shows."],
                         effect: effect { style, isOn in style.skipNext = isOn })
            .accessibilityIdentifier("skipNext")
            compactRow(isOn: model.widgetStyle.isCompact, id: "compress", effect: effect { style, isOn in style.isCompact = isOn }) {
                model.widgetStyle.isCompact.toggle()
            }
        }
        FoldCard(id: "widget-show", title: "Line Format", value: model.widgetStyle.lineSummary) {
            // 1 to 3 on every preset, and the number set, not the number drawn: the
            // station takes priority for the room it needs, and the note says so.
            linesRow(id: "linesStepper",
                     count: Binding { min(max(model.widgetStyle.lines, 1), WidgetStyle.mostLines) } set: { lines in model.widgetStyle.lines = lines },
                     most: WidgetStyle.mostLines, note: SettingNotes.lines(model.widgetStyle),
                     tips: ["How many of your station's lines the widget shows, each on its own row: 1, 2 or 3.",
                            "The station row takes priority for the room it needs: while it is shown, two lines fit. So does Extra large text.",
                            "The number you set is kept. The widget shows what fits, and shows the rest as soon as there is room.",
                            "The lines come in the order under Lines preferred in Settings. With 1, it is the first of them."],
                     effect: effect { style, isOn in style.lines = isOn ? WidgetStyle.mostLines : 1 })
            CheckRow(isOn: model.widgetStyle.fillsRoom) {
                model.widgetStyle.fillsRoom.toggle()
            } label: {
                rowLabel("Fill the room with more trains", note: SettingNotes.fill(model.widgetStyle))
            }
            .infoPopover("Fill the room with more trains", tips: ["Rows left free are filled by the first line carrying on with its later trains, without repeating its name.",
                                                                  "With Number of lines to show at 1, that line runs on over every row there is: two with the station shown, three with it hidden. It names up to the Number of trains to show, under Train Format.",
                                                                  "Where your station has fewer lines than you asked for, the first line carries on over the rows the others would have had.",
                                                                  "Off, every line stays on one row. Choose a larger Font Size to use the room that leaves."],
                         effect: effect { style, isOn in style.fillsRoom = isOn })
            .accessibilityIdentifier("fillsRoom")
        }
        FoldCard(id: "widget-layout", title: "Layout", value: model.widgetStyle.layoutSummary) {
            CheckRow(isOn: model.widgetStyle.showsHeader) {
                if model.widgetStyle.showsHeader {
                    model.ask(WidgetView.hideHeaderGuide { model.widgetStyle.showsHeader = false })
                } else {
                    model.widgetStyle.showsHeader = true
                }
            } label: {
                Text("Show the station from")
            }
            .infoPopover("Show the station from", tips: ["The top row: the station the trains leave from at the left, when the widget last updated at the right.",
                                                         "Tapping that row on the lock screen refreshes the widget.",
                                                         "It takes priority for the room it needs: while it is shown the widget has two rows of trains, and three with it hidden.",
                                                         "Off, two lines stand further apart."],
                         effect: effect { style, isOn in style.showsHeader = isOn })
            .accessibilityIdentifier("showsHeader")
        }
        restoreButton(.rectangle)
    }

    /// Asked before the top row is hidden, since more than the station's name goes with it.
    static func hideHeaderGuide(_ hide: @escaping () -> Void) -> Guide {
        Guide(
            id: "hide-widget-header",
            title: "Hide the station row?",
            points: [
                "The widget will show only its train lines, with nothing above them.",
                "This suits you if you always ride from the same station, or only care about certain lines.",
                "The time it last updated and the refresh tap are on that row, so they go too. A warning sign about your station moves to the first line.",
                "Tick Show the station from again to bring the row back.",
            ],
            confirm: "Hide",
            action: hide
        )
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
        .accessibilityIdentifier(shape == .rectangle ? "restorePreset" : (shape == .round ? "restoreRoundPreset" : "restoreInlinePreset"))
        .infoPopover("Restore preset", "Puts this preset back the way it came, undoing your changes to it.", "Like any change, it reaches the widget when you tap Save.")
    }

    // MARK: Round

    /// What each size means in the circle, where the text always shrinks to fit.
    private static func roundSizeDetail(_ density: WidgetDensity) -> String {
        switch density {
        case .compact: return "Smaller text, more air around it"
        case .regular: return "The usual size"
        case .large: return "Larger text, shrunk where it would not fit"
        }
    }

    @ViewBuilder
    private var roundOptions: some View {
        FoldCard(id: "round-font", title: "Font", value: model.roundLook.usesRectangleFont ? "Same as Rectangle" : model.roundLook.font.name) {
            sourceRows(id: "roundFontSource", what: "font", usesRectangle: model.roundLook.usesRectangleFont, rectangleValue: model.fontStyle.name) {
                model.roundLook.usesRectangleFont = $0
            } own: {
                ForEach(WidgetFontStyle.allCases) { style in
                    // Choosing one of its own is choosing its own.
                    RadioRow(isSelected: !model.roundLook.usesRectangleFont && model.roundLook.font == style) {
                        model.roundLook.font = style
                        model.roundLook.usesRectangleFont = false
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
        fontStyleCard(fold: "round-fontstyle", prefix: "round", summary: model.roundLook.fontStyleSummary,
                      stations: model.roundLook.boldStations, times: model.roundLook.boldTimes,
                      stationsTip: "The station and the line's name are drawn bold.",
                      timesTip: "The time or the wait is drawn bold instead of semibold.") { stations in
            model.roundLook.boldStations = stations
        } setTimes: { times in
            model.roundLook.boldTimes = times
        }
        FoldCard(id: "round-size", title: "Font Size", value: model.roundLook.usesRectangleSize ? "Same as Rectangle" : model.roundLook.density.name) {
            sourceRows(id: "roundSizeSource", what: "size", usesRectangle: model.roundLook.usesRectangleSize, rectangleValue: model.widgetStyle.density.name) {
                model.roundLook.usesRectangleSize = $0
            } own: {
                ForEach(WidgetDensity.allCases) { density in
                    RadioRow(isSelected: !model.roundLook.usesRectangleSize && model.roundLook.density == density) {
                        model.roundLook.density = density
                        model.roundLook.usesRectangleSize = false
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(density.name)
                            Text(WidgetView.roundSizeDetail(density))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .infoPopover(density.name, WidgetView.roundSizeDetail(density) + ".", "The circle is small: text that would run over its edge is shrunk whatever the size.")
                    .accessibilityIdentifier("roundSize-\(density.rawValue)")
                }
            }
        }
        timesCard(prefix: "round", fold: "round-times", countsMinutes: model.roundLook.showsMinutes,
                  clockTips: ["When the train leaves: 9:20.", "Show AM and PM and the arrival belong to clock times, so they are under this."],
                  minutesTips: ["The time until the train: 4 min.", "A wait is never mixed with a clock time: an hour or more away is written 1h 5m."],
                  effect: roundEffect { look, minutes in look.showsMinutes = minutes }) { minutes in
            model.roundLook.showsMinutes = minutes
        } clock: {
            CheckRow(isOn: model.roundLook.showsPeriod) {
                model.roundLook.showsPeriod.toggle()
            } label: {
                rowLabel("Show AM and PM", note: SettingNotes.period(model.roundLook))
            }
            .infoPopover("Show AM and PM", tips: ["Adds AM or PM to the time.", "It sits under the time when that row is free, and small beside it otherwise.",
                                                  "Beside a line's name, with two lines, there is no room for it."],
                         effect: roundEffect { look, isOn in look.showsPeriod = isOn })
            .accessibilityIdentifier("roundShowsPeriod")
            CheckRow(isOn: model.roundLook.showsArrival) {
                model.roundLook.showsArrival.toggle()
            } label: {
                rowLabel("Show the arrival at the last stop", example: "9:20 over →9:42", note: SettingNotes.arrival(model.roundLook))
            }
            .infoPopover("Show the arrival at the last stop", tips: ["Under when the train leaves, when it reaches the last stop of its line: 9:20, then →9:42.",
                                                                    "It takes a row and follows one train, so the circle then holds one line and one train.",
                                                                    "The Arrival preset starts with it on."],
                         effect: roundEffect { look, isOn in look.showsArrival = isOn })
            .accessibilityIdentifier("roundShowsArrival")
        } minutes: {
            unitRows(id: "roundShowsUnit", shows: model.roundLook.showsUnit, style: model.roundLook.unitStyle,
                     note: SettingNotes.timeFormat(needsClock: false, countsMinutes: model.roundLook.showsMinutes),
                     styleNote: SettingNotes.unitStyle(model.roundLook),
                     effect: roundEffect { look, isOn in look.showsUnit = isOn }) {
                model.roundLook.showsUnit.toggle()
            } choose: {
                model.roundLook.unitStyle = $0
            }
            rideRow(isOn: model.roundLook.showsRide, id: "roundShowsRide", note: SettingNotes.ride(model.roundLook),
                    effect: roundEffect { look, isOn in look.showsRide = isOn }) {
                model.roundLook.showsRide.toggle()
            }
        }
        FoldCard(id: "round-trains", title: "Train Format", value: model.roundLook.trainSummary) {
            trainsRow(id: "roundMaxTrains", count: $model.roundLook.trains, most: RoundLook.mostTrains, fillsAtMost: false,
                      note: SettingNotes.trains(model.roundLook),
                      tips: ["One train, or the next two: 4m, 14.", "Two is the most a circle this small can hold.",
                             "With two lines each line has room for one train, and the arrival follows one train. The number you set is kept."])
            CheckRow(isOn: model.roundLook.skipNext) {
                model.roundLook.skipNext.toggle()
            } label: {
                Text("Skip the next train")
            }
            .infoPopover("Skip the next train", tips: ["The circle follows the line's second train.", "For when the walk to the station is too long to catch the next one.", "The last train of the night still shows."],
                         effect: roundEffect { look, isOn in look.skipNext = isOn })
            .accessibilityIdentifier("roundSkipNext")
        }
        FoldCard(id: "round-show", title: "Line Format", value: "\(model.roundLook.lineSummary), \(model.roundLine?.name ?? "first preferred")") {
            // 1 or 2 on every preset. Two lines is only the preset that starts on 2.
            linesRow(id: "roundLines", count: Binding { model.roundLook.linesSet } set: { model.roundLook.lines = $0 },
                     most: RoundLook.mostLines, note: SettingNotes.lines(model.roundLook),
                     tips: ["One line, or two: each line's name beside its next train, 33rd 4m over WTC 7m.",
                            "Two lines take both rows of the circle. The station takes priority for the row it needs, so with it shown the circle holds one line. So do the arrival and the ride to the last stop.",
                            "The number you set is kept, and the second line shows as soon as there is room.",
                            "The line this widget follows comes first, then your station's other line."],
                     effect: roundEffect { look, isOn in look.lines = isOn ? 2 : 1 })
            lineRows(prefix: "round", noun: "circle", line: model.roundLine) { model.roundLine = $0 }
        }
        FoldCard(id: "round-layout", title: "Layout", value: model.roundLook.layoutSummary) {
            CheckRow(isOn: model.roundLook.showsFrom) {
                model.roundLook.showsFrom.toggle()
            } label: {
                Text("Show the station from")
            }
            .infoPopover("Show the station from", tips: ["The station the trains leave from, small on top. The line moves under the number.",
                                                         "It takes priority for the row it needs: with it shown the circle holds one line, whatever Number of lines to show is set to.",
                                                         "Off, the line is on top and the number has more room."],
                         effect: roundEffect { look, isOn in look.showsFrom = isOn })
            .accessibilityIdentifier("roundShowsFrom")
            CheckRow(isOn: model.roundLook.lineBelow) {
                model.roundLook.lineBelow.toggle()
            } label: {
                rowLabel("Show the line under the number", note: SettingNotes.lineBelow(model.roundLook))
            }
            .infoPopover("Show the line under the number", tips: ["Nothing stands above the number, so it is as large as it goes. The line's name is under it.",
                                                                 "The Big number preset starts with it on.",
                                                                 "With the station shown the line is under the number already."],
                         effect: roundEffect { look, isOn in look.lineBelow = isOn })
            .accessibilityIdentifier("roundLineBelow")
            CheckRow(isOn: model.roundLook.showsCircle) {
                model.roundLook.showsCircle.toggle()
            } label: {
                Text("Show a background")
            }
            .infoPopover("Show a background", "The dim circle iOS draws behind the widget.",
                         "Off, the text stands straight on your wallpaper, at the same size.",
                         "On a busy photo the background keeps the text readable.")
            .accessibilityIdentifier("roundShowsCircle")
        }
        restoreButton(.round)
    }

    // MARK: Inline

    /// The Inline preview's line as things stand.
    private var inlineFace: InlineFace? {
        feed.board(model: model, station: station, style: model.inlineLook.boardStyle)
            .flatMap { InlineFace.make(board: $0, look: model.inlineLook, line: model.inlineLine, now: feed.now) }
    }

    /// Whether the preview is drawing the two-line form.
    private var inlineShowsBoth: Bool { InlinePreviewCard.showsBothLines(inlineFace, date: feed.now) }

    /// What sits under Inline's lines stepper: why one line shows although two are set.
    private var inlineLinesNote: String {
        let face = inlineFace
        return SettingNotes.lines(model.inlineLook, stationLines: face.map { $0.leading > 0 || !model.inlineLook.showsTwoLines ? 2 : 1 } ?? 2,
                                  bothFit: InlinePreviewCard.showsBothLines(face, date: feed.now))
    }

    /// What sits under the Inline trains stepper: the limit, or how many the preview can fit now.
    private var inlineTrainsNote: String {
        let face = inlineFace
        if inlineShowsBoth, model.inlineLook.maxTrains > 1 { return SettingNotes.inlineTrainsWithTwoLines }
        if let fitted = InlinePreviewCard.fittedTrains(face, date: feed.now), fitted < min(model.inlineLook.maxTrains, InlineLook.mostTrains) {
            return "The line has room for \(fitted) now. A train is dropped before any text is cut off."
        }
        return "The line above the clock holds four at most."
    }

    @ViewBuilder
    private var inlineOptions: some View {
        // No Font section: iOS draws the line above the clock in its own font, size,
        // weight and color, so there is nothing to choose and a section that said so
        // misled (the owner, 2026-12-03). `InlineLook` never stored a font.
        timesCard(prefix: "inline", fold: "inline-times", countsMinutes: model.inlineLook.showsMinutes,
                  clockTips: ["The line lists when its trains leave: 9:20, 9:40.", "Its own options show under it while it is chosen."],
                  minutesTips: ["Counts the time until the trains: in 4 min, 24.", "A wait is never mixed with a clock time: an hour or more away is written 1 hr 5 min."],
                  effect: inlineEffect { look, minutes in look.showsMinutes = minutes }) { minutes in
            model.inlineLook.showsMinutes = minutes
        } clock: {
            CheckRow(isOn: model.inlineLook.showsPeriod) {
                model.inlineLook.showsPeriod.toggle()
            } label: {
                rowLabel("Show AM and PM", note: SettingNotes.inline(needsClock: true, look: model.inlineLook, showsBoth: inlineShowsBoth))
            }
            .infoPopover("Show AM and PM", tips: ["Adds AM or PM after the last time.", "Where the times cross noon or midnight, each side ends with its own."],
                         effect: inlineEffect { look, isOn in look.showsPeriod = isOn })
            .accessibilityIdentifier("inlineShowsPeriod")
            CheckRow(isOn: model.inlineLook.showArrival) {
                model.inlineLook.showArrival.toggle()
            } label: {
                rowLabel("Show the arrival at the last stop", note: SettingNotes.inline(needsClock: true, look: model.inlineLook, showsBoth: inlineShowsBoth))
            }
            .infoPopover("Show the arrival at the last stop", tips: ["Adds when the next train reaches its last stop, after the first time only: 9:20 → 9:42, 9:40."],
                         effect: inlineEffect { look, isOn in look.showArrival = isOn })
            .accessibilityIdentifier("inlineShowArrival")
        } minutes: {
            unitRows(id: "inlineShowsUnits", shows: model.inlineLook.showsUnits, style: model.inlineLook.unitStyle,
                     note: SettingNotes.timeFormat(needsClock: false, countsMinutes: model.inlineLook.showsMinutes),
                     styleNote: SettingNotes.unitStyle(countsMinutes: model.inlineLook.showsMinutes, showsUnits: model.inlineLook.showsUnits),
                     effect: inlineEffect { look, isOn in look.showsUnits = isOn }) {
                model.inlineLook.showsUnits.toggle()
            } choose: {
                model.inlineLook.unitStyle = $0
            }
            rideRow(isOn: model.inlineLook.showsRide, id: "inlineShowsRide", note: SettingNotes.inline(needsClock: false, look: model.inlineLook, showsBoth: inlineShowsBoth),
                    effect: inlineEffect { look, isOn in look.showsRide = isOn }) {
                model.inlineLook.showsRide.toggle()
            }
        }
        FoldCard(id: "inline-trains", title: "Train Format", value: model.inlineLook.trainSummary) {
            trainsRow(id: "inlineMaxTrains", count: $model.inlineLook.maxTrains, most: InlineLook.mostTrains, fillsAtMost: false,
                      note: inlineTrainsNote,
                      tips: ["The most trains the line names, from 1 to 4.", "Fewer show when fewer fit: a train is dropped before any text is cut off.",
                             "On the lock screen iOS decides the room, so the real line may hold one more or one fewer than this preview."])
            CheckRow(isOn: model.inlineLook.skipNext) {
                model.inlineLook.skipNext.toggle()
            } label: {
                Text("Skip the next train")
            }
            .infoPopover("Skip the next train", tips: ["The line starts from the second train.", "For when the walk to the station is too long to catch the next one.", "The last train of the night still shows."],
                         effect: inlineEffect { look, isOn in look.skipNext = isOn })
            .accessibilityIdentifier("inlineSkipNext")
            compactRow(isOn: model.inlineLook.isCompact, id: "inlineCompress", effect: inlineEffect { look, isOn in look.isCompact = isOn }) {
                model.inlineLook.isCompact.toggle()
            }
        }
        FoldCard(id: "inline-show", title: "Line Format", value: "\(model.inlineLook.lineSummary), \(model.inlineLine?.name ?? "first preferred")") {
            linesRow(id: "inlineLines", count: $model.inlineLook.lines, most: InlineLook.mostLines,
                     note: inlineLinesNote,
                     tips: ["One line with as many trains as you set, or the next train of two lines in the one row.",
                            "With two, the line this widget follows comes first, then your station's other line.",
                            "The station takes priority for the room it needs: when both lines do not fit, the row shows the one line, and your 2 is kept.",
                            "At a station with one line it changes nothing."],
                     effect: inlineEffect { look, isOn in look.lines = isOn ? 2 : 1 })
            lineRows(prefix: "inline", noun: "line", line: model.inlineLine) { model.inlineLine = $0 }
        }
        FoldCard(id: "inline-layout", title: "Layout", value: model.inlineLook.layoutSummary) {
            CheckRow(isOn: model.inlineLook.showsFrom) {
                model.inlineLook.showsFrom.toggle()
            } label: {
                Text("Show the station from")
            }
            .infoPopover("Show the station from", tips: ["Starts the line with the station the trains leave from: JSQ → 33rd.", "Off, there is room for one more train."],
                         effect: inlineEffect { look, isOn in look.showsFrom = isOn })
            .accessibilityIdentifier("inlineShowsFrom")
            CheckRow(isOn: model.inlineLook.showsIssueMark) {
                model.inlineLook.showsIssueMark.toggle()
            } label: {
                Text("Show a warning sign")
            }
            .infoPopover("Show a warning sign", "A warning sign leads the line while your line or your station has a delay or a PATH issue: an outline for a small one, filled for a big one.",
                         "It only shows while there is something to warn of, so most of the time this changes nothing you can see.",
                         "Off, the line never carries a sign.")
            .accessibilityIdentifier("inlineShowsIssueMark")
        }
        restoreButton(.inline)
    }

    // MARK: Rows every shape shares

    /// "Number of trains to show": the same row, worded the same, first in Train Format on
    /// every shape. `note` says what the shape's limit is.
    private func trainsRow(id: String, count: Binding<Int>, most: Int, fillsAtMost: Bool, note: String, isEnabled: Bool = true, tips: [String]) -> some View {
        countRow(id: id, title: WidgetView.trainsTitle, value: WidgetView.trainsValue(min(max(count.wrappedValue, 1), most), most: most, fills: fillsAtMost),
                 count: count, most: most, fills: fillsAtMost, note: note, isEnabled: isEnabled, tips: tips, effect: nil)
    }

    /// "Number of lines to show": first in Line Format on the shapes that can show more than one.
    private func linesRow(id: String, count: Binding<Int>, most: Int, note: String, tips: [String], effect: (() -> [AttributedString])?) -> some View {
        countRow(id: id, title: WidgetView.linesTitle, value: "\(min(max(count.wrappedValue, 1), most))", count: count, most: most, note: note, tips: tips, effect: effect)
    }

    /// A stepper with its name and a note under it at the left and, at the right, what it
    /// is set to and then the stepper, the way the system's own Settings lays such a row
    /// out. Nothing in it is tinted (the owner, 2026-12-03: until then the value stood
    /// under the title in the brand color).
    private func countRow(id: String, title: String, value: String, count: Binding<Int>, most: Int, fills: Bool = false, note: String, isEnabled: Bool = true,
                          tips: [String], effect: (() -> [AttributedString])?) -> some View {
        HStack(alignment: .center, spacing: Theme.Spacing.md) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // The widest thing this stepper can say holds the room, unseen, so neither
            // the row's height nor the stepper's place changes with the value.
            ZStack(alignment: .trailing) {
                ForEach(WidgetView.countValues(most: most, fills: fills, current: value), id: \.self) { other in
                    Text(WidgetView.stacked(other))
                        .hidden()
                        .accessibilityHidden(true)
                }
                Text(WidgetView.stacked(value))
            }
            .monospacedDigit()
            .multilineTextAlignment(.trailing)
            .foregroundStyle(isEnabled ? .primary : .secondary)
            .fixedSize()
            Stepper(title, value: count, in: 1...max(most, 1))
                .labelsHidden()
                .disabled(!isEnabled)
        }
        .padding(.vertical, 6)
        .overlay(alignment: .bottom) { Divider() }
        .accessibilityElement(children: .contain)
        .accessibilityValue(value)
        .accessibilityIdentifier(id)
        .infoPopover(title, tips: tips, effect: effect)
    }

    /// The widest things a count's value can read as: its largest number, "As many as
    /// fit" where its top value means that, and what it reads now.
    static func countValues(most: Int, fills: Bool, current: String) -> [String] {
        Array(Set(["\(max(most, 1))", trainsValue(max(most, 1), most: max(most, 1), fills: fills), current])).sorted()
    }

    /// A value of several words on two lines beside the stepper, so the title keeps its
    /// room: "As many" over "as fit". A number stays as it is.
    static func stacked(_ value: String) -> String {
        let words = value.split(separator: " ")
        guard words.count > 2 else { return value }
        let half = (words.count + 1) / 2
        return words[..<half].joined(separator: " ") + "\n" + words[half...].joined(separator: " ")
    }

    static let trainsTitle = "Number of trains to show"
    static let linesTitle = "Number of lines to show"

    /// What the trains stepper is set to, as it reads. Only the Rectangle's top value, 8,
    /// means "as many as fit".
    static func trainsValue(_ count: Int, most: Int, fills: Bool) -> String {
        fills && count >= most ? "As many as fit" : "\(count)"
    }

    /// Which line's trains a one-line widget (Round or Inline) follows: the rows that
    /// were the "Trains toward" section until 2026-12-02, now in Line Format. The
    /// Rectangle has none: it shows your lines in the order set in Settings.
    @ViewBuilder
    private func lineRows(prefix: String, noun: String, line: Station?, set: @escaping (Station?) -> Void) -> some View {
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
        .infoPopover("Use my first preferred line", "This widget follows one line's trains. Left on this, it takes the first line your station has trains to.",
                     "It changes as you move between stations, and with the order under Lines preferred in Settings.")
        .accessibilityIdentifier("\(prefix)Line-first")
        ForEach(BoardRules.terminals, id: \.self) { station in
            RadioRow(isSelected: line == station) {
                set(station)
            } label: {
                Text(station.name)
            }
            .infoPopover("Trains toward \(station.name)", "The \(noun) always shows the trains that end at \(station.name).",
                         "At a station those trains do not leave from, it uses your first preferred line instead.")
            .accessibilityIdentifier("\(prefix)Line-\(station.rawValue)")
        }
    }

    /// A setting Round can take from the Rectangle widget or keep for itself. Its own
    /// choices are listed under "Choose your own" on every preset.
    @ViewBuilder
    private func sourceRows<Own: View>(id: String, what: String, usesRectangle: Bool, rectangleValue: String,
                                       set: @escaping (Bool) -> Void, @ViewBuilder own: () -> Own) -> some View {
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
        .infoPopover("Use the same as Rectangle", "This widget takes its \(what) from the Rectangle widget, and changes whenever that does.")
        .accessibilityIdentifier("\(id)-same")
        RadioRow(isSelected: !usesRectangle) {
            set(false)
        } label: {
            Text("Choose your own")
        }
        .infoPopover("Choose your own", "This widget keeps its own \(what), whatever the Rectangle widget is set to.")
        .accessibilityIdentifier("\(id)-own")
        // Always listed. While it follows the Rectangle none is marked, and choosing
        // one is choosing its own.
        own().dependent()
    }

    // MARK: Font style

    /// "Font Style": which parts of the text are bold. Under Font on Rectangle and Round.
    /// Inline has no font sections at all: iOS draws it.
    private func fontStyleCard(fold: String, prefix: String, summary: String, stations: Bool, times: Bool, stationsTip: String, timesTip: String,
                               setStations: @escaping (Bool) -> Void, setTimes: @escaping (Bool) -> Void) -> some View {
        FoldCard(id: fold, title: "Font Style", value: summary) {
            CheckRow(isOn: stations) {
                setStations(!stations)
            } label: {
                Text("Bold the stations")
            }
            .infoPopover("Bold the stations", stationsTip, "On is how the widget has always looked.")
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
    /// note that they wait for the other choice. Until then they slid away.
    private func timesCard<Clock: View, Minutes: View>(prefix: String, fold: String, countsMinutes: Bool, clockTips: [String], minutesTips: [String],
                                                       effect: @escaping () -> [AttributedString], set: @escaping (Bool) -> Void,
                                                       @ViewBuilder clock: () -> Clock, @ViewBuilder minutes: () -> Minutes) -> some View {
        FoldCard(id: fold, title: "Time Format", value: countsMinutes ? "Minutes left" : "Clock times") {
            RadioRow(isSelected: !countsMinutes) {
                set(false)
            } label: {
                Text("Show clock times")
            }
            // Read backwards: what choosing clock times takes away and puts in its place.
            .infoPopover("Show clock times", tips: clockTips, effect: { effect().map(TextDiff.reversed) })
            .accessibilityIdentifier(prefix.isEmpty ? "timesClock" : "\(prefix)TimesClock")
            clock().dependent()
            RadioRow(isSelected: countsMinutes) {
                set(true)
            } label: {
                Text("Show minutes left")
            }
            .infoPopover("Show minutes left", tips: minutesTips, effect: effect)
            .accessibilityIdentifier(prefix.isEmpty ? "timesMinutes" : "\(prefix)TimesMinutes")
            minutes().dependent()
        }
    }

    /// A row's name, with an example of what it writes and a note under it when it has
    /// one: why the widget shows less than the row says, or what the row waits for.
    private func rowLabel(_ title: String, example: String? = nil, note: String? = nil) -> some View {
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
    private func compactRow(isOn: Bool, id: String, effect: @escaping () -> [AttributedString], toggle: @escaping () -> Void) -> some View {
        CheckRow(isOn: isOn, action: toggle) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Use compact text")
                Text("9:20 :40 :50 or 20m,50,1h20m")
                    .font(.footnote.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .infoPopover("Use compact text", tips: ["Fits as many trains on a line as it can hold.", "Clock times drop the hour where it repeats: 9:20 :40 :50.",
                                            "Waits lose their spaces: 20m,50,1h20m."], effect: effect)
        .accessibilityIdentifier(id)
    }

    /// "4 min→22 min": how long the next train takes to the end of its line.
    private func rideRow(isOn: Bool, id: String, note: String?, effect: @escaping () -> [AttributedString], toggle: @escaping () -> Void) -> some View {
        CheckRow(isOn: isOn, action: toggle) {
            rowLabel("Show the ride to the last stop", example: "4 min→22 min", note: note)
        }
        .infoPopover("Show the ride to the last stop", tips: ["Adds how long the next train takes from your station to its last stop.",
                                                         "Shown with an arrow after the first wait only: 4 min→22 min, 14.",
                                                         "It is the schedule's usual ride time, not a live figure."], effect: effect)
        .accessibilityIdentifier(id)
    }

    /// "Show min and hr", and under it how they are written. The two ways stay in view
    /// while the tick is off, with `styleNote` saying what they wait for.
    @ViewBuilder
    private func unitRows(id: String, shows: Bool, style: WaitUnits, note: String?, styleNote: String?, effect: @escaping () -> [AttributedString],
                          toggle: @escaping () -> Void, choose: @escaping (WaitUnits) -> Void) -> some View {
        CheckRow(isOn: shows, action: toggle) {
            rowLabel("Show min and hr", note: note)
        }
        .infoPopover("Show min and hr", tips: ["Says what the numbers count, on the first of each kind: 20 min, 50, 1 hr 20 min, 1 hr 50.", "Off, the numbers stand alone, which can be mistaken for something else.",
                                          "On, choose how they are written under this."], effect: effect)
        .accessibilityIdentifier(id)
        ForEach(WaitUnits.allCases) { units in
            RadioRow(isSelected: style == units) {
                choose(units)
            } label: {
                rowLabel(units.name, example: units.example, note: styleNote)
            }
            .dependent()
            .infoPopover(units.name, units == .long ? "Units written out: 20 min, 50, 1 hr 20 min." : "Units as one letter: 20m, 50, 1h 20m. It fits more trains.")
            .accessibilityIdentifier("\(id)-\(units.rawValue)")
        }
    }
}

private extension View {
    /// A row that belongs to the row above it: set in under it. It is always there,
    /// whatever the row above is set to (until 2026-12-03 it slid in and out).
    func dependent() -> some View {
        padding(.leading, 34)
    }
}
