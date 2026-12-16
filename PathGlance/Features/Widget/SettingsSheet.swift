import SwiftUI
import CoreLocation

/// What the menu button on the Widget tab opens: everything that is not about how the
/// widgets look. Each group folds; press and hold a row for what it does. A row always
/// does something: what would be a line of text on its own sits under a row's title.
struct SettingsSheet: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var location: LocationService
    /// Where this copy came from: it decides whether the tip links show.
    @ObservedObject private var origin = AppOrigin.shared
    @Environment(\.openURL) private var openURL
    @State private var showsStations = false
    @State private var showsMuted = false
    @State private var timetables: [TimetableArchive.Entry] = []
    @State private var hasDayTypes = false

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            FoldCard(
                id: "settings-preferences",
                title: "Preferences",
                value: model.station(nearest: location.station).shortName
            ) {
                DetailRow(
                    title: "From \(model.station(nearest: location.station).name)",
                    detail: stationDetail,
                    symbol: "chevron.up.chevron.down"
                ) {
                    showsStations = true
                }
                .popover(isPresented: $showsStations) { StationMenu(isShowing: $showsStations) }
                .accessibilityIdentifier("settingsFrom")
                .infoPopover(
                    "From",
                    "The station the widgets and the Trains tab start from.",
                    "With location allowed, it follows the nearest station unless you pick one.",
                    "The star beside a station makes it a favorite stop."
                )
                Divider()
                DetailRow(
                    title: "Location access",
                    detail: locationDetail,
                    symbol: canAskForLocation ? "chevron.right" : nil
                ) {
                    askForLocation()
                }
                .disabled(!canAskForLocation)
                .accessibilityIdentifier("locationAccess")
                .infoPopover(
                    "Location access",
                    "While using: the station updates when the app or a widget refreshes.",
                    "Always: it also updates in the background as you reach a station."
                )
                Divider()
                DetailRow(
                    title: "Muted issues",
                    detail: mutedDetail,
                    symbol: showsMuted ? "chevron.down" : "chevron.right"
                ) {
                    withMotion(Theme.Motion.section) { showsMuted.toggle() }
                }
                .accessibilityValue(RowWords.foldValue(isOpen: showsMuted))
                .accessibilityIdentifier("mutedIssues")
                .infoPopover(
                    "Muted issues",
                    "A muted kind stays in the Issues tab but leaves its badge, the banners and the lock screen widgets."
                )
                if showsMuted {
                    MutedKindRows()
                        .padding(.leading, Theme.Spacing.md)
                }
            }

            FoldCard(id: "settings-lines", title: "Lines preferred", value: linesDetail) {
                LinesPreferredRows()
            }

            FoldCard(
                id: "settings-schedule",
                title: "Schedule",
                value: model.schedule?.feedVersion ?? "None"
            ) {
                if let schedule = model.schedule {
                    LabeledContent("Last updated", value: AppModel.stampText(schedule.importedAt))
                        .padding(.vertical, Theme.Spacing.row)
                        .accessibilityIdentifier("scheduleUpdated")
                    if let version = schedule.feedVersion {
                        LabeledContent("Schedule", value: version)
                            .padding(.vertical, Theme.Spacing.row)
                            .accessibilityIdentifier("scheduleVersion")
                    }
                }
                HoldSafeButton {
                    Task {
                        await model.downloadSchedule()
                        timetables = TimetableArchive.entries()
                    }
                } label: {
                    HStack {
                        Text("Update schedule now")
                        Spacer()
                        if model.isImporting { ProgressView() }
                    }
                    .padding(.vertical, Theme.Spacing.row)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.tint)
                .disabled(model.isImporting)
                .accessibilityIdentifier("updateSchedule")
                .infoPopover(
                    "Schedule",
                    "Read from the schedules on PATH's website.",
                    "Checked about once a day, in the background and when you open the app.",
                    "If a check fails, the last good schedule stays in use."
                )
                if let error = model.errorMessage {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
                // One schedule is the one named above. Only a history is worth listing.
                if timetables.count > 1 {
                    Text("Earlier schedules")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.top, Theme.Spacing.md)
                        .padding(.bottom, Theme.Spacing.xs)
                        .accessibilityAddTraits(.isHeader)
                    TimetableArchiveView()
                        .infoPopover(
                            "Earlier schedules",
                            "Each different schedule the app has read from PATH, and the days it was in use.",
                            "Downloading the same schedule again does not add to the list."
                        )
                }
            }

            TextSizeCard()

            HeaderBlurCard()

            if hasDayTypes {
                FoldCard(id: "settings-daytypes", title: "Learned day types", value: "") {
                    DayTypeLogView()
                }
            }

            if AppInfo.showsSupport(in: origin.distribution) {
            FoldCard(id: "settings-support", title: "Support the app", value: "") {
                Text(
                    "\(AppInfo.name) is free and made in spare time. A tip is welcome, never needed."
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.bottom, Theme.Spacing.sm)
                ForEach(AppInfo.donations) { donation in
                    LinkRow(
                        title: donation.title,
                        symbol: donation.symbol,
                        color: donation.color,
                        opensOutside: true
                    ) {
                        openURL(donation.url)
                    }
                    .accessibilityIdentifier("donate-\(donation.id)")
                }
            }
            .infoPopover(
                "Support the app",
                "Each one opens outside the app.",
                "Nothing in the app is locked behind a tip."
            )
            }

            #if DEBUG
            // Debug builds only: what each lock screen widget last measured for its room.
            FoldCard(
                id: "settings-debug-room",
                title: "Widget room (debug)",
                value: "\(Int(InlineRoom.screenWidth)) pt screen"
            ) {
                let rows = WidgetShape.allCases.compactMap { shape in
                    SettingsText.roomRow(
                        shape,
                        report: LockScreenRoom.report(
                            shape,
                            width: InlineRoom.screenWidth,
                            height: InlineRoom.screenHeight,
                            measured: SharedStore.measuredRoom(shape)
                        )
                    ).map { (shape, $0) }
                }
                ForEach(rows, id: \.0) { shape, row in
                    DetailRow(title: row.title, detail: row.detail, symbol: nil) {}
                        .accessibilityIdentifier("debugRoom-\(shape.rawValue)")
                }
                // One tap puts every row on the clipboard, to paste into a message.
                DetailRow(
                    title: "Copy these numbers",
                    detail: "Paste them into a message.",
                    symbol: "doc.on.doc"
                ) {
                    UIPasteboard.general.string = SettingsText.roomCopy(
                        screenWidth: InlineRoom.screenWidth,
                        screenHeight: InlineRoom.screenHeight,
                        rows: rows.map(\.1)
                    )
                }
                .accessibilityIdentifier("debugRoomCopy")
            }
            .infoPopover(
                "Widget room (debug)",
                "The size iOS gave each lock screen widget's view the last time it drew it on this phone, and whether the previews use it.",
                "Shown in debug builds only."
            )
            #endif

            FoldCard(id: "settings-about", title: "About", value: AppInfo.versionText) {
                LinkRow(
                    title: "Email the developer",
                    symbol: "envelope.fill",
                    color: Theme.Colors.brand
                ) {
                    if let url = AppInfo.email(subject: "\(AppInfo.name) feedback") { openURL(url) }
                }
                .accessibilityIdentifier("emailDeveloper")
                .infoPopover(
                    "Email the developer",
                    "Questions, ideas, or a hello.",
                    "Opens your mail app with the app version filled in."
                )
                LinkRow(title: "Report a problem", symbol: "ladybug.fill", color: .red) {
                    if let url = reportURL { openURL(url) }
                }
                .accessibilityIdentifier("reportProblem")
                .infoPopover(
                    "Report a problem",
                    "Opens an email with your station, schedule and location access filled in.",
                    "For one wrong train time, press and hold that train on the Trains tab instead."
                )
                ShareLink(item: AppInfo.website) {
                    LinkRowLabel(
                        title: "Share the app",
                        symbol: "square.and.arrow.up.fill",
                        color: .teal,
                        opensOutside: false
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("shareApp")
                LinkRow(
                    title: "Help",
                    symbol: "questionmark.circle.fill",
                    color: .orange,
                    opensOutside: true
                ) {
                    openURL(AppInfo.support)
                }
                .accessibilityIdentifier("helpPage")
                LinkRow(
                    title: "Privacy policy",
                    symbol: "hand.raised.fill",
                    color: .gray,
                    opensOutside: true
                ) {
                    openURL(AppInfo.privacyPolicy)
                }
                .accessibilityIdentifier("privacyPolicy")
                .infoPopover(
                    "Privacy",
                    "Your location stays on this phone.",
                    "No account, no ads, no tracking.",
                    "The app only reads schedules, live times and issues from PATH's website."
                )
                LinkRow(
                    title: "Welcome note",
                    symbol: "hand.wave.fill",
                    color: Theme.Colors.brand
                ) {
                    model.showWelcome()
                }
                .accessibilityIdentifier("welcomeNote")
                .infoPopover(
                    "Welcome note",
                    "What is live, what is the schedule, and who makes the app.",
                    "The note shown when you first opened the app."
                )
                LinkRow(
                    title: "Widget legend",
                    symbol: "list.bullet.rectangle.fill",
                    color: .gray
                ) {
                    model.showLegend()
                }
                .accessibilityIdentifier("widgetLegendRow")
                .infoPopover(
                    "Widget legend",
                    "What each mark in the lock screen widgets means.",
                    "Shows it again on the Widget tab, under the preview."
                )
                // The version and who made it, with the disclaimer: one block, nothing to tap.
                VStack(alignment: .leading, spacing: 4) {
                    Text("Version \(AppInfo.versionText) · \(AppInfo.developer)")
                        .font(.subheadline.weight(.semibold))
                        .accessibilityIdentifier("appVersion")
                    Text(AppInfo.disclaimer)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, Theme.Spacing.sm)
                .infoPopover(
                    "Version",
                    "The version, then the build number in brackets.",
                    "Mention it when you report a problem."
                )
            }

            HoldSafeButton {
                // Always asks: it cannot be undone.
                model.ask(SettingsText.restoreGuide { model.restoreDefaults(keeping: $0) })
            } label: {
                Text("Restore defaults")
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity)
            .padding(Theme.Spacing.contentSide)
            .card()
            .accessibilityIdentifier("restoreDefaults")
            .infoPopover(
                "Restore defaults",
                "Puts every setting back the way a fresh install has it.",
                "You can keep favorite stops and lines, muted issues or the lock screen presets.",
                "Always keeps the schedule, the issue history and what the app has learned about holidays."
            )
        }
        // Muted issues opens in place: left open, it is open the next time.
        .onChange(of: showsMuted) { _, shows in model.remember(showsMutedIssues: shows) }
        .onAppear {
            showsMuted = model.remembered.showsMutedIssues
            TimetableArchive.removeDuplicates()
            timetables = TimetableArchive.entries()
            hasDayTypes = !DayTypeLog.load().observations.isEmpty
        }
    }

    // MARK: Preferences

    /// Where the station comes from, and what the phone last found nearest.
    private var stationDetail: String {
        SettingsText.stationDetail(
            nearest: location.station?.name,
            isFarFromPath: location.isFarFromPath,
            isManual: model.shownManualStation != nil,
            shown: model.station(nearest: location.station).name
        )
    }

    private var canAskForLocation: Bool { SettingsText.canAskForLocation(location.authorization) }

    private var locationDetail: String { SettingsText.locationDetail(location.authorization) }

    /// Asks for the next step up (`SettingsText.locationStep`).
    private func askForLocation() {
        switch SettingsText.locationStep(
            location.authorization,
            askedForAlways: UserDefaults.standard.bool(forKey: "askedForAlways")
        ) {
        case .request:
            location.requestPermission()
        case .requestAlways:
            UserDefaults.standard.set(true, forKey: "askedForAlways")
            location.requestPermission()
        case .openSettings:
            openSettings()
        case .nothing:
            break
        }
    }

    private func openSettings() {
        if let settings = URL(string: UIApplication.openSettingsURLString) { openURL(settings) }
    }

    private var mutedDetail: String { SettingsText.mutedDetail(model.mutedKinds) }

    /// The lines shown, in order: "WTC, 33rd, HOB".
    private var linesDetail: String { SettingsText.linesDetail(
        order: model.lineOrder,
        hidden: model.hiddenTargets
    ) }

    /// An email about the app as a whole, with what a fix usually needs filled in.
    private var reportURL: URL? {
        AppInfo.email(
            subject: "\(AppInfo.name): problem report",
            body: "What happened:\n\n\nWhat you expected:\n",
            details: SettingsText.reportDetails(
                station: model.station(nearest: location.station).name,
                isNearest: model.shownManualStation == nil,
                status: location.authorization,
                feedVersion: model.schedule?.feedVersion
            )
        )
    }
}

/// "Text size": the same stepped slider as the header's blur, a small and a large "A"
/// at its ends, the size's name beside the card's title following the finger. The app's
/// text changes at every stop the finger crosses, as the system's slider does (the
/// owner, 2026-12-13: it "was not causing any UI issues or lag"; from 2026-12-12 to then
/// it changed when the finger lifted).
private struct TextSizeCard: View {
    @EnvironmentObject private var model: AppModel
    /// What the knob shows while it differs from the stored offset.
    @State private var shown: Double?

    var body: some View {
        FoldCard(
            id: "settings-text",
            title: "Text size",
            value: AppModel.textSizeName(
                offset: Int((shown ?? Double(model.textSizeOffset)).rounded())
            ),
            showsValueWhenOpen: true
        ) {
            SliderRow(
                title: "Text size",
                value: Binding {
                    Double(model.textSizeOffset)
                } set: {
                    model.textSizeOffset = Int($0.rounded())
                },
                range: Double(
                    AppModel.textSizeOffsets.lowerBound
                )...Double(AppModel.textSizeOffsets.upperBound),
                step: 1,
                valueText: { AppModel.textSizeName(offset: Int($0.rounded())) },
                identifier: "textSizeSlider",
                reset: SliderReset(
                    title: "Reset to phone's text size",
                    value: 0,
                    identifier: "restoreTextSize"
                )
            ) {
                shown = $0
            } lower: {
                Text("A").font(.system(size: 13)).accessibilityHidden(true)
            } upper: {
                Text("A").font(.system(size: 24)).accessibilityHidden(true)
            }
            .infoPopover(
                "Text size",
                "The app follows your phone's text size (Settings, Display & Brightness, Text Size).",
                "This makes the app's text larger or smaller than that, in steps. The text changes as you move the slider.",
                "The lock screen widgets have their own Size option."
            )
        }
    }
}

/// "Header" (named "Header blur" until 2026-12-13): which effect softens the headers,
/// Apple's or the custom fade, and under it the custom fade's stepped slider, with the
/// value beside the card's title following the finger. A view of its own, so a drag
/// draws this card again and nothing else: the headers and the stored value change when
/// the finger lifts (`SliderRow`). With Apple's chosen the slider is dimmed and does
/// nothing; the line under "Apple's" says so.
///
/// Shown to everyone, in every build (decided 2026-12-14). Custom is PathGlance's default
/// (`Theme.Header.effect`). The slider came back on 2026-12-15 (the owner, C3: the same
/// stepped control as before it left on 2026-12-14), the same day as a share of Apple's
/// soft edge at every height (`HeaderBlur`): 50% to 150% in twenty-one stops, Apple's look
/// the middle stop and marked under the track, the default the theme's 75%; Reset brings
/// it back there. Open by default and shown whichever effect is chosen, dimmed under
/// Apple's (a fold the rider made is remembered, `FoldCard`).
// TODO: iOS-65 FolledoUI offers this softness slider as an optional built-in settings row; a client may show it or not.
private struct HeaderBlurCard: View {
    @EnvironmentObject private var model: AppModel
    /// What the knob shows while it differs from the stored value.
    @State private var shown: Double?

    /// The stored softness, brought onto a stop when the slider sets it.
    private var softness: Binding<Double> {
        Binding { model.headerSoftness } set: { model.headerSoftness = HeaderBlur.clamped($0) }
    }

    var body: some View {
        // "Header", the owner's wording (2026-12-13; "Header blur" from 2026-12-12), a
        // deliberate exception to labels starting with a verb: the card holds the effect
        // and the blur. The slider inside keeps the name "Header blur".
        FoldCard(
            id: "settings-header-blur",
            title: SettingsText.headerCardTitle,
            value: SettingsText.headerCardValue(
                effect: model.headerEffect,
                softness: shown ?? model.headerSoftness
            ),
            showsValueWhenOpen: true
        ) {
            ForEach(SettingsText.headerEffects, id: \.self) { effect in
                RadioRow(isSelected: model.headerEffect == effect) {
                    model.headerEffect = effect
                } label: {
                    VStack(alignment: .leading, spacing: Theme.Spacing.xxs) {
                        Text(SettingsText.headerEffectName(effect))
                        Text(SettingsText.headerEffectDetail(effect))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .infoPopover(
                    SettingsText.headerEffectName(effect),
                    SettingsText.headerEffectTips(effect)
                )
                .accessibilityIdentifier("headerEffect-\(effect.rawValue)")
            }
            SliderRow(
                title: SettingsText.headerSliderTitle,
                value: softness,
                range: HeaderBlur.range,
                step: HeaderBlur.step,
                valueText: HeaderBlur.text,
                lower: HeaderBlur.lowerWord,
                upper: HeaderBlur.upperWord,
                identifier: "headerBlurSlider",
                reset: SliderReset(
                    title: "Reset to default",
                    value: HeaderBlur.standard,
                    identifier: "restoreHeaderBlur"
                ),
                marks: [SliderMark(value: HeaderBlur.apple, word: SettingsText.headerSliderMark)],
                // Each stop rebuilt every header's blurs: applied when the finger lifts.
                applies: .onRelease
            ) { shown = $0 }
            // Only the custom fade takes a strength: dimmed under Apple's.
            .disabled(!model.headerEffect.takesBlur)
            .infoPopover(
                SettingsText.headerSliderTitle,
                tips: SettingsText.headerSliderTips,
                effect: nil
            )
        }
    }
}
